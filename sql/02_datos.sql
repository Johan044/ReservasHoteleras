-- =====================================================================
-- ReservasHoteleras - 02_datos.sql
-- Datos de demostracion. Se carga ANTES de crear triggers (03), por eso el
-- historial de estados se inserta aqui con usuario_bd = 'carga_inicial'.
-- Fecha de referencia de los datos: 30 de noviembre de 2026.
-- Cambios frente a la entrega 2: fechas de estadias, consumos, pagos y
-- facturas coherentes con cada reserva; reservas pasadas finalizadas o
-- canceladas; reservas actuales y futuras para la demostracion; 4 habitaciones
-- nuevas (piso 3) y usuarios de la aplicacion.
-- =====================================================================
BEGIN;

-- Huespedes (10)
INSERT INTO huespedes (tipo_documento, numero_documento, nombres, apellidos, telefono, correo, pais_origen) VALUES ('CC', '1001000001', 'Laura', 'Gómez', '3003100001', 'laura.gomez@correo.com', 'México');
INSERT INTO huespedes (tipo_documento, numero_documento, nombres, apellidos, telefono, correo, pais_origen) VALUES ('CC', '1001000002', 'Andrés', 'Rodríguez', '3003100002', 'andres.rodriguez@correo.com', 'Perú');
INSERT INTO huespedes (tipo_documento, numero_documento, nombres, apellidos, telefono, correo, pais_origen) VALUES ('PA', 'PE4410023', 'Camila', 'Torres', '3003100003', 'camila.torres@correo.com', 'Chile');
INSERT INTO huespedes (tipo_documento, numero_documento, nombres, apellidos, telefono, correo, pais_origen) VALUES ('PA', 'AR7781120', 'Santiago', 'Pérez', '3003100004', 'santiago.perez@correo.com', 'Argentina');
INSERT INTO huespedes (tipo_documento, numero_documento, nombres, apellidos, telefono, correo, pais_origen) VALUES ('CC', '1001000005', 'Valentina', 'Rojas', '3003100005', 'valentina.rojas@correo.com', 'Colombia');
INSERT INTO huespedes (tipo_documento, numero_documento, nombres, apellidos, telefono, correo, pais_origen) VALUES ('CE', '6620145', 'Daniel', 'Martínez', '3003100006', 'daniel.martinez@correo.com', 'México');
INSERT INTO huespedes (tipo_documento, numero_documento, nombres, apellidos, telefono, correo, pais_origen) VALUES ('CC', '1001000007', 'Paula', 'Castro', '3003100007', 'paula.castro@correo.com', 'Colombia');
INSERT INTO huespedes (tipo_documento, numero_documento, nombres, apellidos, telefono, correo, pais_origen) VALUES ('PA', 'CL5520981', 'Felipe', 'Moreno', '3003100008', 'felipe.moreno@correo.com', 'Chile');
INSERT INTO huespedes (tipo_documento, numero_documento, nombres, apellidos, telefono, correo, pais_origen) VALUES ('CC', '1001000009', 'Juliana', 'Vargas', '3003100009', 'juliana.vargas@correo.com', 'Colombia');
INSERT INTO huespedes (tipo_documento, numero_documento, nombres, apellidos, telefono, correo, pais_origen) VALUES ('CC', '1001000010', 'Mateo', 'Sánchez', '3003100010', 'mateo.sanchez@correo.com', 'Colombia');

-- Tipos de habitacion (5)
INSERT INTO tipos_habitacion (nombre, capacidad_maxima, tarifa_noche) VALUES ('Sencilla', 1, 160000);
INSERT INTO tipos_habitacion (nombre, capacidad_maxima, tarifa_noche) VALUES ('Doble', 2, 230000);
INSERT INTO tipos_habitacion (nombre, capacidad_maxima, tarifa_noche) VALUES ('Familiar', 4, 350000);
INSERT INTO tipos_habitacion (nombre, capacidad_maxima, tarifa_noche) VALUES ('Suite', 3, 480000);
INSERT INTO tipos_habitacion (nombre, capacidad_maxima, tarifa_noche) VALUES ('Ejecutiva', 2, 290000);

