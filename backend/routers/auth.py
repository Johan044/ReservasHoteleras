"""Inicio y cierre de sesion, usuario actual y registro de huespedes."""
from fastapi import APIRouter, Depends, Request, status

from backend.schemas.reservas import Login, Registro
from backend.services import auth

router = APIRouter(prefix="/api/auth", tags=["Autenticación"])


@router.post("/login", summary="Iniciar sesión")
def login(datos: Login, request: Request):
    usuario = auth.autenticar(datos.usuario, datos.contrasena)
    request.session.clear()
    request.session["usuario"] = usuario
    return usuario


@router.post("/logout", summary="Cerrar sesión")
def logout(request: Request):
    request.session.clear()
    return {"message": "Sesión cerrada"}


@router.get("/me", summary="Usuario de la sesión")
def me(usuario: dict = Depends(auth.usuario_actual)):
    return usuario


@router.post("/registro", status_code=status.HTTP_201_CREATED, summary="Registro de huésped (RF-01)")
def registro(datos: Registro, request: Request):
    id_huesped = auth.registrar_huesped(datos)
    usuario = auth.autenticar(datos.usuario, datos.contrasena)
    request.session.clear()
    request.session["usuario"] = usuario
    return {"id_huesped": id_huesped, **usuario}
