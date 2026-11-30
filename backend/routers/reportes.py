"""Reportes de gerencia (RF-15, RF-16) y preguntas de negocio P1 a P10 (R5)."""
from datetime import date

from fastapi import APIRouter, Depends, Query

from backend.database import transaccion
from backend.exceptions import ErrorNegocio
from backend.services.auth import PERSONAL, requiere

router = APIRouter(prefix="/api", tags=["Reportes"])
GERENCIA = ("gerente", "administrador")

# numero -> (vista, pregunta). Lista cerrada: el numero de la URL nunca se
# concatena en el SQL, solo selecciona una de estas vistas de 05_consultas_negocio.sql.
PREGUNTAS = {
    1: ("vw_p01_reservas_por_mes", "Reservas no canceladas por mes del último año"),
    2: ("vw_p02_facturado_tipo_mes", "Facturado por noches por tipo de habitación y mes (último semestre)"),
    3: ("vw_p03_huespedes_por_pais", "Huéspedes registrados por país de origen"),
    4: ("vw_p04_ingresos_servicios", "Servicios adicionales con más ingresos"),
    5: ("vw_p05_cancelacion_por_tipo", "Porcentaje de cancelación por tipo de habitación"),
    6: ("vw_p06_top_huespedes_noches", "Diez huéspedes con más noches hospedadas"),
    7: ("vw_p07_habitaciones_sin_reserva", "Habitaciones nunca reservadas (NOT EXISTS)"),
    8: ("vw_p08_huespedes_sobre_promedio", "Huéspedes con gasto mayor al promedio (subconsulta)"),
    9: ("vw_p09_reservas_sobre_promedio_mes", "Reservas con más noches que el promedio de su mes (correlacionada)"),
    10: ("vw_p10_servicio_favorito", "Servicio más consumido por cada huésped (correlacionada)"),
}


def consultar_vista(u: dict, vista: str) -> list[dict]:
    with transaccion(u) as cur:
        cur.execute(f"SELECT * FROM {vista}")   # vista tomada de la lista cerrada de arriba
        return cur.fetchall()


@router.get("/reportes/ocupacion", summary="Ocupación por mes y tipo (RF-15, fn_reporte_ocupacion)")
def ocupacion(anio: int = Query(default_factory=lambda: date.today().year, ge=2000, le=2100),
              u: dict = Depends(requiere(*GERENCIA))):
    with transaccion(u) as cur:
        cur.execute("SELECT * FROM fn_reporte_ocupacion(%s)", (anio,))
        return cur.fetchall()


@router.get("/reportes/ingresos", summary="Ingresos por tipo de habitación (RF-16)")
def ingresos(u: dict = Depends(requiere(*GERENCIA))):
    return consultar_vista(u, "vw_ingresos_tipo")


@router.get("/reportes/cancelaciones", summary="Tasa de cancelación por tipo (RF-16, P5)")
def cancelaciones(u: dict = Depends(requiere(*GERENCIA))):
    return consultar_vista(u, "vw_p05_cancelacion_por_tipo")


@router.get("/reportes/preguntas", summary="Lista de preguntas de negocio")
def lista_preguntas(u: dict = Depends(requiere(*GERENCIA))):
    return [{"numero": n, "pregunta": p} for n, (_, p) in PREGUNTAS.items()]


@router.get("/reportes/preguntas/{numero}", summary="Resultado de la pregunta P1 a P10")
def pregunta(numero: int, u: dict = Depends(requiere(*GERENCIA))):
    if numero not in PREGUNTAS:
        raise ErrorNegocio(404, f"La pregunta P{numero} no existe (use 1 a 10)")
    vista, texto = PREGUNTAS[numero]
    return {"numero": numero, "pregunta": texto, "vista": vista, "filas": consultar_vista(u, vista)}


@router.get("/dashboard", summary="Indicadores de inicio")
def dashboard(u: dict = Depends(requiere(*PERSONAL))):
    return consultar_vista(u, "vw_dashboard")[0]
