-- =====================================================================
-- PRUEBA DE CONCURRENCIA (RNF-02, R8) - SESION A
-- Abrir dos pestanas de Query Tool en pgAdmin (o dos ventanas de psql) sobre
-- la misma base. Ejecutar este bloque en la pestana A, SIN el COMMIT final.
-- =====================================================================
BEGIN;  -- READ COMMITTED (nivel por defecto)
SET LOCAL application_name = 'sesion_A';
CALL pr_crear_reserva(5, '2027-02-12', '2027-02-14', 2, ARRAY[4], NULL);
-- En este punto A tiene el bloqueo FOR UPDATE de la habitacion 4 (104 Suite).

-- Mientras A sigue abierta, ejecutar concurrencia_sesion_b.sql en la pestana B
-- y ver en esta pestana quien espera a quien:
SELECT pid, application_name, state, wait_event_type, wait_event, left(query, 60) AS consulta
FROM pg_stat_activity
WHERE datname = current_database() AND application_name IN ('sesion_A', 'sesion_B');

-- Ahora confirmar A. B se desbloquea en ese momento y falla por el cruce.
COMMIT;

-- Verificacion: una sola reserva valida para la habitacion 4 en esas fechas
SELECT r.id_reserva, r.id_huesped, r.fecha_entrada, r.fecha_salida, r.estado
FROM reservas r JOIN reserva_habitaciones rh USING (id_reserva)
WHERE rh.id_habitacion = 4 AND r.estado <> 'cancelada'
  AND r.fecha_entrada < '2027-02-15' AND r.fecha_salida > '2027-02-12';
