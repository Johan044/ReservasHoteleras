"""Estadias, consumos, check-out y facturas (RF-12, RF-13)."""
from fastapi import APIRouter, Depends, status

from backend.database import transaccion
from backend.exceptions import ErrorNegocio
from backend.schemas.reservas import ConsumoCrear
from backend.services import reservas as servicio
from backend.services.auth import requiere

router = APIRouter(prefix="/api/estadias", tags=["Estadías y facturación"])
LECTURA = ("recepcionista", "gerente")


@router.get("", summary="Listar estadías (vista vw_estadias_detalle)")
def listar(u: dict = Depends(requiere(*LECTURA))):
    with transaccion(u) as cur:
        cur.execute("SELECT * FROM vw_estadias_detalle ORDER BY fecha_checkout IS NOT NULL, id_estadia DESC")
        return cur.fetchall()


@router.get("/{id_estadia}", summary="Detalle de una estadía")
def obtener(id_estadia: int, u: dict = Depends(requiere(*LECTURA))):
    return servicio.obtener_estadia(u, id_estadia)


@router.get("/{id_estadia}/consumos", summary="Consumos de una estadía")
def consumos(id_estadia: int, u: dict = Depends(requiere(*LECTURA))):
    servicio.obtener_estadia(u, id_estadia)
    with transaccion(u) as cur:
        cur.execute("""SELECT c.*, s.nombre AS servicio, c.cantidad * c.precio_unitario AS subtotal
                       FROM consumos c JOIN servicios_adicionales s USING (id_servicio)
                       WHERE c.id_estadia = %s ORDER BY c.fecha""", (id_estadia,))
        return cur.fetchall()


@router.post("/{id_estadia}/consumos", status_code=status.HTTP_201_CREATED,
             summary="Registrar consumo (trigger BEFORE RN-17)")
def registrar_consumo(id_estadia: int, datos: ConsumoCrear, u: dict = Depends(requiere("recepcionista"))):
    return servicio.registrar_consumo(u, id_estadia, datos)


@router.post("/{id_estadia}/checkout", summary="Check-out y factura (RF-13)")
def checkout(id_estadia: int, u: dict = Depends(requiere("recepcionista"))):
    return servicio.checkout(u, id_estadia)


@router.get("/{id_estadia}/factura", summary="Factura de una estadía")
def factura(id_estadia: int, u: dict = Depends(requiere(*LECTURA))):
    with transaccion(u) as cur:
        cur.execute("""SELECT f.*, v.huesped, v.habitaciones, v.id_reserva
                       FROM facturas f JOIN vw_estadias_detalle v USING (id_estadia)
                       WHERE f.id_estadia = %s""", (id_estadia,))
        fila = cur.fetchone()
    if not fila:
        raise ErrorNegocio(404, f"La estadía {id_estadia} no tiene factura")
    return fila