-- Habitaciones (24). La 303 esta en mantenimiento.
INSERT INTO habitaciones (numero, piso, id_tipo, estado) VALUES ('101', 1, 1, 'disponible');
INSERT INTO habitaciones (numero, piso, id_tipo, estado) VALUES ('102', 1, 2, 'disponible');
INSERT INTO habitaciones (numero, piso, id_tipo, estado) VALUES ('103', 1, 3, 'disponible');
INSERT INTO habitaciones (numero, piso, id_tipo, estado) VALUES ('104', 1, 4, 'disponible');
INSERT INTO habitaciones (numero, piso, id_tipo, estado) VALUES ('105', 1, 5, 'disponible');
INSERT INTO habitaciones (numero, piso, id_tipo, estado) VALUES ('106', 1, 1, 'disponible');
INSERT INTO habitaciones (numero, piso, id_tipo, estado) VALUES ('107', 1, 2, 'disponible');
INSERT INTO habitaciones (numero, piso, id_tipo, estado) VALUES ('108', 1, 3, 'disponible');
INSERT INTO habitaciones (numero, piso, id_tipo, estado) VALUES ('109', 1, 4, 'disponible');
INSERT INTO habitaciones (numero, piso, id_tipo, estado) VALUES ('110', 1, 5, 'disponible');
INSERT INTO habitaciones (numero, piso, id_tipo, estado) VALUES ('111', 2, 1, 'disponible');
INSERT INTO habitaciones (numero, piso, id_tipo, estado) VALUES ('112', 2, 2, 'disponible');
INSERT INTO habitaciones (numero, piso, id_tipo, estado) VALUES ('113', 2, 3, 'disponible');
INSERT INTO habitaciones (numero, piso, id_tipo, estado) VALUES ('114', 2, 4, 'disponible');
INSERT INTO habitaciones (numero, piso, id_tipo, estado) VALUES ('115', 2, 5, 'disponible');
INSERT INTO habitaciones (numero, piso, id_tipo, estado) VALUES ('116', 2, 1, 'disponible');
INSERT INTO habitaciones (numero, piso, id_tipo, estado) VALUES ('117', 2, 2, 'disponible');
INSERT INTO habitaciones (numero, piso, id_tipo, estado) VALUES ('118', 2, 3, 'disponible');
INSERT INTO habitaciones (numero, piso, id_tipo, estado) VALUES ('119', 2, 4, 'disponible');
INSERT INTO habitaciones (numero, piso, id_tipo, estado) VALUES ('120', 2, 5, 'disponible');
INSERT INTO habitaciones (numero, piso, id_tipo, estado) VALUES ('301', 3, 2, 'disponible');
INSERT INTO habitaciones (numero, piso, id_tipo, estado) VALUES ('302', 3, 3, 'disponible');
INSERT INTO habitaciones (numero, piso, id_tipo, estado) VALUES ('303', 3, 4, 'mantenimiento');
INSERT INTO habitaciones (numero, piso, id_tipo, estado) VALUES ('304', 3, 1, 'disponible');

-- Servicios adicionales (5)
INSERT INTO servicios_adicionales (nombre, categoria, precio) VALUES ('Desayuno', 'restaurante', 32000);
INSERT INTO servicios_adicionales (nombre, categoria, precio) VALUES ('Cena', 'restaurante', 65000);
INSERT INTO servicios_adicionales (nombre, categoria, precio) VALUES ('Lavado de ropa', 'lavanderia', 28000);
INSERT INTO servicios_adicionales (nombre, categoria, precio) VALUES ('Masaje', 'spa', 125000);
INSERT INTO servicios_adicionales (nombre, categoria, precio) VALUES ('Minibar', 'minibar', 18000);

