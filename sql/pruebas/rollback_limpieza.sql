-- PRUEBA DE ROLLBACK (R8) - limpieza: elimina el trigger y la funcion de prueba.
DROP TRIGGER IF EXISTS trg_z_prueba_rollback ON reserva_habitaciones;
DROP FUNCTION IF EXISTS fn_prueba_rollback();
