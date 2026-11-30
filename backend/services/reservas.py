"""Casos de uso con transaccion: llaman a los procedimientos de PostgreSQL.

La logica de negocio esta en PL/pgSQL (03_procedimientos_triggers.sql). Aqui
solo se abre la transaccion, se llama con CALL y se devuelve el resultado.
Psycopg devuelve los parametros INOUT de un CALL como una fila: fetchone().
"""
from backend.database import transaccion
from backend.exceptions import ErrorNegocio


def crear_reserva(usuario: dict, datos) -> dict:
    """RF-07. Una sola transaccion: BEGIN -> CALL pr_crear_reserva -> COMMIT.

    - Si el procedimiento o un trigger BEFORE lanza RAISE EXCEPTION, la
      excepcion sale del bloque `with` y Psycopg hace ROLLBACK.
    - Los triggers diferidos de capacidad (RN-16) corren en el COMMIT, al
      cerrar el bloque `with`; si fallan, tambien hay ROLLBACK y error.
    - Solo despues del COMMIT se consulta la reserva y se responde 201.
    """
    if usuario["rol"] == "huesped":
        id_huesped = usuario["id_huesped"]          # el huesped solo reserva para si mismo
    elif datos.id_huesped is None:
        raise ErrorNegocio(400, "Debe indicar el huésped de la reserva")
    else:
        id_huesped = datos.id_huesped
    with transaccion(usuario) as cur:
        cur.execute("CALL pr_crear_reserva(%s, %s, %s, %s, %s, NULL)",
                    (id_huesped, datos.fecha_entrada, datos.fecha_salida,
                     datos.cantidad_personas, datos.habitaciones))
        id_reserva = cur.fetchone()["p_reserva"]
    # La transaccion ya se confirmo: la reserva existe de forma definitiva.
    return obtener_reserva(usuario, id_reserva)


def obtener_reserva(usuario: dict, id_reserva: int) -> dict:
    with transaccion(usuario) as cur:
        cur.execute("SELECT * FROM vw_reservas_detalle WHERE id_reserva = %s", (id_reserva,))
        fila = cur.fetchone()
    if not fila:
        raise ErrorNegocio(404, f"La reserva {id_reserva} no existe")
    return fila


def confirmar(usuario: dict, id_reserva: int) -> dict:
    with transaccion(usuario) as cur:
        cur.execute("CALL pr_confirmar_reserva(%s)", (id_reserva,))
    return obtener_reserva(usuario, id_reserva)


def cancelar(usuario: dict, id_reserva: int, motivo: str) -> dict:
    with transaccion(usuario) as cur:
        cur.execute("CALL pr_cancelar_reserva(%s, %s)", (id_reserva, motivo))
    return obtener_reserva(usuario, id_reserva)


def checkin(usuario: dict, id_reserva: int) -> dict:
    with transaccion(usuario) as cur:
        cur.execute("CALL pr_checkin(%s, NULL)", (id_reserva,))
        id_estadia = cur.fetchone()["p_estadia"]
    return obtener_estadia(usuario, id_estadia)


def checkout(usuario: dict, id_estadia: int) -> dict:
    """RF-13: genera la factura dentro de pr_realizar_checkout y la devuelve."""
    with transaccion(usuario) as cur:
        cur.execute("CALL pr_realizar_checkout(%s, NULL)", (id_estadia,))
        id_factura = cur.fetchone()["p_factura"]
    with transaccion(usuario) as cur:
        cur.execute("SELECT * FROM facturas WHERE id_factura = %s", (id_factura,))
        return cur.fetchone()


def obtener_estadia(usuario: dict, id_estadia: int) -> dict:
    with transaccion(usuario) as cur:
        cur.execute("SELECT * FROM vw_estadias_detalle WHERE id_estadia = %s", (id_estadia,))
        fila = cur.fetchone()
    if not fila:
        raise ErrorNegocio(404, f"La estadía {id_estadia} no existe")
    return fila


def registrar_consumo(usuario: dict, id_estadia: int, datos) -> dict:
    """RF-12. El trigger BEFORE trg_validar_consumo rechaza estadias cerradas
    (RN-17) y copia el precio del catalogo."""
    with transaccion(usuario) as cur:
        cur.execute("INSERT INTO consumos (id_estadia, id_servicio, cantidad) VALUES (%s, %s, %s)"
                    " RETURNING *", (id_estadia, datos.id_servicio, datos.cantidad))
        return cur.fetchone()
