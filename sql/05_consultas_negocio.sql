-- =====================================================================
-- ReservasHoteleras - 05_consultas_negocio.sql
-- Las 10 preguntas de negocio de la entrega 1 (P1 a P10) y los reportes de
-- gerencia (RF-16), como vistas. La API las expone en
-- GET /api/reportes/preguntas/{numero}, /api/reportes/ingresos y
-- /api/reportes/cancelaciones. Se puede ejecutar varias veces.
--
-- Regla general para no duplicar valores: una reserva tiene N habitaciones,
-- N pagos y (por su estadia) N consumos. Nunca se suman en el mismo JOIN dos
-- relaciones 1:N; cada total se calcula en su propia subconsulta o se cuenta
-- con COUNT(DISTINCT ...).
-- "Hoy" es CURRENT_DATE: los periodos se recalculan solos.
-- =====================================================================

-- ---------------------------------------------------------------------
-- P1. Reservas hechas en cada mes del ultimo año, sin contar canceladas.
-- Indicador: reservas por mes de fecha_creacion, en los 12 meses que
-- terminan en el mes actual. Agrupa una sola tabla.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_p01_reservas_por_mes AS
SELECT to_char(date_trunc('month', r.fecha_creacion), 'YYYY-MM') AS mes,
       count(*)                                                 AS reservas
FROM reservas r
WHERE r.estado <> 'cancelada'
  AND r.fecha_creacion >= date_trunc('month', CURRENT_DATE) - interval '11 months'
GROUP BY date_trunc('month', r.fecha_creacion)
ORDER BY 1;

-- ---------------------------------------------------------------------
-- P2. Facturado por noches en cada tipo de habitacion y mes del ultimo semestre.
-- Indicador: tarifa_aplicada x noches de cada habitacion de reservas con
-- factura, en el mes de emision de la factura (6 meses incluido el actual).
-- Se suma por fila de reserva_habitaciones, que es la que separa el valor por
-- tipo; facturas, estadias y reservas son 1:1 entre si y no duplican.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_p02_facturado_tipo_mes AS
SELECT to_char(date_trunc('month', f.fecha_emision), 'YYYY-MM') AS mes,
       t.nombre                                                 AS tipo,
       sum(rh.tarifa_aplicada * (r.fecha_salida - r.fecha_entrada)) AS facturado_noches
FROM facturas f
JOIN estadias e              ON e.id_estadia = f.id_estadia
JOIN reservas r              ON r.id_reserva = e.id_reserva
JOIN reserva_habitaciones rh ON rh.id_reserva = r.id_reserva
JOIN habitaciones h          ON h.id_habitacion = rh.id_habitacion
JOIN tipos_habitacion t      ON t.id_tipo = h.id_tipo
WHERE f.fecha_emision >= date_trunc('month', CURRENT_DATE) - interval '5 months'
GROUP BY date_trunc('month', f.fecha_emision), t.id_tipo, t.nombre
ORDER BY 1, t.nombre;

-- ---------------------------------------------------------------------
-- P3. Huespedes registrados por pais de origen.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_p03_huespedes_por_pais AS
SELECT pais_origen, count(*) AS huespedes
FROM huespedes
GROUP BY pais_origen
ORDER BY huespedes DESC, pais_origen;

-- ---------------------------------------------------------------------
-- P4. Servicios adicionales que generaron mas ingresos, de mayor a menor.
-- Indicador: sum(cantidad x precio_unitario historico). LEFT JOIN para que
-- aparezcan tambien los servicios sin consumos (ingreso 0).
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_p04_ingresos_servicios AS
SELECT s.nombre AS servicio, s.categoria,
       COALESCE(sum(c.cantidad), 0)                     AS unidades,
       COALESCE(sum(c.cantidad * c.precio_unitario), 0) AS ingresos
FROM servicios_adicionales s
LEFT JOIN consumos c ON c.id_servicio = s.id_servicio
GROUP BY s.id_servicio, s.nombre, s.categoria
ORDER BY ingresos DESC, s.nombre;

