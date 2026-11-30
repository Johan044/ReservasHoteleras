"""Configuracion leida de variables de entorno (archivo .env en la raiz)."""
import os
from pathlib import Path

from dotenv import load_dotenv

RAIZ = Path(__file__).resolve().parent.parent
load_dotenv(RAIZ / ".env")


class Config:
    DB_HOST = os.getenv("DB_HOST", "localhost")
    DB_PORT = int(os.getenv("DB_PORT", "5432"))
    DB_NAME = os.getenv("DB_NAME", "reservas_hoteleras")
    DB_USER = os.getenv("DB_USER", "app_reservas")
    DB_PASSWORD = os.getenv("DB_PASSWORD", "")
    APP_PORT = int(os.getenv("APP_PORT", "8000"))
    SECRET_KEY = os.getenv("SECRET_KEY", "clave-de-desarrollo-no-usar-en-produccion")


config = Config()
