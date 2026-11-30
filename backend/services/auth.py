"""Autenticacion con sesiones firmadas (cookie) y autorizacion por rol.

La contrasena se verifica en Python con Argon2 (pwdlib); en la base solo se
guarda el hash. La sesion guarda id, usuario, rol e id_huesped.
La autorizacion se aplica dos veces: aqui (rol permitido por endpoint) y en
PostgreSQL (GRANT/REVOKE y politicas de fila del rol activado con SET LOCAL ROLE).
"""
from fastapi import Depends, Request
from pwdlib import PasswordHash

from backend.database import conectar, transaccion
from backend.exceptions import ErrorNegocio

hasher = PasswordHash.recommended()   # Argon2id


def autenticar(usuario: str, contrasena: str) -> dict:
    # Solo esta consulta se hace sin rol: app_reservas tiene SELECT sobre usuarios_app.
    with conectar() as conn:
        fila = conn.execute(
            "SELECT id_usuario, usuario, hash_contrasena, rol, id_huesped, activo"
            " FROM usuarios_app WHERE usuario = %s", (usuario,)).fetchone()
    if not fila or not fila["activo"] or not hasher.verify(contrasena, fila["hash_contrasena"]):
        raise ErrorNegocio(401, "Usuario o contraseña incorrectos")
    return {k: fila[k] for k in ("id_usuario", "usuario", "rol", "id_huesped")}


def registrar_huesped(datos) -> int:
    """Crea huesped + usuario con fn_registrar_huesped_usuario (una transaccion)."""
    with transaccion() as cur:
        cur.execute(
            "SELECT fn_registrar_huesped_usuario(%s,%s,%s,%s,%s,%s,%s,%s,%s) AS id",
            (datos.tipo_documento, datos.numero_documento, datos.nombres, datos.apellidos,
             datos.telefono, datos.correo, datos.pais_origen, datos.usuario,
             hasher.hash(datos.contrasena)))
        return cur.fetchone()["id"]


def usuario_actual(request: Request) -> dict:
    usuario = request.session.get("usuario")
    if not usuario:
        raise ErrorNegocio(401, "Debe iniciar sesión")
    return usuario


def requiere(*roles: str):
    """Dependencia de FastAPI: solo deja pasar a los roles indicados."""
    def verificar(usuario: dict = Depends(usuario_actual)) -> dict:
        if usuario["rol"] not in roles:
            raise ErrorNegocio(403, f"El rol {usuario['rol']} no puede realizar esta operación")
        return usuario
    return verificar


# Grupos de roles usados por los routers
PERSONAL = ("recepcionista", "administrador", "gerente")
TODOS = ("huesped",) + PERSONAL
