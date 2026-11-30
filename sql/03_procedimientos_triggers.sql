-- =====================================================================
-- ReservasHoteleras - 03_procedimientos_triggers.sql
-- Triggers (RN-15 a RN-19 y reglas complementarias), funciones y
-- procedimientos de los casos de uso. Se ejecuta DESPUES de 02_datos.sql.
-- PostgreSQL 16 o superior. Se puede ejecutar varias veces.
--
-- Codigos de error: las reglas de negocio usan RAISE EXCEPTION (SQLSTATE
-- P0001, la API responde 400). Cuando el recurso de la URL no existe se usa
-- ERRCODE 'no_data_found' (P0002, la API responde 404).
--
-- Seguridad: las funciones que validan reglas contra filas de otros usuarios
-- (cruces de fechas, capacidad, auditoria) son SECURITY DEFINER con
-- search_path fijo. Asi la regla se cumple aunque quien llama (por ejemplo el
-- rol huesped, que solo ve sus propias reservas) no tenga permiso de leer esas
-- filas. Los procedimientos de los casos de uso son SECURITY INVOKER: se
-- ejecutan con los permisos y las politicas de fila del rol que los llama.
--
-- Cambios frente a la entrega 2 (ver docs/informe_final.md, seccion 7):
--   * La disponibilidad ya no filtra por capacidad individual ni excluye
--     habitaciones ocupadas hoy: solo excluye mantenimiento y cruces de fechas.
--   * Nuevo pr_confirmar_reserva (pendiente -> confirmada).
--   * Una reserva no puede quedar sin habitaciones al terminar la transaccion.
--   * Cambios de fechas o estados en reservas vuelven a validar las reglas.
--   * Corregido fn_reporte_ocupacion (contaba las canceladas como ocupacion).
--   * El precio del consumo se toma del catalogo dentro de PostgreSQL.
--   * Pagos bloqueados cuando la estadia ya tiene factura.
-- =====================================================================

-- Se borran primero los objetos cuya firma cambio respecto a la entrega 2.
DROP FUNCTION IF EXISTS fn_consultar_disponibilidad(DATE, DATE, INT);
DROP FUNCTION IF EXISTS fn_reporte_ocupacion(INT);

-- =====================================================================
-- FUNCIONES AUXILIARES
-- =====================================================================

-- ---------------------------------------------------------------------
-- FUNCION: fn_hay_cruce(habitacion, entrada, salida, reserva_excluida)
-- Devuelve true si la habitacion ya esta en otra reserva NO cancelada cuyas
-- fechas se cruzan con [entrada, salida). Dos rangos se cruzan cuando
-- entrada_a < salida_b AND entrada_b < salida_a (la salida es libre ese dia).
-- La usan el trigger de RN-15, pr_crear_reserva y fn_consultar_disponibilidad.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_hay_cruce(p_habitacion INT, p_entrada DATE, p_salida DATE,
                                        p_excluir INT DEFAULT NULL)
RETURNS BOOLEAN
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
    SELECT EXISTS (
        SELECT 1
        FROM reserva_habitaciones rh
        JOIN reservas r ON r.id_reserva = rh.id_reserva
        WHERE rh.id_habitacion = p_habitacion
          AND rh.id_reserva IS DISTINCT FROM p_excluir
          AND r.estado <> 'cancelada'
          AND r.fecha_entrada < p_salida
          AND p_entrada < r.fecha_salida);
$$;

-- ---------------------------------------------------------------------
-- FUNCION: fn_bloquear_habitacion(habitacion)
-- Hace SELECT ... FOR UPDATE sobre la fila de la habitacion y devuelve su
-- estado, tarifa y capacidad. El bloqueo dura hasta el COMMIT o ROLLBACK de
-- la transaccion que la llama: una segunda transaccion que quiera la misma
-- habitacion espera aqui. Es SECURITY DEFINER porque FOR UPDATE exige permiso
-- UPDATE sobre habitaciones, que el huesped y el recepcionista no tienen.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_bloquear_habitacion(p_habitacion INT,
    OUT estado VARCHAR, OUT tarifa NUMERIC, OUT capacidad INT)
LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    SELECT h.estado, t.tarifa_noche, t.capacidad_maxima
      INTO estado, tarifa, capacidad
    FROM habitaciones h
    JOIN tipos_habitacion t ON t.id_tipo = h.id_tipo
    WHERE h.id_habitacion = p_habitacion
    FOR UPDATE OF h;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La habitación % no existe', p_habitacion;
    END IF;
END $$;

