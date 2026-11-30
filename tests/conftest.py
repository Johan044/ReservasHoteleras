"""Configuracion de Pytest.

Las pruebas usan una base EXCLUSIVA (reservas_test por defecto) que se borra y
se vuelve a crear al inicio con los scripts sql/01 a sql/06. Nunca se tocan
la base de demostracion ni la de produccion. No se usa SQLite: los
procedimientos, triggers, bloqueos y roles solo existen en PostgreSQL.

Variables de entorno (opcionales):
  TEST_DB_NAME        base de pruebas (reservas_test)
  TEST_PG_HOST/PORT   servidor (localhost / 5432)
  TEST_PG_SUPERUSER   usuario administrador para crear la base (postgres)
  TEST_PG_PASSWORD    su contrasena (postgres)
  DB_PASSWORD         contrasena de app_reservas (app_reservas_2026)
"""
import os
from pathlib import Path

import psycopg
import pytest

RAIZ = Path(__file__).resolve().parent.parent
TEST_DB = os.getenv("TEST_DB_NAME", "reservas_test")
ADMIN = dict(host=os.getenv("TEST_PG_HOST", "localhost"), port=int(os.getenv("TEST_PG_PORT", "5432")),
             user=os.getenv("TEST_PG_SUPERUSER", "postgres"), password=os.getenv("TEST_PG_PASSWORD", "postgres"))

# La API de las pruebas apunta a la base de pruebas (antes de importar backend)
os.environ["DB_NAME"] = TEST_DB
os.environ["DB_HOST"] = ADMIN["host"]
os.environ["DB_PORT"] = str(ADMIN["port"])
os.environ["DB_USER"] = "app_reservas"
os.environ.setdefault("DB_PASSWORD", "app_reservas_2026")
os.environ.setdefault("SECRET_KEY", "clave-de-pruebas")

SCRIPTS = ["01_create.sql", "02_datos.sql", "03_procedimientos_triggers.sql",
           "04_vistas_indices.sql", "05_consultas_negocio.sql", "06_roles_permisos.sql"]

USUARIOS = {
    "recepcionista": ("recepcion", "Recepcion123*"),
    "administrador": ("admin", "Admin123*"),
    "gerente": ("gerente", "Gerente123*"),
    "huesped": ("laura", "Huesped123*"),       # huesped 1
    "huesped2": ("andres", "Huesped123*"),     # huesped 2
}


def admin_conn(dbname: str = TEST_DB) -> psycopg.Connection:
    return psycopg.connect(**ADMIN, dbname=dbname, autocommit=True)


def ejecutar_script(ruta: Path) -> None:
    with admin_conn() as conn:
        conn.execute(ruta.read_text(encoding="utf-8"))


@pytest.fixture(scope="session", autouse=True)
def base_de_pruebas():
    """Crea la base de pruebas desde cero con los scripts de instalacion."""
    with admin_conn("postgres") as conn:
        conn.execute(f'DROP DATABASE IF EXISTS "{TEST_DB}" WITH (FORCE)')
        conn.execute(f'CREATE DATABASE "{TEST_DB}"')
    for nombre in SCRIPTS:
        ejecutar_script(RAIZ / "sql" / nombre)
    yield


@pytest.fixture(scope="session")
def app():
    from backend.main import app as aplicacion
    return aplicacion


@pytest.fixture
def cliente(app):
    """Devuelve una funcion cliente(rol) con la sesion ya iniciada."""
    from fastapi.testclient import TestClient

    def _cliente(rol: str):
        c = TestClient(app)
        usuario, clave = USUARIOS[rol]
        r = c.post("/api/auth/login", json={"usuario": usuario, "contrasena": clave})
        assert r.status_code == 200, r.text
        return c
    return _cliente


@pytest.fixture
def sql():
    """Consulta directa como superusuario para verificar el estado de la base."""
    def _sql(consulta: str, params=None):
        with admin_conn() as conn:
            cur = conn.execute(consulta, params)
            return cur.fetchall() if cur.description else None
    return _sql