-- ---------------------------------------------------------------------
-- P5. Porcentaje de reservas de cada tipo de habitacion que termino cancelado.
-- Indicador: reservas distintas canceladas / reservas distintas que incluyen
-- al menos una habitacion del tipo. COUNT(DISTINCT) evita contar dos veces
-- una reserva con dos habitaciones del mismo tipo.
-- Tambien es el reporte de cancelaciones de RF-16.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_p05_cancelacion_por_tipo AS
SELECT t.nombre AS tipo,
       count(DISTINCT r.id_reserva)                                          AS reservas,
       count(DISTINCT r.id_reserva) FILTER (WHERE r.estado = 'cancelada')     AS canceladas,
       round(100.0 * count(DISTINCT r.id_reserva) FILTER (WHERE r.estado = 'cancelada')
             / NULLIF(count(DISTINCT r.id_reserva), 0), 2)                     AS porcentaje_cancelacion
FROM tipos_habitacion t
LEFT JOIN habitaciones h          ON h.id_tipo = t.id_tipo
LEFT JOIN reserva_habitaciones rh ON rh.id_habitacion = h.id_habitacion
LEFT JOIN reservas r              ON r.id_reserva = rh.id_reserva
GROUP BY t.id_tipo, t.nombre
ORDER BY porcentaje_cancelacion DESC NULLS LAST, t.nombre;

-- ---------------------------------------------------------------------
-- P6. Los diez huespedes con mas noches hospedadas.
-- Indicador: noches de reservas que llegaron a check-in (en curso o
-- finalizada). Se cuentan por reserva, no por habitacion.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_p06_top_huespedes_noches AS
SELECT h.id_huesped, h.nombres || ' ' || h.apellidos AS huesped,
       count(*)                                     AS estadias,
       sum(r.fecha_salida - r.fecha_entrada)        AS noches
FROM huespedes h
JOIN reservas r ON r.id_huesped = h.id_huesped
WHERE r.estado IN ('en curso', 'finalizada')
GROUP BY h.id_huesped
ORDER BY noches DESC, huesped
LIMIT 10;

-- ---------------------------------------------------------------------
-- P7. Habitaciones que nunca han sido incluidas en una reserva.
-- SUBCONSULTA NOT EXISTS: para cada habitacion busca alguna fila en
-- reserva_habitaciones; si no hay ninguna, la habitacion aparece.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_p07_habitaciones_sin_reserva AS
SELECT h.numero, h.piso, t.nombre AS tipo, h.estado
FROM habitaciones h
JOIN tipos_habitacion t ON t.id_tipo = h.id_tipo
WHERE NOT EXISTS (SELECT 1 FROM reserva_habitaciones rh WHERE rh.id_habitacion = h.id_habitacion)
ORDER BY h.numero;

-- ---------------------------------------------------------------------
-- P8. Huespedes que gastaron en total mas que el promedio de gasto por huesped.
-- Indicador: gasto = suma de pagos de sus reservas. El promedio se calcula
-- sobre los huespedes que tienen al menos un pago.
-- SUBCONSULTA en HAVING: (SELECT avg(...) FROM (gasto por huesped) g).
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_p08_huespedes_sobre_promedio AS
SELECT h.id_huesped, h.nombres || ' ' || h.apellidos AS huesped,
       sum(p.valor) AS gasto_total,
       (SELECT round(avg(g.total), 2)
          FROM (SELECT sum(p2.valor) AS total
                  FROM pagos p2 JOIN reservas r2 ON r2.id_reserva = p2.id_reserva
                 GROUP BY r2.id_huesped) g)  AS promedio_hotel
FROM huespedes h
JOIN reservas r ON r.id_huesped = h.id_huesped
JOIN pagos p    ON p.id_reserva = r.id_reserva
GROUP BY h.id_huesped
HAVING sum(p.valor) > (SELECT avg(g.total)
                         FROM (SELECT sum(p2.valor) AS total
                                 FROM pagos p2 JOIN reservas r2 ON r2.id_reserva = p2.id_reserva
                                GROUP BY r2.id_huesped) g)
ORDER BY gasto_total DESC;

-- ---------------------------------------------------------------------
-- P9. Reservas con mas noches que el promedio de las reservas que empezaron
-- en su mismo mes. SUBCONSULTA CORRELACIONADA: el promedio se recalcula para
-- el mes de entrada de cada reserva r (referencia r.fecha_entrada).
-- No cuenta canceladas ni en la reserva ni en el promedio.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_p09_reservas_sobre_promedio_mes AS
SELECT r.id_reserva, to_char(r.fecha_entrada, 'YYYY-MM') AS mes,
       (r.fecha_salida - r.fecha_entrada) AS noches,
       (SELECT round(avg(r2.fecha_salida - r2.fecha_entrada), 2)
          FROM reservas r2
         WHERE r2.estado <> 'cancelada'
           AND date_trunc('month', r2.fecha_entrada) = date_trunc('month', r.fecha_entrada)) AS promedio_mes