-- ---------------------------------------------------------------------
-- FUNCION: fn_huesped_actual()
-- Huesped de la sesion web. El backend lo fija con set_config('app.id_huesped',
-- ..., true) (solo dura la transaccion) cuando el usuario tiene rol huesped.
-- Devuelve NULL en cualquier otro caso. La usan las politicas de fila (06).
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_huesped_actual()
RETURNS INT LANGUAGE sql STABLE AS $$
    SELECT NULLIF(current_setting('app.id_huesped', true), '')::INT;
$$;

-- =====================================================================
-- TRIGGERS
-- =====================================================================

-- ---------------------------------------------------------------------
-- TRIGGER: trg_validar_asignacion  (RN-15, RN-19)
-- Se dispara BEFORE INSERT OR UPDATE en reserva_habitaciones, por cada fila.
-- 1. Bloquea la habitacion (FOR UPDATE) para serializar asignaciones.
-- 2. Rechaza la habitacion si esta en mantenimiento (RN-19).
-- 3. Rechaza la habitacion si ya esta en otra reserva no cancelada con
--    fechas cruzadas (RN-15).
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_validar_asignacion() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
    v_hab      RECORD;
    v_reserva  RECORD;
BEGIN
    -- Bloque 1: bloqueo y estado de la habitacion
    SELECT * INTO v_hab FROM fn_bloquear_habitacion(NEW.id_habitacion);
    IF v_hab.estado = 'mantenimiento' THEN
        RAISE EXCEPTION 'La habitación % está en mantenimiento y no se puede reservar', NEW.id_habitacion; -- RN-19
    END IF;

    -- Bloque 2: cruce de fechas con otras reservas de la misma habitacion
    SELECT fecha_entrada, fecha_salida, estado INTO v_reserva
    FROM reservas WHERE id_reserva = NEW.id_reserva;
    IF v_reserva.estado <> 'cancelada'
       AND fn_hay_cruce(NEW.id_habitacion, v_reserva.fecha_entrada, v_reserva.fecha_salida, NEW.id_reserva) THEN
        RAISE EXCEPTION 'La habitación % ya está reservada entre % y %',
            NEW.id_habitacion, v_reserva.fecha_entrada, v_reserva.fecha_salida;               -- RN-15
    END IF;
    RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS trg_validar_asignacion ON reserva_habitaciones;
CREATE TRIGGER trg_validar_asignacion
    BEFORE INSERT OR UPDATE ON reserva_habitaciones
    FOR EACH ROW EXECUTE FUNCTION fn_validar_asignacion();

-- ---------------------------------------------------------------------
-- TRIGGER: trg_validar_cambio_reserva  (RN-15 y transiciones de estado)
-- Se dispara BEFORE UPDATE OF fecha_entrada, fecha_salida, estado en reservas.
-- Evita que un UPDATE directo salte las reglas que valida la creacion:
-- 1. Solo permite las transiciones del ciclo de vida:
--      pendiente  -> confirmada | cancelada
--      confirmada -> en curso   | cancelada
--      en curso   -> finalizada
--    finalizada y cancelada son estados finales.
-- 2. Si cambian las fechas, vuelve a revisar el cruce de cada habitacion.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_validar_cambio_reserva() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
    v_hab INT;
BEGIN
    -- Bloque 1: transiciones de estado permitidas
    IF NEW.estado IS DISTINCT FROM OLD.estado AND NOT (
           (OLD.estado = 'pendiente'  AND NEW.estado IN ('confirmada', 'cancelada'))
        OR (OLD.estado = 'confirmada' AND NEW.estado IN ('en curso', 'cancelada'))
        OR (OLD.estado = 'en curso'   AND NEW.estado = 'finalizada')) THEN
        RAISE EXCEPTION 'La reserva % no puede pasar de "%" a "%"', OLD.id_reserva, OLD.estado, NEW.estado;
    END IF;

    -- Bloque 2: nuevas fechas -> revisar cruces con las demas reservas
    IF (NEW.fecha_entrada, NEW.fecha_salida) IS DISTINCT FROM (OLD.fecha_entrada, OLD.fecha_salida) THEN
        IF OLD.estado NOT IN ('pendiente', 'confirmada') THEN
            RAISE EXCEPTION 'Solo se pueden cambiar las fechas de una reserva pendiente o confirmada';
        END IF;
        FOR v_hab IN SELECT id_habitacion FROM reserva_habitaciones
                     WHERE id_reserva = NEW.id_reserva ORDER BY id_habitacion LOOP
            PERFORM fn_bloquear_habitacion(v_hab);
            IF fn_hay_cruce(v_hab, NEW.fecha_entrada, NEW.fecha_salida, NEW.id_reserva) THEN
                RAISE EXCEPTION 'La habitación % ya está reservada entre % y %',
                    v_hab, NEW.fecha_entrada, NEW.fecha_salida;                               -- RN-15
            END IF;
        END LOOP;
    END IF;
    RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS trg_validar_cambio_reserva ON reservas;
