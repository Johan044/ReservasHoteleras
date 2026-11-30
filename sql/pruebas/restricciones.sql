-- =====================================================================
-- Pruebas de restricciones (R1). Cada sentencia DEBE FALLAR.
-- Ejecutar una por una en pgAdmin (o completo en psql) sobre una base de
-- pruebas instalada con los scripts 01 a 06. No modifican datos.
-- =====================================================================

-- CHECK RN-05: tarifa en cero o negativa
INSERT INTO tipos_habitacion (nombre, capacidad_maxima, tarifa_noche) VALUES ('Tarifa inválida', 2, -100);

-- CHECK RN-06: capacidad fuera de 1 a 6
INSERT INTO tipos_habitacion (nombre, capacidad_maxima, tarifa_noche) VALUES ('Dormitorio', 8, 100000);

-- CHECK RN-10: salida antes de la entrada
INSERT INTO reservas (id_huesped, fecha_entrada, fecha_salida, cantidad_personas)
VALUES (1, '2027-05-10', '2027-05-08', 1);

-- CHECK RN-07: estado de habitacion no permitido
UPDATE habitaciones SET estado = 'limpieza' WHERE numero = '101';

-- FOREIGN KEY RN-04: habitacion de un tipo que no existe
INSERT INTO habitaciones (numero, piso, id_tipo) VALUES ('999', 9, 99999);

-- FOREIGN KEY RN-11: reserva para un huesped que no existe
INSERT INTO reservas (id_huesped, fecha_entrada, fecha_salida, cantidad_personas)
VALUES (99999, '2027-05-01', '2027-05-03', 1);

-- UNIQUE RN-03: numero de habitacion repetido
INSERT INTO habitaciones (numero, piso, id_tipo) VALUES ('101', 1, 1);

-- UNIQUE RN-01: documento repetido
INSERT INTO huespedes (tipo_documento, numero_documento, nombres, apellidos, correo)
VALUES ('CC', '1001000001', 'Laura', 'Duplicada', 'otra@correo.com');

-- NOT NULL RN-02: huesped sin correo
INSERT INTO huespedes (tipo_documento, numero_documento, nombres, apellidos)
VALUES ('CC', '55555555', 'Sin', 'Correo');

-- ON DELETE RESTRICT RN-12: borrar un huesped con reservas
DELETE FROM huespedes WHERE id_huesped = 1;

-- CHECK RN-13: pago en cero
INSERT INTO pagos (id_reserva, valor, medio) VALUES (40, 0, 'efectivo');

-- RNF-01: consumo para una estadia que no existe. Lo rechaza el trigger
-- trg_validar_consumo (y, si no existiera, la FK de consumos.id_estadia).
INSERT INTO consumos (id_estadia, id_servicio, cantidad) VALUES (9999, 1, 1);

-- Prueba de DEFAULT RN-09 (esta SI funciona): se hace en una transaccion con
-- ROLLBACK para no dejar la fila. La reserva nace pendiente.
BEGIN;
INSERT INTO reservas (id_huesped, fecha_entrada, fecha_salida, cantidad_personas)
VALUES (1, '2027-06-01', '2027-06-03', 1) RETURNING id_reserva, estado;
ROLLBACK;   -- sin habitaciones el trigger diferido la rechazaria en el COMMIT