FROM reservas r
WHERE r.estado <> 'cancelada'
  AND (r.fecha_salida - r.fecha_entrada) >
      (SELECT avg(r2.fecha_salida - r2.fecha_entrada)
         FROM reservas r2
        WHERE r2.estado <> 'cancelada'
          AND date_trunc('month', r2.fecha_entrada) = date_trunc('month', r.fecha_entrada))
ORDER BY mes, r.id_reserva;

-- ---------------------------------------------------------------------
-- P10. Servicio adicional mas consumido por cada huesped con consumos.
-- Indicador: unidades consumidas (sum(cantidad)) por huesped y servicio.
-- SUBCONSULTA CORRELACIONADA en HAVING: el maximo se calcula para el huesped
-- del grupo exterior (h.id_huesped). Si hay empate se muestran ambos.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_p10_servicio_favorito AS
SELECT h.id_huesped, h.nombres || ' ' || h.apellidos AS huesped,
       s.nombre AS servicio, sum(c.cantidad) AS unidades
FROM huespedes h
JOIN reservas r ON r.id_huesped = h.id_huesped
JOIN estadias e ON e.id_reserva = r.id_reserva
JOIN consumos c ON c.id_estadia = e.id_estadia
JOIN servicios_adicionales s ON s.id_servicio = c.id_servicio
GROUP BY h.id_huesped, s.id_servicio, s.nombre
HAVING sum(c.cantidad) = (
    SELECT max(x.unidades)
      FROM (SELECT sum(c2.cantidad) AS unidades
              FROM reservas r2
              JOIN estadias e2 ON e2.id_reserva = r2.id_reserva
              JOIN consumos c2 ON c2.id_estadia = e2.id_estadia
             WHERE r2.id_huesped = h.id_huesped
             GROUP BY c2.id_servicio) x)
ORDER BY huesped, servicio;

-- ---------------------------------------------------------------------
-- RF-16. Ingresos por tipo de habitacion (todas las facturas emitidas).
-- Mismo indicador que P2 pero acumulado, con reservas y noches vendidas.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_ingresos_tipo AS
SELECT t.nombre AS tipo,
       count(DISTINCT r.id_reserva)                                 AS reservas_facturadas,
       COALESCE(sum(r.fecha_salida - r.fecha_entrada), 0)           AS noches_vendidas,
       COALESCE(sum(rh.tarifa_aplicada * (r.fecha_salida - r.fecha_entrada)), 0) AS ingresos_noches
FROM tipos_habitacion t
LEFT JOIN habitaciones h          ON h.id_tipo = t.id_tipo
LEFT JOIN reserva_habitaciones rh ON rh.id_habitacion = h.id_habitacion
LEFT JOIN reservas r              ON r.id_reserva = rh.id_reserva
                                 AND EXISTS (SELECT 1 FROM estadias e JOIN facturas f ON f.id_estadia = e.id_estadia
                                             WHERE e.id_reserva = r.id_reserva)
GROUP BY t.id_tipo, t.nombre
ORDER BY ingresos_noches DESC;

-- ---------------------------------------------------------------------
-- Indicadores del tablero de inicio (GET /api/dashboard).
-- Cada valor es una subconsulta escalar independiente.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW vw_dashboard AS
SELECT (SELECT count(*) FROM habitaciones)                                   AS total_habitaciones,
       (SELECT count(*) FROM habitaciones WHERE estado = 'disponible')       AS habitaciones_disponibles,
       (SELECT count(*) FROM habitaciones WHERE estado = 'ocupada')          AS habitaciones_ocupadas,
       (SELECT count(*) FROM habitaciones WHERE estado = 'mantenimiento')    AS habitaciones_mantenimiento,
       (SELECT count(*) FROM reservas WHERE estado = 'pendiente')            AS reservas_pendientes,
       (SELECT count(*) FROM reservas WHERE estado = 'confirmada')           AS reservas_confirmadas,
       (SELECT count(*) FROM estadias WHERE fecha_checkout IS NULL)          AS estadias_activas;
