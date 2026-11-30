-- =====================================================================
-- PRUEBA DE ROLLBACK (R8) - preparacion. NO forma parte de la instalacion.
-- Crea un trigger de prueba aislado que rechaza la insercion de la
-- habitacion 304 en reserva_habitaciones, DESPUES de que pr_crear_reserva ya
-- inserto la cabecera en reservas y la habitacion 301 (las habitaciones se
-- insertan en orden de ID: 301 = id 21, 304 = id 24).
-- Asi la falla ocurre a mitad de camino, con escrituras ya hechas.
-- Para quitarlo: ejecutar rollback_limpieza.sql
-- =====================================================================
CREATE OR REPLACE FUNCTION fn_prueba_rollback() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
    v_detalles INT;
BEGIN
    IF NEW.id_habitacion = (SELECT id_habitacion FROM habitaciones WHERE numero = '304') THEN
        -- Evidencia de que ya habia escrituras dentro de la transaccion
        SELECT count(*) INTO v_detalles FROM reserva_habitaciones WHERE id_reserva = NEW.id_reserva;
        RAISE EXCEPTION 'PRUEBA DE ROLLBACK: la reserva % ya tenía su cabecera y % habitación(es) insertadas; se rechaza la habitación 304 y se revierte todo',
            NEW.id_reserva, v_detalles;
    END IF;
    RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS trg_prueba_rollback ON reserva_habitaciones;
-- El nombre empieza por "trg_z" para dispararse despues de trg_validar_asignacion
-- (PostgreSQL ejecuta los triggers del mismo evento en orden alfabetico).
DROP TRIGGER IF EXISTS trg_z_prueba_rollback ON reserva_habitaciones;
CREATE TRIGGER trg_z_prueba_rollback
    BEFORE INSERT ON reserva_habitaciones
    FOR EACH ROW EXECUTE FUNCTION fn_prueba_rollback();

-- SELECT de ANTES (guardar el resultado o la captura):
SELECT (SELECT count(*) FROM reservas)             AS total_reservas,
       (SELECT count(*) FROM reserva_habitaciones) AS total_detalles,
       (SELECT max(id_reserva) FROM reservas)      AS ultima_reserva;
SELECT r.id_reserva, rh.id_habitacion
FROM reservas r JOIN reserva_habitaciones rh USING (id_reserva)
WHERE rh.id_habitacion IN (21, 24);
-- Luego, desde la interfaz (Nueva reserva) o Postman:
--   POST /api/reservas {"id_huesped":5,"fecha_entrada":"2027-02-10","fecha_salida":"2027-02-12",
--                       "cantidad_personas":2,"habitaciones":[21,24]}