-- Reserva 1: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (1, '2025-12-12 09:00-05', '2026-01-01', '2026-01-03', 1, 'finalizada', NULL, NULL, 320000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (1, 1, 160000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (1, '2025-12-13 10:00-05', 96000.0, 'tarjeta', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (1, '2026-01-01 15:00-05', '2026-01-03 12:00-05');
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 1), 2, '2026-01-01 20:00-05', 1, 65000);
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 1), 5, '2026-01-02 20:00-05', 2, 18000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (1, '2026-01-03 11:50-05', 325000.0, 'tarjeta', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 1), '2026-01-03 12:00-05', 320000, 101000, 421000, 421000, 0);
-- Reserva 2: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (2, '2025-12-21 09:00-05', '2026-01-10', '2026-01-12', 1, 'finalizada', NULL, NULL, 460000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (2, 2, 230000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (2, '2025-12-22 10:00-05', 138000.0, 'transferencia', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (2, '2026-01-10 15:00-05', '2026-01-12 12:00-05');
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 2), 3, '2026-01-11 20:00-05', 1, 28000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (2, '2026-01-12 11:50-05', 350000.0, 'efectivo', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 2), '2026-01-12 12:00-05', 460000, 28000, 488000, 488000, 0);
-- Reserva 3: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (3, '2025-12-30 09:00-05', '2026-01-19', '2026-01-21', 1, 'finalizada', NULL, NULL, 700000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (3, 3, 350000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (3, '2025-12-31 10:00-05', 210000.0, 'tarjeta', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (3, '2026-01-19 15:00-05', '2026-01-21 12:00-05');
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 3), 4, '2026-01-19 20:00-05', 1, 125000);
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 3), 1, '2026-01-20 20:00-05', 2, 32000);
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 3), '2026-01-21 12:00-05', 700000, 189000, 889000, 210000.0, 679000.0);
-- Reserva 4: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (4, '2026-01-08 09:00-05', '2026-01-28', '2026-01-30', 1, 'finalizada', NULL, NULL, 960000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (4, 4, 480000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (4, '2026-01-09 10:00-05', 288000.0, 'transferencia', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (4, '2026-01-28 15:00-05', '2026-01-30 12:00-05');
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 4), 5, '2026-01-28 20:00-05', 3, 18000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (4, '2026-01-30 11:50-05', 726000.0, 'efectivo', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 4), '2026-01-30 12:00-05', 960000, 54000, 1014000, 1014000, 0);
-- Reserva 5: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (5, '2026-01-17 09:00-05', '2026-02-06', '2026-02-08', 1, 'finalizada', NULL, NULL, 580000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (5, 5, 290000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (5, '2026-01-18 10:00-05', 174000.0, 'tarjeta', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (5, '2026-02-06 15:00-05', '2026-02-08 12:00-05');
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (5, '2026-02-08 11:50-05', 406000.0, 'tarjeta', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 5), '2026-02-08 12:00-05', 580000, 0, 580000, 580000, 0);
-- Reserva 6: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (6, '2026-01-26 09:00-05', '2026-02-15', '2026-02-17', 1, 'finalizada', NULL, NULL, 320000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (6, 6, 160000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (6, '2026-01-27 10:00-05', 96000.0, 'transferencia', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (6, '2026-02-15 15:00-05', '2026-02-17 12:00-05');
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 6), 1, '2026-02-15 20:00-05', 1, 32000);
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 6), 2, '2026-02-16 20:00-05', 2, 65000);
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 6), 4, '2026-02-16 20:00-05', 1, 125000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (6, '2026-02-17 11:50-05', 511000.0, 'efectivo', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 6), '2026-02-17 12:00-05', 320000, 287000, 607000, 607000, 0);
-- Reserva 7: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (7, '2026-02-04 09:00-05', '2026-02-24', '2026-02-26', 1, 'finalizada', NULL, NULL, 460000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (7, 7, 230000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (7, '2026-02-05 10:00-05', 138000.0, 'tarjeta', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (7, '2026-02-24 15:00-05', '2026-02-26 12:00-05');
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 7), 1, '2026-02-24 20:00-05', 2, 32000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (7, '2026-02-26 11:50-05', 386000.0, 'tarjeta', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 7), '2026-02-26 12:00-05', 460000, 64000, 524000, 524000, 0);
-- Reserva 8: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (8, '2026-02-13 09:00-05', '2026-03-05', '2026-03-07', 1, 'finalizada', NULL, NULL, 700000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (8, 8, 350000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (8, '2026-02-14 10:00-05', 210000.0, 'transferencia', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (8, '2026-03-05 15:00-05', '2026-03-07 12:00-05');
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 8), 2, '2026-03-05 20:00-05', 1, 65000);
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 8), 5, '2026-03-06 20:00-05', 2, 18000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (8, '2026-03-07 11:50-05', 591000.0, 'efectivo', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 8), '2026-03-07 12:00-05', 700000, 101000, 801000, 801000, 0);
-- Reserva 9: cancelada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (9, '2026-02-22 09:00-05', '2026-03-14', '2026-03-16', 1, 'cancelada', 'Cambio de itinerario', '2026-03-09 10:00-05', 960000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (9, 9, 480000);
-- Reserva 10: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (10, '2026-03-03 09:00-05', '2026-03-23', '2026-03-25', 1, 'finalizada', NULL, NULL, 580000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (10, 10, 290000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (10, '2026-03-04 10:00-05', 174000.0, 'transferencia', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (10, '2026-03-23 15:00-05', '2026-03-25 12:00-05');
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 10), 4, '2026-03-23 20:00-05', 1, 125000);
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 10), 1, '2026-03-24 20:00-05', 2, 32000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (10, '2026-03-25 11:50-05', 595000.0, 'efectivo', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 10), '2026-03-25 12:00-05', 580000, 189000, 769000, 769000, 0);
-- Reserva 11: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (1, '2026-03-12 09:00-05', '2026-04-01', '2026-04-03', 1, 'finalizada', NULL, NULL, 320000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (11, 11, 160000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (11, '2026-03-13 10:00-05', 96000.0, 'tarjeta', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (11, '2026-04-01 15:00-05', '2026-04-03 12:00-05');
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 11), 5, '2026-04-01 20:00-05', 3, 18000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (11, '2026-04-03 11:50-05', 278000.0, 'tarjeta', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 11), '2026-04-03 12:00-05', 320000, 54000, 374000, 374000, 0);
-- Reserva 12: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (2, '2026-03-21 09:00-05', '2026-04-10', '2026-04-12', 1, 'finalizada', NULL, NULL, 460000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (12, 12, 230000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (12, '2026-03-22 10:00-05', 138000.0, 'transferencia', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (12, '2026-04-10 15:00-05', '2026-04-12 12:00-05');
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (12, '2026-04-12 11:50-05', 322000.0, 'efectivo', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 12), '2026-04-12 12:00-05', 460000, 0, 460000, 460000, 0);
-- Reserva 13: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (3, '2026-03-30 09:00-05', '2026-04-19', '2026-04-21', 1, 'finalizada', NULL, NULL, 700000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (13, 13, 350000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (13, '2026-03-31 10:00-05', 210000.0, 'tarjeta', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (13, '2026-04-19 15:00-05', '2026-04-21 12:00-05');
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 13), 1, '2026-04-19 20:00-05', 1, 32000);
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 13), 2, '2026-04-20 20:00-05', 2, 65000);
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 13), 4, '2026-04-20 20:00-05', 1, 125000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (13, '2026-04-21 11:50-05', 777000.0, 'tarjeta', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 13), '2026-04-21 12:00-05', 700000, 287000, 987000, 987000, 0);
-- Reserva 14: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (4, '2026-04-08 09:00-05', '2026-04-28', '2026-04-30', 1, 'finalizada', NULL, NULL, 960000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (14, 14, 480000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (14, '2026-04-09 10:00-05', 288000.0, 'transferencia', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (14, '2026-04-28 15:00-05', '2026-04-30 12:00-05');
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 14), 1, '2026-04-28 20:00-05', 2, 32000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (14, '2026-04-30 11:50-05', 736000.0, 'efectivo', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 14), '2026-04-30 12:00-05', 960000, 64000, 1024000, 1024000, 0);
-- Reserva 15: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (5, '2026-04-17 09:00-05', '2026-05-07', '2026-05-09', 1, 'finalizada', NULL, NULL, 580000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (15, 15, 290000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (15, '2026-04-18 10:00-05', 174000.0, 'tarjeta', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (15, '2026-05-07 15:00-05', '2026-05-09 12:00-05');
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 15), 2, '2026-05-07 20:00-05', 1, 65000);
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 15), 5, '2026-05-08 20:00-05', 2, 18000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (15, '2026-05-09 11:50-05', 507000.0, 'tarjeta', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 15), '2026-05-09 12:00-05', 580000, 101000, 681000, 681000, 0);
-- Reserva 16: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (6, '2026-04-26 09:00-05', '2026-05-16', '2026-05-18', 1, 'finalizada', NULL, NULL, 320000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (16, 16, 160000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (16, '2026-04-27 10:00-05', 96000.0, 'transferencia', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (16, '2026-05-16 15:00-05', '2026-05-18 12:00-05');
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 16), 3, '2026-05-17 20:00-05', 1, 28000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (16, '2026-05-18 11:50-05', 252000.0, 'efectivo', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 16), '2026-05-18 12:00-05', 320000, 28000, 348000, 348000, 0);
-- Reserva 17: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (7, '2026-05-05 09:00-05', '2026-05-25', '2026-05-27', 1, 'finalizada', NULL, NULL, 460000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (17, 17, 230000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (17, '2026-05-06 10:00-05', 138000.0, 'tarjeta', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (17, '2026-05-25 15:00-05', '2026-05-27 12:00-05');
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 17), 4, '2026-05-25 20:00-05', 1, 125000);
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 17), 1, '2026-05-26 20:00-05', 2, 32000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (17, '2026-05-27 11:50-05', 511000.0, 'tarjeta', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 17), '2026-05-27 12:00-05', 460000, 189000, 649000, 649000, 0);
-- Reserva 18: cancelada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (8, '2026-05-14 09:00-05', '2026-06-03', '2026-06-05', 1, 'cancelada', 'Cambio de itinerario', '2026-05-29 10:00-05', 700000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (18, 18, 350000);
-- Reserva 19: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (9, '2026-05-23 09:00-05', '2026-06-12', '2026-06-14', 1, 'finalizada', NULL, NULL, 960000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (19, 19, 480000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (19, '2026-05-24 10:00-05', 288000.0, 'tarjeta', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (19, '2026-06-12 15:00-05', '2026-06-14 12:00-05');
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (19, '2026-06-14 11:50-05', 672000.0, 'tarjeta', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 19), '2026-06-14 12:00-05', 960000, 0, 960000, 960000, 0);
-- Reserva 20: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (10, '2026-06-01 09:00-05', '2026-06-21', '2026-06-23', 1, 'finalizada', NULL, NULL, 580000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (20, 20, 290000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (20, '2026-06-02 10:00-05', 174000.0, 'transferencia', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (20, '2026-06-21 15:00-05', '2026-06-23 12:00-05');
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 20), 1, '2026-06-21 20:00-05', 1, 32000);
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 20), 2, '2026-06-22 20:00-05', 2, 65000);
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 20), 4, '2026-06-22 20:00-05', 1, 125000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (20, '2026-06-23 11:50-05', 693000.0, 'efectivo', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 20), '2026-06-23 12:00-05', 580000, 287000, 867000, 867000, 0);
-- Reserva 21: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (1, '2026-06-10 09:00-05', '2026-06-30', '2026-07-02', 1, 'finalizada', NULL, NULL, 320000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (21, 1, 160000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (21, '2026-06-11 10:00-05', 96000.0, 'tarjeta', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (21, '2026-06-30 15:00-05', '2026-07-02 12:00-05');
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 21), 1, '2026-06-30 20:00-05', 2, 32000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (21, '2026-07-02 11:50-05', 288000.0, 'tarjeta', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 21), '2026-07-02 12:00-05', 320000, 64000, 384000, 384000, 0);
-- Reserva 22: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (2, '2026-06-19 09:00-05', '2026-07-09', '2026-07-11', 1, 'finalizada', NULL, NULL, 460000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (22, 2, 230000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (22, '2026-06-20 10:00-05', 138000.0, 'transferencia', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (22, '2026-07-09 15:00-05', '2026-07-11 12:00-05');
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 22), 2, '2026-07-09 20:00-05', 1, 65000);
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 22), 5, '2026-07-10 20:00-05', 2, 18000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (22, '2026-07-11 11:50-05', 423000.0, 'efectivo', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 22), '2026-07-11 12:00-05', 460000, 101000, 561000, 561000, 0);
-- Reserva 23: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (3, '2026-06-28 09:00-05', '2026-07-18', '2026-07-20', 1, 'finalizada', NULL, NULL, 700000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (23, 3, 350000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (23, '2026-06-29 10:00-05', 210000.0, 'tarjeta', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (23, '2026-07-18 15:00-05', '2026-07-20 12:00-05');
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 23), 3, '2026-07-19 20:00-05', 1, 28000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (23, '2026-07-20 11:50-05', 518000.0, 'tarjeta', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 23), '2026-07-20 12:00-05', 700000, 28000, 728000, 728000, 0);
-- Reserva 24: cancelada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (4, '2026-07-07 09:00-05', '2026-07-27', '2026-07-29', 1, 'cancelada', 'Cambio de itinerario', '2026-07-22 10:00-05', 960000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (24, 4, 480000);
-- Reserva 25: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (5, '2026-07-16 09:00-05', '2026-08-05', '2026-08-07', 1, 'finalizada', NULL, NULL, 580000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (25, 5, 290000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (25, '2026-07-17 10:00-05', 174000.0, 'tarjeta', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (25, '2026-08-05 15:00-05', '2026-08-07 12:00-05');
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 25), 5, '2026-08-05 20:00-05', 3, 18000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (25, '2026-08-07 11:50-05', 460000.0, 'tarjeta', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 25), '2026-08-07 12:00-05', 580000, 54000, 634000, 634000, 0);
-- Reserva 26: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (4, '2026-08-15 09:00-05', '2026-09-04', '2026-09-08', 4, 'finalizada', NULL, NULL, 1400000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (26, 3, 350000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (26, '2026-08-16 10:00-05', 420000.0, 'transferencia', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (26, '2026-09-04 15:00-05', '2026-09-08 12:00-05');
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (26, '2026-09-08 11:50-05', 980000.0, 'efectivo', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 26), '2026-09-08 12:00-05', 1400000, 0, 1400000, 1400000, 0);
-- Reserva 27: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (5, '2026-08-23 09:00-05', '2026-09-12', '2026-09-15', 4, 'finalizada', NULL, NULL, 1380000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (27, 2, 230000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (27, 7, 230000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (27, '2026-08-24 10:00-05', 414000.0, 'tarjeta', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (27, '2026-09-12 15:00-05', '2026-09-15 12:00-05');
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 27), 1, '2026-09-12 20:00-05', 1, 32000);
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 27), 2, '2026-09-13 20:00-05', 2, 65000);
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 27), 4, '2026-09-13 20:00-05', 1, 125000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (27, '2026-09-15 11:50-05', 1253000.0, 'tarjeta', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 27), '2026-09-15 12:00-05', 1380000, 287000, 1667000, 1667000, 0);
-- Reserva 28: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (1, '2026-08-31 09:00-05', '2026-09-20', '2026-09-23', 3, 'finalizada', NULL, NULL, 1440000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (28, 4, 480000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (28, '2026-09-01 10:00-05', 432000.0, 'transferencia', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (28, '2026-09-20 15:00-05', '2026-09-23 12:00-05');
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 28), 1, '2026-09-20 20:00-05', 2, 32000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (28, '2026-09-23 11:50-05', 1072000.0, 'efectivo', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 28), '2026-09-23 12:00-05', 1440000, 64000, 1504000, 1504000, 0);
-- Reserva 29: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (2, '2026-09-11 09:00-05', '2026-10-01', '2026-10-03', 2, 'finalizada', NULL, NULL, 580000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (29, 5, 290000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (29, '2026-09-12 10:00-05', 174000.0, 'tarjeta', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (29, '2026-10-01 15:00-05', '2026-10-03 12:00-05');
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 29), 2, '2026-10-01 20:00-05', 1, 65000);
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 29), 5, '2026-10-02 20:00-05', 2, 18000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (29, '2026-10-03 11:50-05', 507000.0, 'tarjeta', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 29), '2026-10-03 12:00-05', 580000, 101000, 681000, 681000, 0);
-- Reserva 30: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (3, '2026-09-20 09:00-05', '2026-10-10', '2026-10-15', 4, 'finalizada', NULL, NULL, 1750000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (30, 13, 350000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (30, '2026-09-21 10:00-05', 525000.0, 'transferencia', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (30, '2026-10-10 15:00-05', '2026-10-15 12:00-05');
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 30), 3, '2026-10-11 20:00-05', 1, 28000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (30, '2026-10-15 11:50-05', 1253000.0, 'efectivo', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 30), '2026-10-15 12:00-05', 1750000, 28000, 1778000, 1778000, 0);
-- Reserva 31: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (6, '2026-09-28 09:00-05', '2026-10-18', '2026-10-20', 2, 'finalizada', NULL, NULL, 640000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (31, 1, 160000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (31, 6, 160000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (31, '2026-09-29 10:00-05', 192000.0, 'tarjeta', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (31, '2026-10-18 15:00-05', '2026-10-20 12:00-05');
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 31), 4, '2026-10-18 20:00-05', 1, 125000);
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 31), 1, '2026-10-19 20:00-05', 2, 32000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (31, '2026-10-20 11:50-05', 637000.0, 'tarjeta', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 31), '2026-10-20 12:00-05', 640000, 189000, 829000, 829000, 0);
-- Reserva 32: cancelada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (7, '2026-10-05 09:00-05', '2026-10-25', '2026-10-29', 2, 'cancelada', 'El huésped no consiguió vuelo', '2026-10-20 10:00-05', 1920000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (32, 14, 480000);
-- Reserva 33: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (8, '2026-10-13 09:00-05', '2026-11-02', '2026-11-05', 2, 'finalizada', NULL, NULL, 870000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (33, 15, 290000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (33, '2026-10-14 10:00-05', 261000.0, 'tarjeta', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (33, '2026-11-02 15:00-05', '2026-11-05 12:00-05');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 33), '2026-11-05 12:00-05', 870000, 0, 870000, 261000.0, 609000.0);
-- Reserva 34: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (9, '2026-10-21 09:00-05', '2026-11-10', '2026-11-14', 5, 'finalizada', NULL, NULL, 2320000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (34, 8, 350000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (34, 12, 230000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (34, '2026-10-22 10:00-05', 696000.0, 'transferencia', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (34, '2026-11-10 15:00-05', '2026-11-14 12:00-05');
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 34), 1, '2026-11-10 20:00-05', 1, 32000);
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 34), 2, '2026-11-11 20:00-05', 2, 65000);
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 34), 4, '2026-11-11 20:00-05', 1, 125000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (34, '2026-11-14 11:50-05', 1911000.0, 'efectivo', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 34), '2026-11-14 12:00-05', 2320000, 287000, 2607000, 2607000, 0);
-- Reserva 35: finalizada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (10, '2026-10-29 09:00-05', '2026-11-18', '2026-11-21', 2, 'finalizada', NULL, NULL, 870000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (35, 10, 290000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (35, '2026-10-30 10:00-05', 261000.0, 'tarjeta', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (35, '2026-11-18 15:00-05', '2026-11-21 12:00-05');
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 35), 1, '2026-11-18 20:00-05', 2, 32000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (35, '2026-11-21 11:50-05', 673000.0, 'tarjeta', 'final');
INSERT INTO facturas (id_estadia, fecha_emision, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 35), '2026-11-21 12:00-05', 870000, 64000, 934000, 934000, 0);
-- Reserva 36: en curso
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (3, '2026-11-08 09:00-05', '2026-11-28', '2026-12-03', 5, 'en curso', NULL, NULL, 2900000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (36, 2, 230000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (36, 3, 350000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (36, '2026-11-09 10:00-05', 870000.0, 'transferencia', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (36, '2026-11-28 15:00-05', NULL);
INSERT INTO consumos (id_estadia, id_servicio, fecha, cantidad, precio_unitario) VALUES ((SELECT id_estadia FROM estadias WHERE id_reserva = 36), 2, '2026-11-28 20:00-05', 1, 65000);
-- Reserva 37: en curso
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (6, '2026-11-09 09:00-05', '2026-11-29', '2026-12-01', 1, 'en curso', NULL, NULL, 320000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (37, 6, 160000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (37, '2026-11-10 10:00-05', 96000.0, 'tarjeta', 'anticipo');
INSERT INTO estadias (id_reserva, fecha_checkin, fecha_checkout) VALUES (37, '2026-11-29 15:00-05', NULL);
-- Reserva 38: confirmada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (7, '2026-11-12 09:00-05', '2026-12-02', '2026-12-05', 2, 'confirmada', NULL, NULL, 690000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (38, 7, 230000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (38, '2026-11-13 10:00-05', 207000.0, 'transferencia', 'anticipo');
-- Reserva 39: confirmada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (8, '2026-11-20 09:00-05', '2026-12-10', '2026-12-14', 3, 'confirmada', NULL, NULL, 1920000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (39, 4, 480000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (39, '2026-11-21 10:00-05', 576000.0, 'transferencia', 'anticipo');
-- Reserva 40: pendiente
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (9, '2026-11-25 09:00-05', '2026-12-15', '2026-12-18', 2, 'pendiente', NULL, NULL, 870000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (40, 5, 290000);
-- Reserva 41: pendiente
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (10, '2026-11-30 09:00-05', '2026-12-20', '2026-12-27', 3, 'pendiente', NULL, NULL, 3360000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (41, 9, 480000);
-- Reserva 42: pendiente
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (1, '2026-11-15 09:00-05', '2026-12-05', '2026-12-07', 1, 'pendiente', NULL, NULL, 320000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (42, 11, 160000);
-- Reserva 43: confirmada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (2, '2026-11-25 09:00-05', '2027-01-08', '2027-01-11', 2, 'confirmada', NULL, NULL, 690000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (43, 12, 230000);
INSERT INTO pagos (id_reserva, fecha, valor, medio, concepto) VALUES (43, '2026-11-26 10:00-05', 207000.0, 'transferencia', 'anticipo');
-- Reserva 44: cancelada
INSERT INTO reservas (id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado, motivo_cancelacion, fecha_cancelacion, total_noches) VALUES (4, '2026-11-22 09:00-05', '2026-12-12', '2026-12-14', 3, 'cancelada', 'Cambio de fechas del viaje', '2026-11-26 10:00-05', 700000);
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada) VALUES (44, 13, 350000);

-- Las habitaciones de las estadias en curso quedan ocupadas
UPDATE habitaciones SET estado = 'ocupada' WHERE id_habitacion IN (
    SELECT rh.id_habitacion FROM reserva_habitaciones rh JOIN reservas r USING (id_reserva) WHERE r.estado = 'en curso');

-- Historial reconstruido de los cambios de estado (RN-18) de la carga inicial
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (1, 'pendiente', 'confirmada', '2025-12-13 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (1, 'confirmada', 'en curso', '2026-01-01 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (1, 'en curso', 'finalizada', '2026-01-03 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (2, 'pendiente', 'confirmada', '2025-12-22 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (2, 'confirmada', 'en curso', '2026-01-10 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (2, 'en curso', 'finalizada', '2026-01-12 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (3, 'pendiente', 'confirmada', '2025-12-31 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (3, 'confirmada', 'en curso', '2026-01-19 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (3, 'en curso', 'finalizada', '2026-01-21 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (4, 'pendiente', 'confirmada', '2026-01-09 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (4, 'confirmada', 'en curso', '2026-01-28 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (4, 'en curso', 'finalizada', '2026-01-30 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (5, 'pendiente', 'confirmada', '2026-01-18 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (5, 'confirmada', 'en curso', '2026-02-06 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (5, 'en curso', 'finalizada', '2026-02-08 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (6, 'pendiente', 'confirmada', '2026-01-27 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (6, 'confirmada', 'en curso', '2026-02-15 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (6, 'en curso', 'finalizada', '2026-02-17 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (7, 'pendiente', 'confirmada', '2026-02-05 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (7, 'confirmada', 'en curso', '2026-02-24 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (7, 'en curso', 'finalizada', '2026-02-26 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (8, 'pendiente', 'confirmada', '2026-02-14 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (8, 'confirmada', 'en curso', '2026-03-05 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (8, 'en curso', 'finalizada', '2026-03-07 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (9, 'pendiente', 'confirmada', '2026-02-23 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (9, 'confirmada', 'cancelada', '2026-03-09 10:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (10, 'pendiente', 'confirmada', '2026-03-04 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (10, 'confirmada', 'en curso', '2026-03-23 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (10, 'en curso', 'finalizada', '2026-03-25 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (11, 'pendiente', 'confirmada', '2026-03-13 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (11, 'confirmada', 'en curso', '2026-04-01 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (11, 'en curso', 'finalizada', '2026-04-03 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (12, 'pendiente', 'confirmada', '2026-03-22 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (12, 'confirmada', 'en curso', '2026-04-10 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (12, 'en curso', 'finalizada', '2026-04-12 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (13, 'pendiente', 'confirmada', '2026-03-31 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (13, 'confirmada', 'en curso', '2026-04-19 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (13, 'en curso', 'finalizada', '2026-04-21 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (14, 'pendiente', 'confirmada', '2026-04-09 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (14, 'confirmada', 'en curso', '2026-04-28 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (14, 'en curso', 'finalizada', '2026-04-30 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (15, 'pendiente', 'confirmada', '2026-04-18 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (15, 'confirmada', 'en curso', '2026-05-07 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (15, 'en curso', 'finalizada', '2026-05-09 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (16, 'pendiente', 'confirmada', '2026-04-27 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (16, 'confirmada', 'en curso', '2026-05-16 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (16, 'en curso', 'finalizada', '2026-05-18 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (17, 'pendiente', 'confirmada', '2026-05-06 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (17, 'confirmada', 'en curso', '2026-05-25 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (17, 'en curso', 'finalizada', '2026-05-27 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (18, 'pendiente', 'cancelada', '2026-05-29 10:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (19, 'pendiente', 'confirmada', '2026-05-24 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (19, 'confirmada', 'en curso', '2026-06-12 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (19, 'en curso', 'finalizada', '2026-06-14 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (20, 'pendiente', 'confirmada', '2026-06-02 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (20, 'confirmada', 'en curso', '2026-06-21 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (20, 'en curso', 'finalizada', '2026-06-23 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (21, 'pendiente', 'confirmada', '2026-06-11 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (21, 'confirmada', 'en curso', '2026-06-30 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (21, 'en curso', 'finalizada', '2026-07-02 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (22, 'pendiente', 'confirmada', '2026-06-20 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (22, 'confirmada', 'en curso', '2026-07-09 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (22, 'en curso', 'finalizada', '2026-07-11 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (23, 'pendiente', 'confirmada', '2026-06-29 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (23, 'confirmada', 'en curso', '2026-07-18 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (23, 'en curso', 'finalizada', '2026-07-20 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (24, 'pendiente', 'cancelada', '2026-07-22 10:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (25, 'pendiente', 'confirmada', '2026-07-17 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (25, 'confirmada', 'en curso', '2026-08-05 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (25, 'en curso', 'finalizada', '2026-08-07 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (26, 'pendiente', 'confirmada', '2026-08-16 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (26, 'confirmada', 'en curso', '2026-09-04 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (26, 'en curso', 'finalizada', '2026-09-08 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (27, 'pendiente', 'confirmada', '2026-08-24 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (27, 'confirmada', 'en curso', '2026-09-12 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (27, 'en curso', 'finalizada', '2026-09-15 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (28, 'pendiente', 'confirmada', '2026-09-01 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (28, 'confirmada', 'en curso', '2026-09-20 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (28, 'en curso', 'finalizada', '2026-09-23 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (29, 'pendiente', 'confirmada', '2026-09-12 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (29, 'confirmada', 'en curso', '2026-10-01 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (29, 'en curso', 'finalizada', '2026-10-03 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (30, 'pendiente', 'confirmada', '2026-09-21 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (30, 'confirmada', 'en curso', '2026-10-10 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (30, 'en curso', 'finalizada', '2026-10-15 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (31, 'pendiente', 'confirmada', '2026-09-29 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (31, 'confirmada', 'en curso', '2026-10-18 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (31, 'en curso', 'finalizada', '2026-10-20 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (32, 'pendiente', 'cancelada', '2026-10-20 10:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (33, 'pendiente', 'confirmada', '2026-10-14 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (33, 'confirmada', 'en curso', '2026-11-02 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (33, 'en curso', 'finalizada', '2026-11-05 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (34, 'pendiente', 'confirmada', '2026-10-22 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (34, 'confirmada', 'en curso', '2026-11-10 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (34, 'en curso', 'finalizada', '2026-11-14 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (35, 'pendiente', 'confirmada', '2026-10-30 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (35, 'confirmada', 'en curso', '2026-11-18 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (35, 'en curso', 'finalizada', '2026-11-21 12:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (36, 'pendiente', 'confirmada', '2026-11-09 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (36, 'confirmada', 'en curso', '2026-11-28 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (37, 'pendiente', 'confirmada', '2026-11-10 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (37, 'confirmada', 'en curso', '2026-11-29 15:00-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (38, 'pendiente', 'confirmada', '2026-11-13 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (39, 'pendiente', 'confirmada', '2026-11-21 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (43, 'pendiente', 'confirmada', '2026-11-26 09:30-05', 'carga_inicial');
INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, fecha, usuario_bd) VALUES (44, 'pendiente', 'cancelada', '2026-11-26 10:00-05', 'carga_inicial');

-- Usuarios de demostracion de la aplicacion web (hash Argon2 generado con pwdlib).
-- Contrasenas: admin/Admin123*  recepcion/Recepcion123*  gerente/Gerente123*
--              laura/Huesped123* (huesped 1)  andres/Huesped123* (huesped 2)
INSERT INTO usuarios_app (usuario, hash_contrasena, rol, id_huesped) VALUES ('admin', '$argon2id$v=19$m=65536,t=3,p=4$7LNPeSmTvgtEjartZNxCcg$FUk2Dbk8qZWmI8F1T7uMJCs9XcG5zzLDBK6LK7QeqXI', 'administrador', NULL);
INSERT INTO usuarios_app (usuario, hash_contrasena, rol, id_huesped) VALUES ('recepcion', '$argon2id$v=19$m=65536,t=3,p=4$aFTeTW9ZLiRnH1Lw3n3Zsg$BKEbvoILRCKBkOkjVww0qP+AyOiYKLjnnjtprFnUcpo', 'recepcionista', NULL);
INSERT INTO usuarios_app (usuario, hash_contrasena, rol, id_huesped) VALUES ('gerente', '$argon2id$v=19$m=65536,t=3,p=4$j6E/HIU4SuXA7fo6Yw+Jhg$6HQbcJ3q9iXg/nJ2t5iEzV/yDMR2EQEtX9t2gSHLQDs', 'gerente', NULL);
INSERT INTO usuarios_app (usuario, hash_contrasena, rol, id_huesped) VALUES ('laura', '$argon2id$v=19$m=65536,t=3,p=4$vorWQzqAxe/oTJ6Z5oKxLg$JYhdLr8lQv8rf40K8klvmJItAGgnZY0ftr3mF5x5FlA', 'huesped', 1);
INSERT INTO usuarios_app (usuario, hash_contrasena, rol, id_huesped) VALUES ('andres', '$argon2id$v=19$m=65536,t=3,p=4$RvOn+9PV8qQZEu13TmuaUg$0qvTn38VRm257VihO0pPP9je5IV5Uk5YW5Y5DplAZvQ', 'huesped', 2);

COMMIT;
