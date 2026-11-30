"""R3, R4, R5, R6: flujo de reservas con procedimientos, triggers, vistas y subconsultas."""


def crear(c, **datos):
    return c.post("/api/reservas", json=datos)


def test_disponibilidad(cliente):
    c = cliente("recepcionista")
    r = c.get("/api/disponibilidad", params={"entrada": "2027-05-01", "salida": "2027-05-03", "personas": 5})
    assert r.status_code == 200
    filas = r.json()
    numeros = {f["numero"] for f in filas}
    assert "303" not in numeros                          # en mantenimiento
    assert "102" in numeros                              # ocupada hoy, libre en mayo de 2027
    assert any(not f["cubre_sola"] for f in filas)       # no filtra por capacidad individual
    # Error de la funcion (RAISE EXCEPTION) -> 400 con su mensaje
    r = c.get("/api/disponibilidad", params={"entrada": "2027-05-03", "salida": "2027-05-01", "personas": 1})
    assert r.status_code == 400 and "posterior" in r.json()["message"]


def test_flujo_completo_reserva(cliente, sql):
    c = cliente("recepcionista")
    # RF-07: dos habitaciones (Doble 2 + Familiar 4) para 5 personas
    r = crear(c, id_huesped=5, fecha_entrada="2027-06-01", fecha_salida="2027-06-04", cantidad_personas=5, habitaciones=[2, 3])
    assert r.status_code == 201, r.text
    reserva = r.json()
    assert reserva["estado"] == "pendiente"                                  # RN-09
    assert float(reserva["valor_alojamiento"]) == (230000 + 350000) * 3      # calculado en PostgreSQL
    assert reserva["habitaciones"] == "102 Doble, 103 Familiar"              # vista agrupada
    id_ = reserva["id_reserva"]
    # Vista: una sola fila por reserva aunque tenga dos habitaciones
    assert sum(1 for x in c.get("/api/reservas").json() if x["id_reserva"] == id_) == 1

    # Check-in sin confirmar -> 400
    assert c.post(f"/api/reservas/{id_}/checkin").status_code == 400
    # Confirmar (trigger AFTER escribe en historial)
    assert c.post(f"/api/reservas/{id_}/confirmar").json()["estado"] == "confirmada"
    hist = c.get(f"/api/reservas/{id_}/historial").json()
    assert hist[-1]["estado_anterior"] == "pendiente" and hist[-1]["estado_nuevo"] == "confirmada"
    assert hist[-1]["usuario_bd"] == "recepcion (rol_recepcionista)"         # auditoria con el usuario web

    # Liberar las habitaciones 102 y 103 (ocupadas por la estadia en curso de la reserva 36) para el check-in
    est36 = sql("SELECT id_estadia FROM estadias WHERE id_reserva = 36")[0][0]
    assert c.post(f"/api/estadias/{est36}/checkout").status_code == 200

    r = c.post(f"/api/reservas/{id_}/checkin")
    assert r.status_code == 200, r.text
    id_estadia = r.json()["id_estadia"]
    # Consumo: precio tomado del catalogo por el trigger
    r = c.post(f"/api/estadias/{id_estadia}/consumos", json={"id_servicio": 4, "cantidad": 2})
    assert r.status_code == 201 and float(r.json()["precio_unitario"]) == 125000
    # Pago
    assert c.post("/api/pagos", json={"id_reserva": id_, "valor": 1000000, "medio": "tarjeta", "concepto": "anticipo"}).status_code == 201
    # Check-out y factura
    r = c.post(f"/api/estadias/{id_estadia}/checkout")
    assert r.status_code == 200, r.text
    f = r.json()
    assert float(f["subtotal_noches"]) == 1740000 and float(f["subtotal_consumos"]) == 250000
    assert float(f["total"]) == 1990000 and float(f["saldo"]) == 990000
    assert c.get(f"/api/estadias/{id_estadia}/factura").status_code == 200
    assert c.get(f"/api/reservas/{id_}").json()["estado"] == "finalizada"
    # Trigger BEFORE RN-17 desde la API: consumo despues del check-out -> 400
    r = c.post(f"/api/estadias/{id_estadia}/consumos", json={"id_servicio": 1, "cantidad": 1})
    assert r.status_code == 400 and "check-out" in r.json()["message"]
    # Segundo check-out -> 400
    assert c.post(f"/api/estadias/{id_estadia}/checkout").status_code == 400
    estados = [h["estado_nuevo"] for h in c.get(f"/api/reservas/{id_}/historial").json()]
    assert estados == ["confirmada", "en curso", "finalizada"]