CREATE TRIGGER trg_validar_cambio_reserva
    BEFORE UPDATE OF fecha_entrada, fecha_salida, estado ON reservas
    FOR EACH ROW EXECUTE FUNCTION fn_validar_cambio_reserva();

-- ---------------------------------------------------------------------
-- FUNCION: fn_validar_capacidad_reserva(reserva)  (RN-16)
-- Compara las personas de la reserva con la suma de capacidades de sus
-- habitaciones. Tambien rechaza una reserva activa sin habitaciones.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_validar_capacidad_reserva(p_id INT) RETURNS VOID
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
    v_personas  INT;
    v_estado    TEXT;
    v_cantidad  INT;
    v_capacidad INT;
BEGIN
    SELECT cantidad_personas, estado INTO v_personas, v_estado FROM reservas WHERE id_reserva = p_id;
    IF NOT FOUND OR v_estado = 'cancelada' THEN
        RETURN;   -- la reserva ya no existe o no ocupa habitaciones
    END IF;
    SELECT count(*), COALESCE(sum(t.capacidad_maxima), 0) INTO v_cantidad, v_capacidad
    FROM reserva_habitaciones rh
    JOIN habitaciones h USING (id_habitacion)
    JOIN tipos_habitacion t USING (id_tipo)
    WHERE rh.id_reserva = p_id;
    IF v_cantidad = 0 THEN
        RAISE EXCEPTION 'La reserva % no tiene habitaciones asignadas', p_id;
    END IF;
    IF v_personas > v_capacidad THEN
        RAISE EXCEPTION 'La reserva % es para % personas y sus habitaciones admiten %',
            p_id, v_personas, v_capacidad;                                                   -- RN-16
    END IF;
END $$;

-- ---------------------------------------------------------------------
-- TRIGGERS: trg_capacidad_detalle, trg_capacidad_cabecera  (RN-16)
-- CONSTRAINT TRIGGER ... DEFERRABLE INITIALLY DEFERRED: se ejecutan al hacer
-- COMMIT y no despues de cada fila. Asi una reserva de dos habitaciones puede
-- insertar la cabecera y luego cada habitacion sin fallar a mitad de camino.
-- * trg_capacidad_detalle: AFTER INSERT/UPDATE/DELETE en reserva_habitaciones.
-- * trg_capacidad_cabecera: AFTER INSERT o UPDATE de cantidad_personas en
--   reservas. Al incluir INSERT garantiza que ninguna reserva confirme sin
--   habitaciones.
-- Si fallan, el error aparece en el COMMIT y toda la transaccion se revierte.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_control_capacidad() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    IF TG_TABLE_NAME = 'reservas' THEN
        PERFORM fn_validar_capacidad_reserva(NEW.id_reserva);
    ELSE
        PERFORM fn_validar_capacidad_reserva(COALESCE(NEW.id_reserva, OLD.id_reserva));
    END IF;
    RETURN NULL;
END $$;

DROP TRIGGER IF EXISTS trg_capacidad_detalle ON reserva_habitaciones;
CREATE CONSTRAINT TRIGGER trg_capacidad_detalle
    AFTER INSERT OR UPDATE OR DELETE ON reserva_habitaciones
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_control_capacidad();

DROP TRIGGER IF EXISTS trg_capacidad_cabecera ON reservas;
CREATE CONSTRAINT TRIGGER trg_capacidad_cabecera
    AFTER INSERT OR UPDATE OF cantidad_personas ON reservas
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW EXECUTE FUNCTION fn_control_capacidad();

-- ---------------------------------------------------------------------
-- TRIGGER: trg_validar_consumo  (RN-17 y precio historico)
-- Se dispara BEFORE INSERT OR UPDATE en consumos.
-- 1. Bloquea la estadia y rechaza el consumo si ya tiene check-out (RN-17).
--    El bloqueo evita que un consumo se cuele mientras se hace el check-out.
-- 2. En INSERT copia precio_unitario desde servicios_adicionales: el precio
--    lo decide la base de datos y queda fijo aunque el catalogo cambie.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_validar_consumo() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
    v_checkout TIMESTAMPTZ;
BEGIN
    -- Bloque 1: la estadia debe existir y seguir abierta
    SELECT fecha_checkout INTO v_checkout FROM estadias WHERE id_estadia = NEW.id_estadia FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La estadía % no existe', NEW.id_estadia USING ERRCODE = 'no_data_found';
    END IF;
    IF v_checkout IS NOT NULL THEN
        RAISE EXCEPTION 'No se pueden cargar consumos a la estadía %: ya tiene check-out (%)',
            NEW.id_estadia, to_char(v_checkout, 'YYYY-MM-DD HH24:MI');                      -- RN-17
    END IF;

    -- Bloque 2: precio historico tomado del catalogo
    IF TG_OP = 'INSERT' THEN
        SELECT precio INTO NEW.precio_unitario FROM servicios_adicionales WHERE id_servicio = NEW.id_servicio;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'El servicio adicional % no existe', NEW.id_servicio;
        END IF;
    END IF;
    RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS trg_validar_consumo ON consumos;
