"""Reservas (RF-06, RF-07, RF-08, RF-10, RF-14) y confirmacion."""
from datetime import date

from fastapi import APIRouter, Depends, Query, status

from backend.database import transaccion
from backend.exceptions import ErrorNegocio
from backend.schemas.reservas import Cancelacion, ReservaCrear
from backend.services import reservas as servicio
from backend.services.auth import TODOS, requiere

router = APIRouter(prefix="/api", tags=["Reservas"])


@router.get("/reservas", summary="Listar reservas (vista vw_reservas_detalle)")
def listar(estado: str | None = Query(default=None, description="Filtrar por estado"),
           u: dict = Depends(requiere(*TODOS))):
    """Usa la vista con JOINs (R6). Para el rol huesped la politica de fila
    deja solo sus reservas."""
    consulta = "SELECT * FROM vw_reservas_detalle"
    params: tuple = ()
    if estado:
        consulta += " WHERE estado = %s"
        params = (estado,)
    with transaccion(u) as cur:
        cur.execute(consulta + " ORDER BY id_reserva DESC", params)
        return cur.fetchall()


@router.get("/reservas/{id_reserva}", summary="Detalle de una reserva")
def obtener(id_reserva: int, u: dict = Depends(requiere(*TODOS))):
    return servicio.obtener_reserva(u, id_reserva)


@router.post("/reservas", status_code=status.HTTP_201_CREATED,
             summary="Crear reserva (RF-07, transaccion principal)")
def crear(datos: ReservaCrear, u: dict = Depends(requiere("huesped", "recepcionista"))):
    return servicio.crear_reserva(u, datos)


@router.get("/disponibilidad", summary="Habitaciones disponibles (RF-06, fn_consultar_disponibilidad)")
def disponibilidad(entrada: date, salida: date, personas: int = Query(ge=1),
                   u: dict = Depends(requiere(*TODOS))):
    with transaccion(u) as cur:
        cur.execute("SELECT * FROM fn_consultar_disponibilidad(%s, %s, %s)", (entrada, salida, personas))
        return cur.fetchall()


@router.post("/reservas/{id_reserva}/confirmar", summary="Confirmar reserva pendiente")
def confirmar(id_reserva: int, u: dict = Depends(requiere("recepcionista"))):
    return servicio.confirmar(u, id_reserva)


@router.post("/reservas/{id_reserva}/cancelar", summary="Cancelar reserva (RF-08)")
def cancelar(id_reserva: int, datos: Cancelacion, u: dict = Depends(requiere("huesped", "recepcionista"))):
    return servicio.cancelar(u, id_reserva, datos.motivo)


@router.post("/reservas/{id_reserva}/checkin", summary="Check-in (RF-10)")
def checkin(id_reserva: int, u: dict = Depends(requiere("recepcionista"))):
    return servicio.checkin(u, id_reserva)


@router.get("/reservas/{id_reserva}/historial", summary="Historial de estados (trigger AFTER RN-18)")
def historial(id_reserva: int, u: dict = Depends(requiere(*TODOS))):
    servicio.obtener_reserva(u, id_reserva)            # 404 si no existe o no es suya
    with transaccion(u) as cur:
        cur.execute("SELECT * FROM historial_estado_reserva WHERE id_reserva = %s ORDER BY fecha, id_historial",
                    (id_reserva,))
        return cur.fetchall()


@router.get("/reservas/{id_reserva}/pagos", summary="Pagos de una reserva")
def pagos(id_reserva: int, u: dict = Depends(requiere("recepcionista", "gerente"))):
    servicio.obtener_reserva(u, id_reserva)
    with transaccion(u) as cur:
        cur.execute("SELECT * FROM pagos WHERE id_reserva = %s ORDER BY fecha", (id_reserva,))
        return cur.fetchall()


@router.get("/huespedes/{id_huesped}/reservas", tags=["Huéspedes"],
            summary="Historial de reservas de un huésped (RF-14)")
def reservas_huesped(id_huesped: int, u: dict = Depends(requiere(*TODOS))):
    if u["rol"] == "huesped" and u["id_huesped"] != id_huesped:
        raise ErrorNegocio(403, "Solo puede consultar sus propias reservas")
    with transaccion(u) as cur:
        cur.execute("SELECT 1 FROM huespedes WHERE id_huesped = %s", (id_huesped,))
        if not cur.fetchone():
            raise ErrorNegocio(404, f"El huésped {id_huesped} no existe")
        cur.execute("SELECT * FROM vw_reservas_detalle WHERE id_huesped = %s ORDER BY fecha_entrada DESC",
                    (id_huesped,))
        return cur.fetchall()
