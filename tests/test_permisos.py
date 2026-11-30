"""Roles: autorizacion en la API y permisos reales en PostgreSQL (GRANT/REVOKE y RLS)."""
import psycopg
import pytest

from tests.conftest import ADMIN, TEST_DB


def como_rol(rol: str, id_huesped: int | None = None):
    conn = psycopg.connect(host=ADMIN["host"], port=ADMIN["port"], dbname=TEST_DB,
                           user="app_reservas", password="app_reservas_2026")
    conn.execute(f"SET LOCAL ROLE {rol}")
    if id_huesped:
        conn.execute("SELECT set_config('app.id_huesped', %s, true)", (str(id_huesped),))
    return conn


def test_app_no_es_superusuario(sql):
    fila = sql("SELECT rolsuper, rolinherit FROM pg_roles WHERE rolname = 'app_reservas'")[0]
    assert fila[0] is False


def test_recepcionista_no_modifica_tarifas_bd():
    with como_rol("rol_recepcionista") as conn:
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            conn.execute("UPDATE tipos_habitacion SET tarifa_noche = 1 WHERE id_tipo = 1")


def test_recepcionista_no_modifica_tarifas_api(cliente):
    r = cliente("recepcionista").put("/api/tipos-habitacion/1", json={"tarifa_noche": 1})
    assert r.status_code == 403


def test_gerente_no_inserta_bd():
    with como_rol("rol_gerente") as conn:
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            conn.execute("INSERT INTO servicios_adicionales (nombre, categoria, precio) VALUES ('X', 'spa', 1)")


def test_gerente_no_inserta_api(cliente):
    c = cliente("gerente")
    assert c.post("/api/servicios", json={"nombre": "X", "categoria": "spa", "precio": 1}).status_code == 403
    assert c.get("/api/reservas").status_code == 200          # pero si consulta


def test_app_sin_rol_no_lee_tablas():
    with psycopg.connect(host=ADMIN["host"], port=ADMIN["port"], dbname=TEST_DB,
                         user="app_reservas", password="app_reservas_2026") as conn:
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            conn.execute("SELECT * FROM reservas")


def test_huesped_solo_ve_sus_reservas_bd():
    with como_rol("rol_huesped", 1) as conn:
        huespedes = {f[0] for f in conn.execute("SELECT DISTINCT id_huesped FROM reservas").fetchall()}
        assert huespedes == {1}
        assert conn.execute("SELECT count(*) FROM vw_reservas_detalle WHERE id_huesped = 2").fetchone()[0] == 0


def test_huesped_no_consulta_ni_cancela_ajenas_api(cliente, sql):
    c = cliente("huesped")                              # laura, huesped 1
    assert all(r["id_huesped"] == 1 for r in c.get("/api/reservas").json())
    ajena = sql("SELECT id_reserva FROM reservas WHERE id_huesped = 2 AND estado = 'confirmada' LIMIT 1")[0][0]
    assert c.get(f"/api/reservas/{ajena}").status_code == 404
    r = c.post(f"/api/reservas/{ajena}/cancelar", json={"motivo": "Intento ajeno"})
    assert r.status_code == 404
    assert sql("SELECT estado FROM reservas WHERE id_reserva = %s", (ajena,))[0][0] == "confirmada"
    assert c.get("/api/huespedes/2/reservas").status_code == 403
    assert c.get(f"/api/reservas/{ajena}/historial").status_code == 404


def test_huesped_reserva_para_si_mismo(cliente):
    c = cliente("huesped")
    r = c.post("/api/reservas", json={"id_huesped": 2, "fecha_entrada": "2027-12-01", "fecha_salida": "2027-12-02",
                                       "cantidad_personas": 1, "habitaciones": [11]})
    assert r.status_code == 201 and r.json()["id_huesped"] == 1     # se ignora el id enviado
    id_ = r.json()["id_reserva"]
    assert c.post(f"/api/reservas/{id_}/cancelar", json={"motivo": "Ya no viajo"}).status_code == 200
    assert c.post(f"/api/reservas/{id_}/confirmar").status_code == 403   # confirmar es de recepcion


def test_huesped_no_inserta_reserva_ajena_bd():
    """Aunque se salte la API, la politica de fila impide crear reservas a nombre de otro."""
    with como_rol("rol_huesped", 1) as conn:
        with pytest.raises(psycopg.errors.RaiseException, match="no existe"):
            conn.execute("CALL pr_crear_reserva(2, '2027-12-05', '2027-12-06', 1, ARRAY[11], NULL)")
    with como_rol("rol_huesped", 1) as conn:
        with pytest.raises(psycopg.errors.InsufficientPrivilege):
            conn.execute("INSERT INTO reservas (id_huesped, fecha_entrada, fecha_salida, cantidad_personas) "
                         "VALUES (2, '2027-12-05', '2027-12-06', 1)")


def test_sin_sesion_401(app):
    from fastapi.testclient import TestClient
    assert TestClient(app).get("/api/reservas").status_code == 401


def test_login_incorrecto_401(app):
    from fastapi.testclient import TestClient
    r = TestClient(app).post("/api/auth/login", json={"usuario": "recepcion", "contrasena": "malaclave"})
    assert r.status_code == 401


def test_registro_huesped(app):
    from fastapi.testclient import TestClient
    c = TestClient(app)
    r = c.post("/api/auth/registro", json={"usuario": "nuevo.huesped", "contrasena": "Clave12345",
               "tipo_documento": "PA", "numero_documento": "ZZ998877", "nombres": "Nuevo", "apellidos": "Huésped",
               "correo": "nuevo@correo.com", "pais_origen": "Ecuador"})
    assert r.status_code == 201 and r.json()["rol"] == "huesped"
    assert c.get("/api/auth/me").json()["usuario"] == "nuevo.huesped"
    assert c.get("/api/reservas").json() == []