CREATE TRIGGER trg_validar_consumo
    BEFORE INSERT OR UPDATE ON consumos
    FOR EACH ROW EXECUTE FUNCTION fn_validar_consumo();

-- ---------------------------------------------------------------------
-- TRIGGER: trg_validar_pago  (coherencia pagos - facturas)
-- Se dispara BEFORE INSERT, UPDATE o DELETE en pagos.
-- 1. Bloquea la reserva (FOR UPDATE). El check-out bloquea la misma fila, asi
--    que un pago y un check-out simultaneos se ejecutan uno despues del otro y
--    la factura nunca deja por fuera un pago.
-- 2. Rechaza el cambio si la reserva ya tiene factura emitida.
-- 3. Rechaza pagos nuevos sobre reservas canceladas.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_validar_pago() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
    v_reserva INT;
    v_estado  TEXT;
BEGIN
    -- Bloque 1: bloqueo de la reserva (y de la reserva anterior si cambia)
    FOR v_reserva IN
        SELECT DISTINCT x FROM unnest(ARRAY[
            CASE WHEN TG_OP <> 'INSERT' THEN OLD.id_reserva END,
            CASE WHEN TG_OP <> 'DELETE' THEN NEW.id_reserva END]) AS x
        WHERE x IS NOT NULL ORDER BY x
    LOOP
        SELECT estado INTO v_estado FROM reservas WHERE id_reserva = v_reserva FOR UPDATE;
        IF NOT FOUND THEN
            CONTINUE;   -- la llave foranea rechazara el pago (SQLSTATE 23503)
        END IF;
        -- Bloque 2: factura ya emitida
        IF EXISTS (SELECT 1 FROM estadias e JOIN facturas f ON f.id_estadia = e.id_estadia
                   WHERE e.id_reserva = v_reserva) THEN
            RAISE EXCEPTION 'La reserva % ya tiene factura emitida: sus pagos no se pueden modificar', v_reserva;
        END IF;
        -- Bloque 3: reserva cancelada
        IF TG_OP <> 'DELETE' AND v_reserva = NEW.id_reserva AND v_estado = 'cancelada' THEN
            RAISE EXCEPTION 'La reserva % está cancelada y no admite pagos', v_reserva;
        END IF;
    END LOOP;
    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    END IF;
    RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS trg_validar_pago ON pagos;
CREATE TRIGGER trg_validar_pago
    BEFORE INSERT OR UPDATE OR DELETE ON pagos
    FOR EACH ROW EXECUTE FUNCTION fn_validar_pago();

-- ---------------------------------------------------------------------
-- TRIGGER: trg_validar_estado_habitacion  (RN-07 / RF-05)
-- Se dispara BEFORE UPDATE OF estado en habitaciones.
-- Impide mandar a mantenimiento una habitacion ocupada por una estadia en
-- curso. Las demas transiciones las hacen check-in, check-out y RF-05.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_validar_estado_habitacion() RETURNS trigger
LANGUAGE plpgsql AS $$
BEGIN
    IF OLD.estado = 'ocupada' AND NEW.estado = 'mantenimiento' THEN
        RAISE EXCEPTION 'La habitación % está ocupada: primero se debe hacer el check-out', OLD.numero;
    END IF;
    RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS trg_validar_estado_habitacion ON habitaciones;
CREATE TRIGGER trg_validar_estado_habitacion
    BEFORE UPDATE OF estado ON habitaciones
    FOR EACH ROW EXECUTE FUNCTION fn_validar_estado_habitacion();

-- ---------------------------------------------------------------------
-- TRIGGER: trg_historial_reserva  (RN-18, RNF-07) - trigger AFTER
-- Se dispara AFTER UPDATE OF estado en reservas, solo si el estado cambio.
-- Inserta en historial_estado_reserva el estado anterior, el nuevo, la hora y
-- quien hizo el cambio. Cuando el cambio viene de la aplicacion web se guarda
-- "usuario_web (rol_bd)", que el backend fija con set_config('app.usuario')
-- y set_config('app.rol'); desde pgAdmin se guarda el usuario de la sesion.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_historial_reserva() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
    v_usuario TEXT := NULLIF(current_setting('app.usuario', true), '');
    v_rol     TEXT := NULLIF(current_setting('app.rol', true), '');
