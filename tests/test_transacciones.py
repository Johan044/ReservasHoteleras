"""R8: RF-07 como una sola transaccion. Rollback despues de una escritura y
concurrencia con dos conexiones independientes."""
import threading
import time
from pathlib import Path

import psycopg
import pytest

from tests.conftest import ADMIN, RAIZ, TEST_DB, ejecutar_script


def test_rollback_despues_de_escribir(cliente, sql):
    """El trigger de prueba falla al insertar la 2a habitacion, cuando la
    cabecera y la 1a habitacion ya se escribieron: no debe quedar nada."""
    ejecutar_script(RAIZ / "sql/pruebas/rollback_preparacion.sql")
    try:
        antes = sql("SELECT (SELECT count(*) FROM reservas), (SELECT count(*) FROM reserva_habitaciones)")[0]
        r = cliente("recepcionista").post("/api/reservas", json={
            "id_huesped": 5, "fecha_entrada": "2027-02-10", "fecha_salida": "2027-02-12",
            "cantidad_personas": 2, "habitaciones": [21, 24]})
        assert r.status_code == 400
        msg = r.json()["message"]
        assert "PRUEBA DE ROLLBACK" in msg and "1 habitación(es) insertadas" in msg
        id_fallida = int(msg.split("la reserva ")[1].split(" ")[0])
        despues = sql("SELECT (SELECT count(*) FROM reservas), (SELECT count(*) FROM reserva_habitaciones)")[0]
        assert antes == despues
        assert sql("SELECT * FROM reservas WHERE id_reserva = %s", (id_fallida,)) == []
        assert sql("SELECT * FROM reserva_habitaciones WHERE id_reserva = %s", (id_fallida,)) == []
    finally:
        ejecutar_script(RAIZ / "sql/pruebas/rollback_limpieza.sql")


def test_trigger_diferido_falla_en_commit(sql):
    """RN-16 se valida en el COMMIT: el UPDATE pasa, el COMMIT falla y se revierte."""
    with psycopg.connect(**ADMIN, dbname=TEST_DB) as conn:
        conn.execute("UPDATE reservas SET cantidad_personas = 9 WHERE id_reserva = 43")
        with pytest.raises(psycopg.errors.RaiseException, match="admiten"):
            conn.commit()
    assert sql("SELECT cantidad_personas FROM reservas WHERE id_reserva = 43")[0][0] == 2


def conexion_recepcion():
    conn = psycopg.connect(host=ADMIN["host"], port=ADMIN["port"], dbname=TEST_DB,
                           user="app_reservas", password="app_reservas_2026", application_name="prueba_concurrencia")
    conn.execute("SET LOCAL ROLE rol_recepcionista")
    return conn


def test_concurrencia_misma_habitacion(sql):
    """Dos sesiones reservan la 104 (id 4) con fechas cruzadas: B espera el
    bloqueo FOR UPDATE de A, A confirma y B es rechazada."""
    resultado = {}
    a = conexion_recepcion()
    a.execute("CALL pr_crear_reserva(5, '2027-10-12', '2027-10-14', 2, ARRAY[4], NULL)")   # A tiene el bloqueo

    def sesion_b():
        b = conexion_recepcion()
        b.execute("SET application_name = 'sesion_B'")
        try:
            b.execute("CALL pr_crear_reserva(6, '2027-10-13', '2027-10-15', 2, ARRAY[4], NULL)")
            b.commit()
            resultado["b"] = "ok"
        except psycopg.Error as e:
            b.rollback()
            resultado["b"] = e.diag.message_primary
        finally:
            b.close()

    hilo = threading.Thread(target=sesion_b)
    hilo.start()
    # B debe quedar esperando un bloqueo de fila (wait_event_type = Lock)
    esperando = []
    for _ in range(50):
        esperando = sql("SELECT wait_event_type FROM pg_stat_activity WHERE application_name = 'sesion_B'")
        if esperando and esperando[0][0] == "Lock":
            break
        time.sleep(0.1)
    assert esperando and esperando[0][0] == "Lock"
    a.commit()
    a.close()
    hilo.join(10)
    assert "ya está reservada" in resultado["b"]
    filas = sql("""SELECT count(*) FROM reservas r JOIN reserva_habitaciones rh USING (id_reserva)
                   WHERE rh.id_habitacion = 4 AND r.estado <> 'cancelada'
                     AND r.fecha_entrada < '2027-10-15' AND r.fecha_salida > '2027-10-12'""")
    assert filas[0][0] == 1


def test_repeatable_read_rechazado():
    conn = conexion_recepcion()
    conn.rollback()
    conn.execute("BEGIN ISOLATION LEVEL REPEATABLE READ")
    conn.execute("SET LOCAL ROLE rol_recepcionista")
    with pytest.raises(psycopg.errors.RaiseException, match="READ COMMITTED"):
        conn.execute("CALL pr_crear_reserva(5, '2027-11-01', '2027-11-02', 1, ARRAY[1], NULL)")
    conn.close()
