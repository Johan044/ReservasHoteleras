-- =====================================================================
-- Pruebas de funciones y procedimientos (R3). Base de PRUEBAS: modifica datos.
-- Correccion frente a la entrega 2: PostgreSQL no admite subconsultas como
-- argumento de CALL ("cannot use subquery in CALL argument"); cuando se
-- necesita un ID calculado se usa un bloque DO con variables.
-- =====================================================================

-- RF-06 exito: habitaciones libres del 2 al 4 de diciembre para 5 personas.
-- No filtra por capacidad individual (se pueden combinar habitaciones).
SELECT * FROM fn_consultar_disponibilidad('2026-12-02', '2026-12-04', 5);
-- RF-06 error: salida antes de la entrada
SELECT * FROM fn_consultar_disponibilidad('2026-12-04', '2026-12-02', 1);

-- RF-07 exito: dos habitaciones (Doble + Familiar) para 5 personas
CALL pr_crear_reserva(5, '2027-03-01', '2027-03-04', 5, ARRAY[2, 3], NULL);
-- RF-07 error RN-15: cruce de fechas con la reserva anterior
CALL pr_crear_reserva(1, '2027-03-02', '2027-03-05', 1, ARRAY[3], NULL);
-- RF-07 error RN-16: capacidad insuficiente (1 + 2 plazas para 4 personas)
CALL pr_crear_reserva(1, '2027-04-01', '2027-04-03', 4, ARRAY[1, 2], NULL);
-- RF-07 error RN-19: habitacion 303 (id 23) en mantenimiento
CALL pr_crear_reserva(1, '2027-04-01', '2027-04-03', 1, ARRAY[23], NULL);
-- RF-07 error: habitaciones repetidas
CALL pr_crear_reserva(1, '2027-04-01', '2027-04-03', 1, ARRAY[1, 1], NULL);
-- RF-07 error: huesped inexistente
CALL pr_crear_reserva(999, '2027-04-01', '2027-04-03', 1, ARRAY[1], NULL);

-- Confirmacion: la reserva 40 esta pendiente
CALL pr_confirmar_reserva(40);
-- Error: ya no esta pendiente
CALL pr_confirmar_reserva(40);

-- RF-08 exito: cancelar la reserva 41 (pendiente)
CALL pr_cancelar_reserva(41, 'El huésped cambió su itinerario');
SELECT id_reserva, estado, motivo_cancelacion, fecha_cancelacion FROM reservas WHERE id_reserva = 41;
-- RF-08 error: la reserva 1 esta finalizada
CALL pr_cancelar_reserva(1, 'Solicitud tardía');
-- RF-08 error: motivo vacio
CALL pr_cancelar_reserva(39, '   ');

-- RF-10 exito: check-in de la reserva 38 (confirmada). Devuelve p_estadia.
CALL pr_checkin(38, NULL);
-- RF-10 error: la reserva 1 esta finalizada (el check-in exige confirmada)
CALL pr_checkin(1, NULL);

-- RF-12 consumo y RF-09 pago sobre la estadia recien creada; luego RF-13
DO $$
DECLARE
    v_estadia INT;
    v_factura INT;
BEGIN
    SELECT id_estadia INTO v_estadia FROM estadias WHERE id_reserva = 38;
    INSERT INTO consumos (id_estadia, id_servicio, cantidad) VALUES (v_estadia, 4, 1);  -- precio lo pone el trigger
    INSERT INTO pagos (id_reserva, valor, medio, concepto) VALUES (38, 500000, 'tarjeta', 'final');
    CALL pr_realizar_checkout(v_estadia, v_factura);
    RAISE NOTICE 'Estadía % cerrada con la factura %', v_estadia, v_factura;
END $$;
SELECT f.* FROM facturas f JOIN estadias e USING (id_estadia) WHERE e.id_reserva = 38;
-- RF-13 error: la estadia 1 ya tiene check-out
CALL pr_realizar_checkout(1, NULL);

-- RF-15: ocupacion 2026
SELECT * FROM fn_reporte_ocupacion(2026);