BEGIN
    INSERT INTO historial_estado_reserva (id_reserva, estado_anterior, estado_nuevo, usuario_bd)
    VALUES (NEW.id_reserva, OLD.estado, NEW.estado,
            CASE WHEN v_usuario IS NULL THEN session_user::text
                 ELSE format('%s (%s)', v_usuario, COALESCE(v_rol, session_user::text)) END);
    RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS trg_historial_reserva ON reservas;
CREATE TRIGGER trg_historial_reserva
    AFTER UPDATE OF estado ON reservas
    FOR EACH ROW WHEN (OLD.estado IS DISTINCT FROM NEW.estado)
    EXECUTE FUNCTION fn_historial_reserva();

-- =====================================================================
-- FUNCIONES Y PROCEDIMIENTOS DE LOS CASOS DE USO
-- =====================================================================

-- ---------------------------------------------------------------------
-- FUNCION: fn_consultar_disponibilidad(entrada, salida, personas)  (RF-06)
-- Lista las habitaciones que se pueden reservar en el rango: no estan en
-- mantenimiento y no tienen otra reserva no cancelada que se cruce.
-- Una habitacion ocupada HOY puede salir disponible para fechas futuras.
-- No filtra por capacidad individual, porque una reserva puede llevar varias
-- habitaciones: cubre_sola indica si la habitacion alcanza por si sola.
-- La subconsulta NOT EXISTS esta dentro de fn_hay_cruce.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_consultar_disponibilidad(p_entrada DATE, p_salida DATE, p_personas INT)
RETURNS TABLE (id_habitacion INT, numero VARCHAR, piso INT, id_tipo INT, tipo VARCHAR,
               capacidad INT, tarifa NUMERIC, noches INT, valor_estadia NUMERIC, cubre_sola BOOLEAN)
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public, pg_temp AS $$
BEGIN
    -- Validaciones de entrada
    IF p_entrada IS NULL OR p_salida IS NULL OR p_personas IS NULL THEN
        RAISE EXCEPTION 'Debe indicar fecha de entrada, fecha de salida y cantidad de personas';
    END IF;
    IF p_salida <= p_entrada THEN
        RAISE EXCEPTION 'La fecha de salida (%) debe ser posterior a la de entrada (%)', p_salida, p_entrada;
    END IF;
    IF p_personas < 1 THEN
        RAISE EXCEPTION 'La cantidad de personas debe ser al menos 1';
    END IF;

    RETURN QUERY
    SELECT h.id_habitacion, h.numero, h.piso, t.id_tipo, t.nombre, t.capacidad_maxima, t.tarifa_noche,
           (p_salida - p_entrada), (p_salida - p_entrada) * t.tarifa_noche,
           t.capacidad_maxima >= p_personas
    FROM habitaciones h
    JOIN tipos_habitacion t ON t.id_tipo = h.id_tipo
    WHERE h.estado <> 'mantenimiento'
      AND NOT fn_hay_cruce(h.id_habitacion, p_entrada, p_salida)
    ORDER BY (t.capacidad_maxima >= p_personas) DESC, t.tarifa_noche, h.numero;
END $$;

-- ---------------------------------------------------------------------
-- PROCEDIMIENTO: pr_crear_reserva  (RF-07, caso de uso principal)
-- Crea una reserva de una o varias habitaciones como una sola transaccion.
-- Se llama con CALL; la transaccion la abre quien llama (el backend con
-- conn.transaction() o pgAdmin en autocommit). El procedimiento no hace
-- COMMIT: si cualquier paso falla, RAISE EXCEPTION revierte todo.
-- Pasos:
--   1-5. Valida huesped, fechas, personas, existencia y no repeticion de
--        habitaciones.
--   6.   Bloquea cada habitacion con FOR UPDATE en orden ascendente de ID
--        (orden fijo para que dos reservas no se bloqueen en cruz: deadlock).
--   7.   Con el bloqueo tomado vuelve a revisar el cruce de fechas. En READ
--        COMMITTED cada sentencia ve lo confirmado hasta ese momento, asi que
--        la segunda sesion, al despertar, si ve la reserva de la primera.
--   8-9. Valida capacidad total y calcula el valor del alojamiento.
--   10-11. Inserta la cabecera y las habitaciones (con tarifa historica).
--   12.  Los triggers BEFORE validan cada fila; los diferidos validan al COMMIT.
-- Parametro INOUT p_reserva: devuelve el ID creado (CALL devuelve una fila).
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE pr_crear_reserva(
    IN p_huesped INT, IN p_entrada DATE, IN p_salida DATE, IN p_personas INT,
    IN p_habitaciones INT[], INOUT p_reserva INT DEFAULT NULL)