def test_reserva_fechas_cruzadas(cliente):
    c = cliente("recepcionista")
    assert crear(c, id_huesped=1, fecha_entrada="2027-07-01", fecha_salida="2027-07-05", cantidad_personas=1, habitaciones=[16]).status_code == 201
    r = crear(c, id_huesped=2, fecha_entrada="2027-07-04", fecha_salida="2027-07-06", cantidad_personas=1, habitaciones=[16])
    assert r.status_code == 400 and "ya está reservada" in r.json()["message"]
    # El dia de salida queda libre: entrar el 5 si se puede
    assert crear(c, id_huesped=2, fecha_entrada="2027-07-05", fecha_salida="2027-07-06", cantidad_personas=1, habitaciones=[16]).status_code == 201


def test_capacidad_insuficiente(cliente):
    r = crear(cliente("recepcionista"), id_huesped=1, fecha_entrada="2027-08-01", fecha_salida="2027-08-02",
              cantidad_personas=3, habitaciones=[17])
    assert r.status_code == 400 and "Capacidad insuficiente" in r.json()["message"]


def test_habitacion_en_mantenimiento(cliente):
    r = crear(cliente("recepcionista"), id_huesped=1, fecha_entrada="2027-08-01", fecha_salida="2027-08-02",
              cantidad_personas=1, habitaciones=[23])
    assert r.status_code == 400 and "mantenimiento" in r.json()["message"]


def test_cancelacion_e_historial(cliente):
    c = cliente("recepcionista")
    id_ = crear(c, id_huesped=3, fecha_entrada="2027-09-01", fecha_salida="2027-09-03", cantidad_personas=1, habitaciones=[18]).json()["id_reserva"]
    assert c.post(f"/api/reservas/{id_}/cancelar", json={"motivo": "Cambio de planes"}).json()["estado"] == "cancelada"
    hist = c.get(f"/api/reservas/{id_}/historial").json()
    assert [(h["estado_anterior"], h["estado_nuevo"]) for h in hist] == [("pendiente", "cancelada")]
    # Cancelar otra vez -> 400
    assert c.post(f"/api/reservas/{id_}/cancelar", json={"motivo": "Otra vez"}).status_code == 400
    # La habitacion queda libre otra vez para esas fechas
    assert crear(c, id_huesped=4, fecha_entrada="2027-09-01", fecha_salida="2027-09-03", cantidad_personas=1, habitaciones=[18]).status_code == 201


def test_subconsultas_y_reportes(cliente):
    c = cliente("gerente")
    for n in range(1, 11):
        r = c.get(f"/api/reportes/preguntas/{n}")
        assert r.status_code == 200, (n, r.text)
    p7 = c.get("/api/reportes/preguntas/7").json()["filas"]                  # NOT EXISTS
    assert {f["numero"] for f in p7} >= {"303", "304"}
    p9 = c.get("/api/reportes/preguntas/9").json()["filas"]                  # correlacionada
    assert all(float(f["noches"]) > float(f["promedio_mes"]) for f in p9)
    assert c.get("/api/reportes/preguntas/11").status_code == 404
    oc = c.get("/api/reportes/ocupacion", params={"anio": 2026}).json()
    assert len(oc) == 12 * 5 and all(0 <= float(f["porcentaje"]) <= 100 for f in oc)
    assert c.get("/api/reportes/ingresos").status_code == 200
    assert c.get("/api/reportes/cancelaciones").status_code == 200
    assert c.get("/api/dashboard").json()["total_habitaciones"] >= 24
