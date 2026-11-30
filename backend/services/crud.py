"""Operaciones CRUD genericas con SQL explicito y parametrizado.

Los nombres de tabla y columnas salen siempre del codigo del router (nunca del
cliente) y se escapan con psycopg.sql.Identifier; los valores van como
parametros %s. Las restricciones (UNIQUE, FK, CHECK) y los triggers los valida
PostgreSQL; sus errores se traducen a HTTP en exceptions.py.
"""
from psycopg import sql

from backend.database import transaccion
from backend.exceptions import ErrorNegocio


def listar(usuario: dict, tabla: str, pk: str, filtro: tuple[str, object] | None = None) -> list[dict]:
    consulta = sql.SQL("SELECT * FROM {}").format(sql.Identifier(tabla))
    params: tuple = ()
    if filtro:
        consulta += sql.SQL(" WHERE {} = %s").format(sql.Identifier(filtro[0]))
        params = (filtro[1],)
    consulta += sql.SQL(" ORDER BY {}").format(sql.Identifier(pk))
    with transaccion(usuario) as cur:
        cur.execute(consulta, params)
        return cur.fetchall()


def obtener(usuario: dict, tabla: str, pk: str, id_: int, nombre: str) -> dict:
    with transaccion(usuario) as cur:
        cur.execute(sql.SQL("SELECT * FROM {} WHERE {} = %s").format(
            sql.Identifier(tabla), sql.Identifier(pk)), (id_,))
        fila = cur.fetchone()
    if not fila:
        raise ErrorNegocio(404, f"{nombre} {id_} no existe")
    return fila


def crear(usuario: dict, tabla: str, datos: dict) -> dict:
    columnas = list(datos)
    consulta = sql.SQL("INSERT INTO {} ({}) VALUES ({}) RETURNING *").format(
        sql.Identifier(tabla),
        sql.SQL(", ").join(map(sql.Identifier, columnas)),
        sql.SQL(", ").join(sql.Placeholder() * len(columnas)))
    with transaccion(usuario) as cur:
        cur.execute(consulta, [datos[c] for c in columnas])
        return cur.fetchone()


def actualizar(usuario: dict, tabla: str, pk: str, id_: int, datos: dict, nombre: str) -> dict:
    """PUT: actualiza solo los campos enviados."""
    if not datos:
        raise ErrorNegocio(400, "No se envió ningún campo para actualizar")
    asignaciones = sql.SQL(", ").join(
        sql.SQL("{} = %s").format(sql.Identifier(c)) for c in datos)
    consulta = sql.SQL("UPDATE {} SET {} WHERE {} = %s RETURNING *").format(
        sql.Identifier(tabla), asignaciones, sql.Identifier(pk))
    with transaccion(usuario) as cur:
        cur.execute(consulta, [*datos.values(), id_])
        fila = cur.fetchone()
    if not fila:
        raise ErrorNegocio(404, f"{nombre} {id_} no existe")
    return fila


def eliminar(usuario: dict, tabla: str, pk: str, id_: int, nombre: str) -> None:
    """DELETE sin cascada: si hay filas hijas, la FK con ON DELETE RESTRICT responde 409."""
    with transaccion(usuario) as cur:
        cur.execute(sql.SQL("DELETE FROM {} WHERE {} = %s").format(
            sql.Identifier(tabla), sql.Identifier(pk)), (id_,))
        if cur.rowcount == 0:
            raise ErrorNegocio(404, f"{nombre} {id_} no existe")