LANGUAGE plpgsql AS $$
DECLARE
    v_hab       INT;
    v_bloqueo   RECORD;
    v_total     NUMERIC := 0;
    v_capacidad INT := 0;
BEGIN
    -- Bloque 1: aislamiento. Con REPEATABLE READ o SERIALIZABLE la foto de la
    -- transaccion es anterior al bloqueo y la revision del paso 7 no veria la
    -- reserva de otra sesion; por eso se exige READ COMMITTED.
    IF current_setting('transaction_isolation') <> 'read committed' THEN
        RAISE EXCEPTION 'pr_crear_reserva debe ejecutarse en READ COMMITTED (actual: %)',
            current_setting('transaction_isolation');
    END IF;

    -- Bloque 2: validaciones de datos (pasos 1 a 5)
    IF p_entrada IS NULL OR p_salida IS NULL OR p_salida <= p_entrada THEN
        RAISE EXCEPTION 'Fechas inválidas: la salida debe ser posterior a la entrada';
    END IF;
    IF p_entrada < CURRENT_DATE THEN
        RAISE EXCEPTION 'La fecha de entrada (%) ya pasó', p_entrada;
    END IF;
    IF p_personas IS NULL OR p_personas < 1 THEN
        RAISE EXCEPTION 'La cantidad de personas debe ser al menos 1';
    END IF;
    IF p_habitaciones IS NULL OR cardinality(p_habitaciones) = 0 THEN
        RAISE EXCEPTION 'Debe indicar al menos una habitación';
    END IF;
    IF EXISTS (SELECT 1 FROM unnest(p_habitaciones) x GROUP BY x HAVING count(*) > 1) THEN
        RAISE EXCEPTION 'La lista de habitaciones tiene habitaciones repetidas';
    END IF;
    PERFORM 1 FROM huespedes WHERE id_huesped = p_huesped;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'El huésped % no existe', p_huesped;
    END IF;

    -- Bloque 3: bloqueo ordenado y disponibilidad (pasos 6 y 7)
    FOR v_hab IN SELECT x FROM unnest(p_habitaciones) AS x ORDER BY x LOOP
        SELECT * INTO v_bloqueo FROM fn_bloquear_habitacion(v_hab);   -- espera si otra sesion la tiene
        IF v_bloqueo.estado = 'mantenimiento' THEN
            RAISE EXCEPTION 'La habitación % está en mantenimiento', v_hab;
        END IF;
        IF fn_hay_cruce(v_hab, p_entrada, p_salida) THEN
            RAISE EXCEPTION 'La habitación % ya está reservada entre % y %', v_hab, p_entrada, p_salida;
        END IF;
        v_capacidad := v_capacidad + v_bloqueo.capacidad;
        v_total := v_total + v_bloqueo.tarifa * (p_salida - p_entrada);
    END LOOP;

    -- Bloque 4: capacidad total (paso 8). El valor (paso 9) se sumo arriba.
    IF p_personas > v_capacidad THEN
        RAISE EXCEPTION 'Capacidad insuficiente: % personas para % plazas', p_personas, v_capacidad;
    END IF;

    -- Bloque 5: escrituras (pasos 10 y 11)
    INSERT INTO reservas (id_huesped, fecha_entrada, fecha_salida, cantidad_personas, total_noches)
    VALUES (p_huesped, p_entrada, p_salida, p_personas, v_total)
    RETURNING id_reserva INTO p_reserva;

    INSERT INTO reserva_habitaciones (id_reserva, id_habitacion, tarifa_aplicada)
    SELECT p_reserva, h.id_habitacion, t.tarifa_noche
    FROM habitaciones h JOIN tipos_habitacion t USING (id_tipo)
    WHERE h.id_habitacion = ANY (p_habitaciones)
    ORDER BY h.id_habitacion;
END $$;

-- ---------------------------------------------------------------------
-- PROCEDIMIENTO: pr_confirmar_reserva(reserva)  (operacion complementaria)
-- Pasa una reserva de pendiente a confirmada. Es el paso previo obligatorio
-- al check-in. El trigger AFTER trg_historial_reserva registra el cambio.
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE pr_confirmar_reserva(p_reserva INT)
LANGUAGE plpgsql AS $$
DECLARE
    v_estado TEXT;
BEGIN
    SELECT estado INTO v_estado FROM reservas WHERE id_reserva = p_reserva FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La reserva % no existe', p_reserva USING ERRCODE = 'no_data_found';
    END IF;
    IF v_estado <> 'pendiente' THEN
        RAISE EXCEPTION 'Solo se puede confirmar una reserva pendiente; la reserva % está %', p_reserva, v_estado;
    END IF;
    UPDATE reservas SET estado = 'confirmada' WHERE id_reserva = p_reserva;
