"""Punto de entrada de la API REST de ReservasHoteleras.

Ejecutar desde la raiz del proyecto:  python -m uvicorn backend.main:app --reload
Interfaz: http://localhost:8000   Swagger: http://localhost:8000/docs
"""
import logging

from fastapi import FastAPI
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles
from starlette.middleware.sessions import SessionMiddleware

from backend.config import RAIZ, config
from backend.exceptions import registrar_manejadores
from backend.routers import (auth, estadias, habitaciones, huespedes, pagos, reportes, reservas,
                             servicios, tipos_habitacion)

logging.basicConfig(level=logging.INFO)

app = FastAPI(
    title="ReservasHoteleras API",
    version="1.0.0",
    description="API REST del sistema de reservas del Hotel Mirador Andino. "
                "La lógica de negocio vive en PostgreSQL (procedimientos, triggers y vistas). "
                "Inicie sesión con POST /api/auth/login para probar los endpoints protegidos.",
)

# Sesion en cookie firmada (HttpOnly). Expira a las 8 horas.
app.add_middleware(SessionMiddleware, secret_key=config.SECRET_KEY,
                   session_cookie="reservas_sesion", max_age=8 * 3600, same_site="lax")

registrar_manejadores(app)

for modulo in (auth, huespedes, tipos_habitacion, habitaciones, servicios, pagos,
               reservas, estadias, reportes):
    app.include_router(modulo.router)

FRONTEND = RAIZ / "frontend"
app.mount("/css", StaticFiles(directory=FRONTEND / "css"), name="css")
app.mount("/js", StaticFiles(directory=FRONTEND / "js"), name="js")
# Bootstrap 5.3.3 copiado en el proyecto: la interfaz funciona sin internet en la sustentacion.
app.mount("/vendor", StaticFiles(directory=FRONTEND / "vendor"), name="vendor")
app.mount("/img", StaticFiles(directory=FRONTEND / "img"), name="img")


@app.get("/", include_in_schema=False)
def inicio():
    return FileResponse(FRONTEND / "index.html")


@app.get("/login", include_in_schema=False)
def pagina_login():
    return FileResponse(FRONTEND / "login.html")
