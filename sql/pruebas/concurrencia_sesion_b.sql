-- =====================================================================
-- PRUEBA DE CONCURRENCIA (RNF-02, R8) - SESION B
-- Ejecutar en la pestana B mientras la sesion A tiene la transaccion abierta.
-- Misma habitacion (4), fechas cruzadas (13 al 15 de febrero).
-- =====================================================================
SET application_name = 'sesion_B';
SELECT clock_timestamp() AS inicio_b;
-- Esta sentencia se queda esperando el bloqueo de la habitacion 4 que tiene A.
-- Cuando A hace COMMIT, B despierta, vuelve a revisar el cruce y falla con:
--   ERROR: La habitación 4 ya está reservada entre 2027-02-13 y 2027-02-15
CALL pr_crear_reserva(6, '2027-02-13', '2027-02-15', 2, ARRAY[4], NULL);
SELECT clock_timestamp() AS fin_b;