END $$;

-- ---------------------------------------------------------------------
-- PROCEDIMIENTO: pr_cancelar_reserva(reserva, motivo)  (RF-08)
-- Cancela una reserva pendiente o confirmada con su motivo y fecha.
-- Bloquea la reserva (FOR UPDATE) para que no se cancele mientras otra sesion
-- hace el check-in. El trigger AFTER registra el cambio en el historial.
-- Para el rol huesped la politica de fila hace que una reserva ajena no se
-- vea: el procedimiento responde que no existe.
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE pr_cancelar_reserva(p_reserva INT, p_motivo TEXT)
LANGUAGE plpgsql AS $$
DECLARE
    v_estado TEXT;
BEGIN
    SELECT estado INTO v_estado FROM reservas WHERE id_reserva = p_reserva FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La reserva % no existe', p_reserva USING ERRCODE = 'no_data_found';
    END IF;
    IF v_estado NOT IN ('pendiente', 'confirmada') THEN
        RAISE EXCEPTION 'No se puede cancelar la reserva % porque está %', p_reserva, v_estado;
    END IF;
    IF NULLIF(btrim(p_motivo), '') IS NULL THEN
        RAISE EXCEPTION 'El motivo de cancelación es obligatorio';
    END IF;
    UPDATE reservas
       SET estado = 'cancelada', motivo_cancelacion = btrim(p_motivo), fecha_cancelacion = now()
     WHERE id_reserva = p_reserva;
END $$;

-- ---------------------------------------------------------------------
-- PROCEDIMIENTO: pr_checkin(reserva, INOUT estadia)  (RF-10)
-- Exige reserva confirmada y habitaciones disponibles (no ocupadas por otra
-- estadia ni en mantenimiento). Crea la estadia, marca las habitaciones como
-- ocupadas y pasa la reserva a "en curso". Devuelve el ID de la estadia.
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE pr_checkin(IN p_reserva INT, INOUT p_estadia INT DEFAULT NULL)
LANGUAGE plpgsql AS $$
DECLARE
    v_estado TEXT;
    v_hab    INT;
    v_bloq   RECORD;
BEGIN
    SELECT estado INTO v_estado FROM reservas WHERE id_reserva = p_reserva FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La reserva % no existe', p_reserva USING ERRCODE = 'no_data_found';
    END IF;
    IF v_estado <> 'confirmada' THEN
        RAISE EXCEPTION 'El check-in exige una reserva confirmada; la reserva % está %', p_reserva, v_estado;
    END IF;
    -- Bloqueo de habitaciones en orden ascendente y verificacion de estado
    FOR v_hab IN SELECT id_habitacion FROM reserva_habitaciones
                 WHERE id_reserva = p_reserva ORDER BY id_habitacion LOOP
        SELECT * INTO v_bloq FROM fn_bloquear_habitacion(v_hab);
        IF v_bloq.estado <> 'disponible' THEN
            RAISE EXCEPTION 'La habitación % está % y no permite el check-in', v_hab, v_bloq.estado;
        END IF;
    END LOOP;
    INSERT INTO estadias (id_reserva) VALUES (p_reserva) RETURNING id_estadia INTO p_estadia;
    UPDATE habitaciones SET estado = 'ocupada'
     WHERE id_habitacion IN (SELECT id_habitacion FROM reserva_habitaciones WHERE id_reserva = p_reserva);
    UPDATE reservas SET estado = 'en curso' WHERE id_reserva = p_reserva;
END $$;

-- ---------------------------------------------------------------------
-- PROCEDIMIENTO: pr_realizar_checkout(estadia, INOUT factura)  (RF-13)
-- Bloquea la estadia y la reserva, suma noches + consumos, descuenta pagos,
-- emite la factura, cierra la estadia, libera las habitaciones y finaliza la
-- reserva. Como trg_validar_pago bloquea la misma reserva, un pago no puede
-- registrarse a la vez que se calcula la factura.
-- ---------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE pr_realizar_checkout(IN p_estadia INT, INOUT p_factura INT DEFAULT NULL)
LANGUAGE plpgsql AS $$
DECLARE
    v_reserva  INT;
    v_checkout TIMESTAMPTZ;
    v_noches   NUMERIC;
    v_consumos NUMERIC;
    v_pagos    NUMERIC;
    v_total    NUMERIC;
