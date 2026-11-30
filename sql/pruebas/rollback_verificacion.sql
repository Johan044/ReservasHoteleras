-- =====================================================================
-- PRUEBA DE ROLLBACK (R8) - verificacion, despues de la peticion fallida.
-- Los conteos deben ser IGUALES a los de rollback_preparacion.sql y no debe
-- existir la reserva cuyo numero aparecio en el mensaje de error.
-- (No se usa el salto del identity como evidencia: un ROLLBACK no devuelve
-- valores de secuencia, asi que el siguiente ID salta aunque no quede nada.)
-- =====================================================================
SELECT (SELECT count(*) FROM reservas)             AS total_reservas,
       (SELECT count(*) FROM reserva_habitaciones) AS total_detalles,
       (SELECT max(id_reserva) FROM reservas)      AS ultima_reserva;

-- Ni cabecera ni detalles de la reserva del mensaje (reemplazar 46 por ese numero):
SELECT * FROM reservas WHERE id_reserva = 46;
SELECT * FROM reserva_habitaciones WHERE id_reserva = 46;

-- La habitacion 301 (id 21), que si alcanzo a insertarse, no quedo asociada
-- a ninguna reserva para esas fechas:
SELECT r.id_reserva, rh.id_habitacion
FROM reservas r JOIN reserva_habitaciones rh USING (id_reserva)
WHERE rh.id_habitacion IN (21, 24);

-- El historial tampoco tiene filas nuevas de esa reserva:
SELECT * FROM historial_estado_reserva WHERE id_reserva = 46;
