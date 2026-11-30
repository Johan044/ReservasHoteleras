"""R2: CRUD de las cinco entidades con sus codigos HTTP (200, 201, 204, 400, 404, 409)."""
import uuid

import pytest


def test_crud_huespedes(cliente):
    c = cliente("recepcionista")
    doc = str(uuid.uuid4().int)[:10]
    nuevo = {"tipo_documento": "CC", "numero_documento": doc, "nombres": "Ana", "apellidos": "Prueba",
             "correo": "ana.prueba@correo.com", "pais_origen": "Colombia"}
    r = c.post("/api/huespedes", json=nuevo)
    assert r.status_code == 201
    id_ = r.json()["id_huesped"]
    assert c.get(f"/api/huespedes/{id_}").status_code == 200
    assert any(h["id_huesped"] == id_ for h in c.get("/api/huespedes").json())
    r = c.put(f"/api/huespedes/{id_}", json={"telefono": "3000000000"})
    assert r.status_code == 200 and r.json()["telefono"] == "3000000000"
    # UNIQUE (RN-01) -> 409
    r = c.post("/api/huespedes", json=nuevo)
    assert r.status_code == 409 and "RN-01" in r.json()["message"]
    assert c.delete(f"/api/huespedes/{id_}").status_code == 204
    assert c.get(f"/api/huespedes/{id_}").status_code == 404


def test_crud_tipos_y_habitaciones(cliente):
    c = cliente("administrador")
    nombre = "Tipo " + uuid.uuid4().hex[:6]
    r = c.post("/api/tipos-habitacion", json={"nombre": nombre, "capacidad_maxima": 2, "tarifa_noche": 200000})
    assert r.status_code == 201
    id_tipo = r.json()["id_tipo"]
    # RF-04: modificar tarifa
    r = c.put(f"/api/tipos-habitacion/{id_tipo}", json={"tarifa_noche": 210000})
    assert r.status_code == 200 and float(r.json()["tarifa_noche"]) == 210000
    # CHECK RN-05 -> 409
    r = c.put(f"/api/tipos-habitacion/{id_tipo}", json={"tarifa_noche": 0})
    assert r.status_code == 409 and "RN-05" in r.json()["message"]
    # Habitacion de ese tipo
    numero = str(900 + uuid.uuid4().int % 99)
    r = c.post("/api/habitaciones", json={"numero": numero, "piso": 9, "id_tipo": id_tipo})
    assert r.status_code == 201
    id_hab = r.json()["id_habitacion"]
    # RF-05: estado a mantenimiento y de vuelta
    assert c.put(f"/api/habitaciones/{id_hab}", json={"estado": "mantenimiento"}).json()["estado"] == "mantenimiento"
    assert c.put(f"/api/habitaciones/{id_hab}", json={"estado": "disponible"}).status_code == 200
    # FK invalida -> 409
    r = c.post("/api/habitaciones", json={"numero": "X" + numero, "piso": 9, "id_tipo": 99999})
    assert r.status_code == 409
    # No se puede borrar un tipo con habitaciones (ON DELETE RESTRICT) -> 409
    assert c.delete(f"/api/tipos-habitacion/{id_tipo}").status_code == 409
    assert c.delete(f"/api/habitaciones/{id_hab}").status_code == 204
    assert c.delete(f"/api/tipos-habitacion/{id_tipo}").status_code == 204
    assert c.get(f"/api/habitaciones/{id_hab}").status_code == 404


def test_crud_servicios(cliente):
    c = cliente("administrador")
    r = c.post("/api/servicios", json={"nombre": "Parqueadero " + uuid.uuid4().hex[:4], "categoria": "otros", "precio": 20000})
    assert r.status_code == 201
    id_ = r.json()["id_servicio"]
    assert c.get(f"/api/servicios/{id_}").status_code == 200
    assert c.put(f"/api/servicios/{id_}", json={"precio": 25000}).status_code == 200
    assert c.put(f"/api/servicios/{id_}", json={"precio": -1}).status_code == 409   # RN-14
    assert c.delete(f"/api/servicios/{id_}").status_code == 204
    # Servicio con consumos: RESTRICT -> 409
    assert c.delete("/api/servicios/1").status_code == 409


def test_crud_pagos(cliente):
    c = cliente("recepcionista")
    # reserva 39 confirmada y sin factura
    r = c.post("/api/pagos", json={"id_reserva": 39, "valor": 50000, "medio": "efectivo"})
    assert r.status_code == 201
    id_ = r.json()["id_pago"]
    assert c.get(f"/api/pagos/{id_}").status_code == 200
    assert c.put(f"/api/pagos/{id_}", json={"valor": 60000}).status_code == 200
    assert c.delete(f"/api/pagos/{id_}").status_code == 204
    assert c.get(f"/api/pagos/{id_}").status_code == 404
    # FK invalida -> 409; valor cero -> 400 por validacion de Pydantic? no: llega a la base -> 409 (RN-13)
    assert c.post("/api/pagos", json={"id_reserva": 99999, "valor": 1, "medio": "efectivo"}).status_code == 409
    assert c.post("/api/pagos", json={"id_reserva": 39, "valor": 0, "medio": "efectivo"}).status_code == 409
    # Pago de una reserva ya facturada -> 400 (trigger trg_validar_pago)
    r = c.post("/api/pagos", json={"id_reserva": 1, "valor": 1000, "medio": "efectivo"})
    assert r.status_code == 400 and "factura" in r.json()["message"]


@pytest.mark.parametrize("url", ["/api/huespedes/99999", "/api/tipos-habitacion/99999", "/api/habitaciones/99999",
                                 "/api/servicios/99999", "/api/pagos/99999", "/api/reservas/99999"])
def test_recurso_inexistente_404(cliente, url):
    r = cliente("recepcionista").get(url)
    assert r.status_code == 404
    assert set(r.json()) == {"status", "error", "message", "path"}


def test_validacion_devuelve_400(cliente):
    r = cliente("recepcionista").post("/api/huespedes", json={"tipo_documento": "XX"})
    assert r.status_code == 400 and r.json()["status"] == 400