BEGIN
    -- Bloque 1: bloqueos y validaciones
    SELECT id_reserva, fecha_checkout INTO v_reserva, v_checkout
    FROM estadias WHERE id_estadia = p_estadia FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La estadía % no existe', p_estadia USING ERRCODE = 'no_data_found';
    END IF;
    IF v_checkout IS NOT NULL THEN
        RAISE EXCEPTION 'La estadía % ya tiene check-out', p_estadia;
    END IF;
    SELECT total_noches INTO v_noches FROM reservas
    WHERE id_reserva = v_reserva AND estado = 'en curso' FOR UPDATE;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'La reserva de la estadía % no está en curso', p_estadia;
    END IF;

    -- Bloque 2: calculo de la factura
    SELECT COALESCE(sum(cantidad * precio_unitario), 0) INTO v_consumos FROM consumos WHERE id_estadia = p_estadia;
    SELECT COALESCE(sum(valor), 0) INTO v_pagos FROM pagos WHERE id_reserva = v_reserva;
    v_total := v_noches + v_consumos;
    IF v_pagos > v_total THEN
        RAISE EXCEPTION 'Los pagos (%) superan el total de la factura (%)', v_pagos, v_total;
    END IF;

    -- Bloque 3: escrituras
    INSERT INTO facturas (id_estadia, subtotal_noches, subtotal_consumos, total, pagos_aplicados, saldo)
    VALUES (p_estadia, v_noches, v_consumos, v_total, v_pagos, v_total - v_pagos)
    RETURNING id_factura INTO p_factura;
    UPDATE estadias SET fecha_checkout = now() WHERE id_estadia = p_estadia;
    UPDATE habitaciones SET estado = 'disponible'
     WHERE id_habitacion IN (SELECT id_habitacion FROM reserva_habitaciones WHERE id_reserva = v_reserva);
    UPDATE reservas SET estado = 'finalizada' WHERE id_reserva = v_reserva;
END $$;

-- ---------------------------------------------------------------------
-- FUNCION: fn_reporte_ocupacion(anio)  (RF-15)
-- Porcentaje de ocupacion por mes y tipo de habitacion:
--   noches ocupadas = noches de reservas NO canceladas que caen en el mes
--   noches disponibles = habitaciones del tipo x dias del mes
-- Correccion frente a la entrega 2: el LEFT JOIN dejaba filas NULL de
-- reservas canceladas, y GREATEST/LEAST con NULL las contaba como un mes
-- completo ocupado. Ahora las noches se calculan en una subconsulta que solo
-- trae reservas no canceladas y se cruzan con LEFT JOIN + COALESCE.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_reporte_ocupacion(p_anio INT)
RETURNS TABLE (mes INT, tipo VARCHAR, noches_reservadas BIGINT, noches_disponibles BIGINT, porcentaje NUMERIC)
LANGUAGE plpgsql STABLE AS $$
BEGIN
    IF p_anio IS NULL OR p_anio NOT BETWEEN 2000 AND 2100 THEN
        RAISE EXCEPTION 'El año % no es válido', p_anio;
    END IF;
    RETURN QUERY
    WITH meses AS (       -- primer y ultimo dia (exclusivo) de cada mes
        SELECT m::date AS inicio, (m + interval '1 month')::date AS fin
        FROM generate_series(make_date(p_anio, 1, 1), make_date(p_anio, 12, 1), interval '1 month') m
    ),
    inventario AS (       -- habitaciones por tipo
        SELECT t.id_tipo, t.nombre, count(h.id_habitacion) AS habitaciones
        FROM tipos_habitacion t LEFT JOIN habitaciones h ON h.id_tipo = t.id_tipo
        GROUP BY t.id_tipo, t.nombre
    ),
    ocupadas AS (         -- subconsulta: noches de reservas no canceladas por mes y tipo
        SELECT m.inicio, h.id_tipo,
               sum(LEAST(r.fecha_salida, m.fin) - GREATEST(r.fecha_entrada, m.inicio)) AS noches
        FROM meses m
        JOIN reservas r ON r.estado <> 'cancelada' AND r.fecha_entrada < m.fin AND r.fecha_salida > m.inicio
        JOIN reserva_habitaciones rh ON rh.id_reserva = r.id_reserva
        JOIN habitaciones h ON h.id_habitacion = rh.id_habitacion
        GROUP BY m.inicio, h.id_tipo
    )
    SELECT EXTRACT(MONTH FROM m.inicio)::int, i.nombre,
           COALESCE(o.noches, 0)::bigint,
           (i.habitaciones * (m.fin - m.inicio))::bigint,
           CASE WHEN i.habitaciones = 0 THEN 0
                ELSE round(100.0 * COALESCE(o.noches, 0) / (i.habitaciones * (m.fin - m.inicio)), 2) END
    FROM meses m
    CROSS JOIN inventario i
    LEFT JOIN ocupadas o ON o.inicio = m.inicio AND o.id_tipo = i.id_tipo
    ORDER BY 1, i.id_tipo;
END $$;
