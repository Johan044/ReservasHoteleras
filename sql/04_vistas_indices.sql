-- =====================================================================
-- ReservasHoteleras - 04_vistas_indices.sql
-- Vistas usadas por la API y documentacion de los indices (R6, R7).
-- Se ejecuta despues de 03. Se puede ejecutar varias veces.
-- =====================================================================

-- ---------------------------------------------------------------------
-- VISTA: vw_reservas_detalle  (R6)
-- Una fila por reserva con el huesped, las noches y las habitaciones
-- agrupadas en un texto ("102 Doble, 103 Familiar").
-- JOINs: reservas - huespedes (1:N), reservas - reserva_habitaciones (1:N),
--        reserva_habitaciones - habitaciones (N:1), habitaciones - tipos (N:1).
-- Agrupa por reserva para no repetir la reserva por cada habitacion; el valor
-- del alojamiento es el total_noches guardado en la cabecera (no se suma por
-- habitacion, porque se duplicaria).
-- security_invoker = true: la vista se consulta con los permisos y las
-- politicas de fila de quien la usa, asi el huesped solo ve sus reservas.
-- La usa GET /api/reservas (listado principal del frontend).
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_reservas_detalle WITH (security_invoker = true) AS
SELECT r.id_reserva,
       r.id_huesped,
       h.nombres || ' ' || h.apellidos                       AS huesped,
       r.fecha_entrada,
       r.fecha_salida,
       (r.fecha_salida - r.fecha_entrada)                    AS noches,
       r.cantidad_personas,
       string_agg(hb.numero || ' ' || t.nombre, ', ' ORDER BY hb.numero) AS habitaciones,
       array_agg(hb.id_habitacion ORDER BY hb.numero)        AS ids_habitaciones,
       r.estado,
       r.total_noches                                        AS valor_alojamiento,
       r.fecha_creacion,
       r.motivo_cancelacion
FROM reservas r
JOIN huespedes h              ON h.id_huesped = r.id_huesped
LEFT JOIN reserva_habitaciones rh ON rh.id_reserva = r.id_reserva
LEFT JOIN habitaciones hb     ON hb.id_habitacion = rh.id_habitacion
LEFT JOIN tipos_habitacion t  ON t.id_tipo = hb.id_tipo
GROUP BY r.id_reserva, h.id_huesped;

COMMENT ON VIEW vw_reservas_detalle IS
    'Una fila por reserva con huesped, noches, habitaciones agrupadas, estado y valor. Usada por GET /api/reservas.';

-- ---------------------------------------------------------------------
-- VISTA: vw_estadias_detalle
-- Una fila por estadia con su reserva, huesped, habitaciones, consumos,
-- pagos y factura. Los consumos y los pagos se suman en subconsultas
-- escalares (correlacionadas) para no multiplicar filas: una estadia tiene
-- N consumos y su reserva N pagos; un JOIN directo cruzaria ambos.
-- La usa GET /api/estadias.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_estadias_detalle WITH (security_invoker = true) AS
SELECT e.id_estadia,
       e.id_reserva,
       v.huesped,
       v.habitaciones,
       v.fecha_entrada,
       v.fecha_salida,
       e.fecha_checkin,
       e.fecha_checkout,
       CASE WHEN e.fecha_checkout IS NULL THEN 'activa' ELSE 'finalizada' END AS estado_estadia,
       v.valor_alojamiento,
       (SELECT COALESCE(sum(c.cantidad * c.precio_unitario), 0)
          FROM consumos c WHERE c.id_estadia = e.id_estadia)  AS total_consumos,
       (SELECT COALESCE(sum(p.valor), 0)
          FROM pagos p WHERE p.id_reserva = e.id_reserva)     AS total_pagado,
       f.id_factura,
       f.total AS total_factura,
       f.saldo
FROM estadias e
JOIN vw_reservas_detalle v ON v.id_reserva = e.id_reserva
LEFT JOIN facturas f ON f.id_estadia = e.id_estadia;

COMMENT ON VIEW vw_estadias_detalle IS
    'Una fila por estadia con totales de consumos y pagos calculados sin duplicar filas. Usada por GET /api/estadias.';

-- ---------------------------------------------------------------------
-- Indices (R7). Se crean en 01_create.sql junto a sus tablas; aqui se deja
-- la justificacion dentro del catalogo (\di+ en psql o pgAdmin la muestra).
-- No hay indices redundantes: ninguno repite la columna inicial de una PK o
-- UNIQUE existente (estadias.id_reserva y facturas.id_estadia ya tienen el
-- indice de su UNIQUE).
-- ---------------------------------------------------------------------
COMMENT ON INDEX idx_reserva_habitacion IS
    'Reservas de una habitacion. Lo usan fn_hay_cruce (RN-15), fn_consultar_disponibilidad (RF-06) y P7. La PK (id_reserva, id_habitacion) no sirve para buscar por habitacion.';
COMMENT ON INDEX idx_reserva_fechas IS
    'Indice parcial de reservas no canceladas por fechas. Acelera el cruce fecha_entrada < salida AND fecha_salida > entrada del reporte de ocupacion y de P1/P9.';
COMMENT ON INDEX idx_pago_reserva IS
    'Pagos de una reserva: suma del check-out (RF-13), GET /api/reservas/{id}/pagos, trigger trg_validar_pago y P8.';
COMMENT ON INDEX idx_consumo_estadia IS
    'Consumos de una estadia: suma del check-out (RF-13), GET /api/estadias/{id}/consumos y P10.';
COMMENT ON INDEX idx_reserva_huesped IS
    'Historial de reservas de un huesped (RF-14) y politica de fila del rol huesped (id_huesped = fn_huesped_actual()).';
