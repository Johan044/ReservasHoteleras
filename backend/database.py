"""Conexiones a PostgreSQL con Psycopg 3.

Cada operacion abre su propia conexion (no hay una conexion global compartida
entre peticiones) y la usa dentro de una sola transaccion:

    with transaccion(usuario) as cur:
        cur.execute(...)

- Al entrar: BEGIN (nivel READ COMMITTED, el de PostgreSQL por defecto),
  SET LOCAL ROLE al rol del usuario y set_config(..., true) con el usuario web.
  LOCAL / true hace que el rol y las variables desaparezcan con la transaccion.
- Al salir sin errores: COMMIT. Los triggers diferidos (RN-16) se ejecutan en
  ese COMMIT; si fallan, la excepcion sale del bloque y la peticion responde
  con error. Ninguna respuesta exitosa se envia antes del COMMIT.
- Si ocurre cualquier excepcion: ROLLBACK automatico y la excepcion se propaga
  hasta los manejadores de exceptions.py.
"""
from contextlib import contextmanager

import psycopg
from psycopg import sql
from psycopg.rows import dict_row

from backend.config import config

# Rol de la aplicacion -> rol de PostgreSQL (lista cerrada: nunca viene del cliente)
ROLES_BD = {
    "huesped": "rol_huesped",
    "recepcionista": "rol_recepcionista",
    "administrador": "rol_administrador",
    "gerente": "rol_gerente",
}


def conninfo() -> str:
    return psycopg.conninfo.make_conninfo(
        host=config.DB_HOST, port=config.DB_PORT, dbname=config.DB_NAME,
        user=config.DB_USER, password=config.DB_PASSWORD,
        application_name="ReservasHoteleras",
    )


def conectar() -> psycopg.Connection:
    """Conexion nueva; las filas se devuelven como diccionarios."""
    return psycopg.connect(conninfo(), row_factory=dict_row)


def activar_usuario(cur: psycopg.Cursor, usuario: dict | None) -> None:
    """Activa el rol de PostgreSQL del usuario solo para la transaccion actual."""
    if not usuario:
        return
    rol_bd = ROLES_BD[usuario["rol"]]
    cur.execute(sql.SQL("SET LOCAL ROLE {}").format(sql.Identifier(rol_bd)))
    cur.execute(
        "SELECT set_config('app.usuario', %s, true), set_config('app.rol', %s, true),"
        " set_config('app.id_huesped', %s, true)",
        (usuario["usuario"], rol_bd,
         str(usuario["id_huesped"]) if usuario.get("id_huesped") else ""),
    )


@contextmanager
def transaccion(usuario: dict | None = None):
    """Una conexion, una transaccion, un cursor. COMMIT al salir o ROLLBACK si hay error."""
    with conectar() as conn:
        with conn.transaction():
            with conn.cursor() as cur:
                activar_usuario(cur, usuario)
                yield cur
        # Aqui la transaccion ya se confirmo (o se lanzo la excepcion del COMMIT).
