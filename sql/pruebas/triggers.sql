-- =====================================================================
-- Pruebas de triggers (R4). Base de PRUEBAS. Las marcadas "falla" deben fallar.
-- =====================================================================

-- BEFORE trg_validar_asignacion, RN-15 (falla): la habitacion 7 ya esta en la
-- reserva 38 (2 al 5 de diciembre de 2026)
BEGIN;
INSERT INTO reservas (id_huesped, fecha_entrada, fecha_salida, cantidad_personas) VALUES (2, '2026-12-03', '2026-12-04', 1);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada)
VALUES (currval(pg_get_serial_sequence('reservas', 'id_reserva')), 7, 230000);
ROLLBACK;

-- BEFORE trg_validar_asignacion, RN-19 (falla): 303 (id 23) en mantenimiento
BEGIN;
INSERT INTO reservas (id_huesped, fecha_entrada, fecha_salida, cantidad_personas) VALUES (2, '2027-05-03', '2027-05-04', 1);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada)
VALUES (currval(pg_get_serial_sequence('reservas', 'id_reserva')), 23, 480000);
ROLLBACK;

-- CONSTRAINT TRIGGER diferido trg_capacidad_cabecera, RN-16 (falla en el COMMIT):
-- la reserva 43 tiene una Doble (2 plazas); se intenta pasar a 5 personas.
BEGIN;
UPDATE reservas SET cantidad_personas = 5 WHERE id_reserva = 43;   -- se acepta...
COMMIT;                                                             -- ...y falla aqui

-- CONSTRAINT TRIGGER diferido (falla en el COMMIT): reserva sin habitaciones
BEGIN;
INSERT INTO reservas (id_huesped, fecha_entrada, fecha_salida, cantidad_personas) VALUES (2, '2027-05-03', '2027-05-04', 1);
COMMIT;

-- BEFORE trg_validar_consumo, RN-17 (falla): estadia 1 ya tiene check-out
INSERT INTO consumos (id_estadia, id_servicio, cantidad) VALUES (1, 1, 1);
-- RN-17 exito: estadia en curso de la reserva 37; el precio lo copia el trigger
INSERT INTO consumos (id_estadia, id_servicio, cantidad)
SELECT id_estadia, 1, 2 FROM estadias WHERE id_reserva = 37 RETURNING *;

-- BEFORE trg_validar_cambio_reserva (falla): transicion no permitida
UPDATE reservas SET estado = 'pendiente' WHERE id_reserva = 1;
-- BEFORE trg_validar_cambio_reserva, RN-15 (falla): mover fechas encima de otra reserva
-- (la reserva 43 usa la 112, que estuvo en la reserva 34 del 10 al 14 de noviembre)
UPDATE reservas SET fecha_entrada = '2026-11-11', fecha_salida = '2026-11-13' WHERE id_reserva = 43;

-- BEFORE trg_validar_pago (falla): la reserva 1 ya tiene factura
DELETE FROM pagos WHERE id_reserva = 1;

-- BEFORE trg_validar_estado_habitacion (falla): habitacion ocupada a mantenimiento
UPDATE habitaciones SET estado = 'mantenimiento' WHERE numero = '106';

-- AFTER trg_historial_reserva, RN-18 (exito): confirmar la reserva 42 y ver su historial
UPDATE reservas SET estado = 'confirmada' WHERE id_reserva = 42;
SELECT * FROM historial_estado_reserva WHERE id_reserva = 42 ORDER BY fecha;
