"""Traduccion centralizada de errores a respuestas JSON uniformes.

Formato de toda respuesta de error: {status, error, message, path}.
El campo message es el que muestra el frontend.
"""
import logging

import psycopg
from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from starlette.exceptions import HTTPException as StarletteHTTPException

log = logging.getLogger("reservas")

# SQLSTATE de PostgreSQL -> (codigo HTTP, nombre corto)
SQLSTATE_HTTP = {
    "23505": (409, "Violación de UNIQUE"),
    "23503": (409, "Violación de llave foránea"),
    # PostgreSQL 18 reporta ON DELETE RESTRICT con su propio codigo (restrict_violation);
    # PostgreSQL 16 lo reportaba como 23503. Se tratan igual.
    "23001": (409, "Violación de llave foránea"),
    "23514": (409, "Violación de CHECK"),
    "23502": (409, "Violación de NOT NULL"),
    "40P01": (409, "Bloqueo mutuo (deadlock)"),
    "P0001": (400, "Regla de negocio"),          # RAISE EXCEPTION
    "P0002": (404, "Recurso no encontrado"),     # RAISE ... USING ERRCODE = 'no_data_found'
    "42501": (403, "Permiso denegado en PostgreSQL"),
    "22007": (400, "Dato inválido"),
    "22008": (400, "Dato inválido"),
    "22P02": (400, "Dato inválido"),
}


class ErrorNegocio(Exception):
    """Error que la API lanza por si misma (por ejemplo 404 de un GET por ID)."""

    def __init__(self, status: int, message: str):
        self.status = status
        self.message = message


def respuesta(status: int, error: str, message: str, request: Request) -> JSONResponse:
    return JSONResponse(status_code=status, content={
        "status": status, "error": error, "message": message, "path": request.url.path})


# Mensajes en espanol para las restricciones mas comunes (el resto usa el generico).
MENSAJES_RESTRICCION = {
    "uq_huesped_documento": "Ya existe un huésped con ese tipo y número de documento (RN-01)",
    "habitaciones_numero_key": "Ya existe una habitación con ese número (RN-03)",
    "tipos_habitacion_nombre_key": "Ya existe un tipo de habitación con ese nombre",
    "servicios_adicionales_nombre_key": "Ya existe un servicio adicional con ese nombre",
    "usuarios_app_usuario_key": "Ese nombre de usuario ya está en uso",
    "ck_tarifa": "La tarifa por noche debe ser mayor que cero (RN-05)",
    "ck_capacidad": "La capacidad máxima debe estar entre 1 y 6 personas (RN-06)",
    "ck_precio_servicio": "El precio del servicio debe ser mayor que cero (RN-14)",
    "ck_valor_pago": "El valor del pago debe ser mayor que cero (RN-13)",
    "ck_correo": "El correo no tiene un formato válido",
}
GENERICOS = {
    "23505": "Ya existe un registro con ese valor único",
    "23503": "La operación viola una llave foránea: el registro relacionado no existe o tiene registros que dependen de él",
    "23001": "No se puede eliminar: tiene registros que dependen de él",
    "23514": "Un valor no cumple una restricción CHECK",
    "23502": "Falta un dato obligatorio",
}


def mensaje_postgres(exc: psycopg.Error, metodo: str = "") -> str:
    """Mensaje para el usuario: el texto del RAISE EXCEPTION o el de la restriccion violada."""
    diag = exc.diag
    estado, restriccion = diag.sqlstate, diag.constraint_name
    if estado in GENERICOS:
        base = MENSAJES_RESTRICCION.get(restriccion) or GENERICOS[estado]
        if estado == "23001":
            base = "No se puede eliminar: tiene registros que dependen de él (ON DELETE RESTRICT)"
        if estado == "23503":
            base = (f"No se puede eliminar: hay registros en {diag.table_name} que dependen de él (ON DELETE RESTRICT)"
                    if metodo == "DELETE" else "El registro relacionado no existe (llave foránea)")
        if estado == "23502" and diag.column_name:
            base = f"Falta el dato obligatorio {diag.column_name}"
        return f"{base} [{restriccion or diag.column_name or estado}]"
    return diag.message_primary or "Error de base de datos"


def registrar_manejadores(app: FastAPI) -> None:
    @app.exception_handler(psycopg.Error)
    async def error_postgres(request: Request, exc: psycopg.Error):
        estado = exc.diag.sqlstate
        if estado not in SQLSTATE_HTTP and estado and estado.startswith("23"):
            estado_http = (409, "Violación de restricción")    # cualquier otra restriccion de integridad
            return respuesta(*estado_http, exc.diag.message_primary or "Violación de una restricción", request)
        if estado in SQLSTATE_HTTP:
            status, error = SQLSTATE_HTTP[estado]
            return respuesta(status, error, mensaje_postgres(exc, request.method), request)
        log.exception("Error de PostgreSQL no esperado (%s)", estado)
        return respuesta(500, "Error de base de datos", "Error inesperado en la base de datos", request)

    @app.exception_handler(ErrorNegocio)
    async def error_negocio(request: Request, exc: ErrorNegocio):
        nombres = {400: "Solicitud inválida", 401: "No autenticado", 403: "Sin permiso", 404: "No encontrado"}
        return respuesta(exc.status, nombres.get(exc.status, "Error"), exc.message, request)

    @app.exception_handler(RequestValidationError)
    async def error_validacion(request: Request, exc: RequestValidationError):
        # FastAPI responde 422 por defecto; el proyecto pide 400.
        partes = []
        for e in exc.errors():
            campo = ".".join(str(x) for x in e["loc"] if x not in ("body", "query", "path"))
            partes.append(f"{campo}: {e['msg']}" if campo else e["msg"])
        return respuesta(400, "Datos inválidos", "; ".join(partes), request)

    @app.exception_handler(StarletteHTTPException)
    async def error_http(request: Request, exc: StarletteHTTPException):
        return respuesta(exc.status_code, "Error HTTP", str(exc.detail), request)

    @app.exception_handler(Exception)
    async def error_general(request: Request, exc: Exception):
        log.exception("Error no controlado")
        return respuesta(500, "Error interno", "Error interno del servidor", request)
