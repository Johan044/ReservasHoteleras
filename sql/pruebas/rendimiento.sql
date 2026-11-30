-- =====================================================================
-- Prueba de rendimiento RNF-05: RF-06 con 500 habitaciones y 200.000 reservas.
-- SOLO en una base separada (NO en la de demostracion):
--   createdb reservas_rendimiento
--   psql -d reservas_rendimiento -f sql/01_create.sql
--   psql -d reservas_rendimiento -f sql/03_procedimientos_triggers.sql
--   psql -d reservas_rendimiento -f sql/04_vistas_indices.sql
--   psql -d reservas_rendimiento -f sql/pruebas/rendimiento.sql
-- Los datos se generan sin cruces por construccion: cada habitacion tiene
-- 400 reservas seguidas de 2 a 4 noches con 1 a 3 dias libres entre ellas.
-- Durante la carga masiva se desactivan los triggers de usuario y luego se
-- vuelven a activar (las reglas ya se cumplen por como se generan las fechas).
-- =====================================================================
\timing on

-- 5 tipos, 500 habitaciones (25 pisos x 20), 2.000 huespedes
INSERT INTO tipos_habitacion (nombre, capacidad_maxima, tarifa_noche) VALUES
    ('Sencilla', 1, 160000), ('Doble', 2, 230000), ('Familiar', 4, 350000), ('Suite', 3, 480000), ('Ejecutiva', 2, 290000);
INSERT INTO habitaciones (numero, piso, id_tipo)
SELECT (p * 100 + n)::text, LEAST(p, 20), (n % 5) + 1
FROM generate_series(1, 25) p, generate_series(1, 20) n;
INSERT INTO huespedes (tipo_documento, numero_documento, nombres, apellidos, correo, pais_origen)
SELECT 'CC', (80000000 + g)::text, 'Huesped' || g, 'Rendimiento', 'h' || g || '@correo.com', 'Colombia'
FROM generate_series(1, 2000) g;

ALTER TABLE reservas DISABLE TRIGGER USER;
ALTER TABLE reserva_habitaciones DISABLE TRIGGER USER;

-- 400 reservas por habitacion = 200.000 reservas, desde 2024-01-01
CREATE TEMP TABLE gen AS
SELECT h.id_habitacion, t.tarifa_noche, k,
       2 + ((h.id_habitacion * 7 + k) % 3)  AS noches,
       1 + ((h.id_habitacion + k * 5) % 3)  AS libres
FROM habitaciones h JOIN tipos_habitacion t USING (id_tipo), generate_series(1, 400) k;
CREATE TEMP TABLE fechas AS
SELECT id_habitacion, tarifa_noche, k, noches,
       DATE '2024-01-01' + (sum(noches + libres) OVER (PARTITION BY id_habitacion ORDER BY k) - noches - libres)::int AS entrada
FROM gen;

INSERT INTO reservas (id_reserva, id_huesped, fecha_creacion, fecha_entrada, fecha_salida, cantidad_personas, estado,
                      motivo_cancelacion, total_noches)
OVERRIDING SYSTEM VALUE
SELECT row_number() OVER (ORDER BY id_habitacion, k), 1 + (k % 2000), entrada - 15, entrada, entrada + noches, 1,
       CASE WHEN k % 10 = 0 THEN 'cancelada' WHEN entrada < CURRENT_DATE THEN 'finalizada' ELSE 'confirmada' END,
       CASE WHEN k % 10 = 0 THEN 'Carga de rendimiento' END,
       tarifa_noche * noches
FROM fechas;
INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada)
SELECT row_number() OVER (ORDER BY id_habitacion, k), id_habitacion, tarifa_noche FROM fechas;
SELECT setval(pg_get_serial_sequence('reservas', 'id_reserva'), (SELECT max(id_reserva) FROM reservas));

ALTER TABLE reservas ENABLE TRIGGER USER;
ALTER TABLE reserva_habitaciones ENABLE TRIGGER USER;
ANALYZE;

SELECT (SELECT count(*) FROM habitaciones) AS habitaciones, (SELECT count(*) FROM reservas) AS reservas,
       (SELECT min(fecha_entrada) FROM reservas) AS desde, (SELECT max(fecha_salida) FROM reservas) AS hasta;

-- 1) Tiempo de la funcion completa (lo que llama la API)
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM fn_consultar_disponibilidad('2026-12-10', '2026-12-11', 2);
SELECT count(*) AS libres FROM fn_consultar_disponibilidad('2026-12-10', '2026-12-11', 2);

-- 2) Plan de la consulta interna (equivalente a la funcion con fn_hay_cruce expandida)
EXPLAIN (ANALYZE, BUFFERS)
SELECT h.id_habitacion, h.numero, t.nombre, t.tarifa_noche
FROM habitaciones h JOIN tipos_habitacion t ON t.id_tipo = h.id_tipo
WHERE h.estado <> 'mantenimiento'
  AND NOT EXISTS (SELECT 1 FROM reserva_habitaciones rh JOIN reservas r ON r.id_reserva = rh.id_reserva
                  WHERE rh.id_habitacion = h.id_habitacion AND r.estado <> 'cancelada'
                    AND r.fecha_entrada < '2026-12-11' AND '2026-12-10' < r.fecha_salida);

-- 3) Una reserva real con todos los triggers activos sobre la base cargada
EXPLAIN (ANALYZE) SELECT fn_hay_cruce(250, '2026-12-10', '2026-12-11');
