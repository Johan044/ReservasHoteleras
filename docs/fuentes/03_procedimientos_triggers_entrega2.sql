-- Crear después de cargar 02_datos.sql. PostgreSQL 16+
-- RN-15 RN-19: valida disponibilidad; bloqueo de habitación en procedimiento serializa asignaciones.
CREATE OR REPLACE FUNCTION fn_validar_asignacion() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_estado TEXT; v_entrada DATE; v_salida DATE; v_reserva_estado TEXT;
BEGIN
 SELECT estado INTO v_estado FROM habitaciones WHERE id_habitacion=NEW.id_habitacion FOR UPDATE;
 IF v_estado='mantenimiento' THEN RAISE EXCEPTION 'Habitación % en mantenimiento', NEW.id_habitacion; END IF; -- RN-19
 SELECT fecha_entrada,fecha_salida,estado INTO v_entrada,v_salida,v_reserva_estado FROM reservas WHERE id_reserva=NEW.id_reserva;
 IF v_reserva_estado<>'cancelada' AND EXISTS (
  SELECT 1 FROM reserva_habitaciones rh JOIN reservas r ON r.id_reserva=rh.id_reserva
  WHERE rh.id_habitacion=NEW.id_habitacion AND rh.id_reserva<>NEW.id_reserva
   AND r.estado<>'cancelada' AND r.fecha_entrada<v_salida AND v_entrada<r.fecha_salida
 ) THEN RAISE EXCEPTION 'Habitación % ya reservada en fechas solicitadas', NEW.id_habitacion; END IF; -- RN-15
 RETURN NEW;
END $$;
CREATE TRIGGER trg_validar_asignacion BEFORE INSERT OR UPDATE ON reserva_habitaciones FOR EACH ROW EXECUTE FUNCTION fn_validar_asignacion();
-- RN-16: valida capacidad al finalizar asignación (procedimiento) y en cambios de cantidad.
CREATE OR REPLACE FUNCTION fn_validar_capacidad_reserva(p_id INT) RETURNS VOID LANGUAGE plpgsql AS $$
DECLARE v_personas INT; v_capacidad INT;
BEGIN
 SELECT cantidad_personas INTO v_personas FROM reservas WHERE id_reserva=p_id;
 SELECT COALESCE(sum(t.capacidad_maxima),0) INTO v_capacidad FROM reserva_habitaciones rh JOIN habitaciones h USING(id_habitacion) JOIN tipos_habitacion t USING(id_tipo) WHERE rh.id_reserva=p_id;
 IF v_personas>v_capacidad THEN RAISE EXCEPTION 'Reserva %: % personas exceden capacidad %',p_id,v_personas,v_capacidad; END IF;
END $$;
CREATE OR REPLACE FUNCTION fn_control_capacidad() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF TG_TABLE_NAME='reservas' THEN
  IF EXISTS(SELECT 1 FROM reserva_habitaciones WHERE id_reserva=NEW.id_reserva) THEN PERFORM fn_validar_capacidad_reserva(NEW.id_reserva); END IF;
 ELSE
  PERFORM fn_validar_capacidad_reserva(COALESCE(NEW.id_reserva,OLD.id_reserva));
 END IF;
 RETURN NULL;
END $$;
-- Constraint triggers diferidos: permiten insertar cabecera antes de detalles dentro de la misma transacción.
CREATE CONSTRAINT TRIGGER trg_capacidad_detalle AFTER INSERT OR UPDATE OR DELETE ON reserva_habitaciones DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION fn_control_capacidad();
CREATE CONSTRAINT TRIGGER trg_capacidad_cabecera AFTER UPDATE OF cantidad_personas ON reservas DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION fn_control_capacidad();
-- RN-17
CREATE OR REPLACE FUNCTION fn_validar_consumo() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE v_checkout TIMESTAMPTZ;
BEGIN
 SELECT fecha_checkout INTO v_checkout FROM estadias WHERE id_estadia=NEW.id_estadia FOR UPDATE;
 IF v_checkout IS NOT NULL THEN RAISE EXCEPTION 'No se permiten consumos después del check-out de estadía %',NEW.id_estadia; END IF;
 RETURN NEW;
END $$;
CREATE TRIGGER trg_validar_consumo BEFORE INSERT OR UPDATE ON consumos FOR EACH ROW EXECUTE FUNCTION fn_validar_consumo();
-- RN-18
CREATE OR REPLACE FUNCTION fn_historial_reserva() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 INSERT INTO historial_estado_reserva(id_reserva,estado_anterior,estado_nuevo) VALUES(NEW.id_reserva,OLD.estado,NEW.estado);
 RETURN NEW;
END $$;
CREATE TRIGGER trg_historial_reserva AFTER UPDATE OF estado ON reservas FOR EACH ROW WHEN (OLD.estado IS DISTINCT FROM NEW.estado) EXECUTE FUNCTION fn_historial_reserva();
-- RF-06
CREATE OR REPLACE FUNCTION fn_consultar_disponibilidad(p_entrada DATE,p_salida DATE,p_personas INT)
RETURNS TABLE(id_habitacion INT,numero VARCHAR,id_tipo INT,capacidad INT,tarifa NUMERIC) LANGUAGE plpgsql AS $$
BEGIN
 IF p_entrada IS NULL OR p_salida IS NULL OR p_salida<=p_entrada OR p_personas<1 THEN RAISE EXCEPTION 'Rango de fechas o personas inválido'; END IF;
 RETURN QUERY SELECT h.id_habitacion,h.numero,h.id_tipo,t.capacidad_maxima,t.tarifa_noche FROM habitaciones h JOIN tipos_habitacion t USING(id_tipo)
 WHERE h.estado='disponible' AND t.capacidad_maxima>=p_personas
 AND NOT EXISTS(SELECT 1 FROM reserva_habitaciones rh JOIN reservas r USING(id_reserva) WHERE rh.id_habitacion=h.id_habitacion AND r.estado<>'cancelada' AND r.fecha_entrada<p_salida AND p_entrada<r.fecha_salida)
 ORDER BY h.numero;
END $$;
-- RF-07: llamar como única sentencia CALL; PostgreSQL confirma o revierte la llamada atómicamente.
CREATE OR REPLACE PROCEDURE pr_crear_reserva(IN p_huesped INT,IN p_entrada DATE,IN p_salida DATE,IN p_personas INT,IN p_habitaciones INT[],INOUT p_reserva INT DEFAULT NULL)
LANGUAGE plpgsql AS $$
DECLARE v_hab INT; v_tarifa NUMERIC; v_total NUMERIC:=0; v_capacidad INT:=0; v_estado TEXT;
BEGIN
 IF p_entrada IS NULL OR p_salida IS NULL OR p_salida<=p_entrada OR p_personas<1 THEN RAISE EXCEPTION 'Fechas o cantidad de personas inválidas'; END IF;
 IF p_habitaciones IS NULL OR cardinality(p_habitaciones)=0 OR EXISTS(SELECT 1 FROM unnest(p_habitaciones) x GROUP BY x HAVING count(*)>1) THEN RAISE EXCEPTION 'Debe indicar habitaciones únicas'; END IF;
 PERFORM 1 FROM huespedes WHERE id_huesped=p_huesped;
 IF NOT FOUND THEN RAISE EXCEPTION 'Huésped % no existe',p_huesped; END IF;
 -- Orden global estable de bloqueo para evitar deadlocks entre reservas múltiples.
 FOR v_hab IN SELECT DISTINCT x FROM unnest(p_habitaciones) AS x ORDER BY x LOOP
  SELECT h.estado,t.tarifa_noche,t.capacidad_maxima INTO v_estado,v_tarifa,v_capacidad FROM habitaciones h JOIN tipos_habitacion t USING(id_tipo) WHERE h.id_habitacion=v_hab FOR UPDATE OF h;
  IF NOT FOUND THEN RAISE EXCEPTION 'Habitación % no existe',v_hab; END IF;
  IF v_estado<>'disponible' THEN RAISE EXCEPTION 'Habitación % no está disponible',v_hab; END IF;
  IF EXISTS(SELECT 1 FROM reserva_habitaciones rh JOIN reservas r USING(id_reserva) WHERE rh.id_habitacion=v_hab AND r.estado<>'cancelada' AND r.fecha_entrada<p_salida AND p_entrada<r.fecha_salida) THEN RAISE EXCEPTION 'Habitación % ocupada en ese rango',v_hab; END IF;
 END LOOP;
 SELECT sum(t.capacidad_maxima),sum(t.tarifa_noche)*(p_salida-p_entrada) INTO v_capacidad,v_total FROM habitaciones h JOIN tipos_habitacion t USING(id_tipo) WHERE h.id_habitacion=ANY(p_habitaciones);
 IF p_personas>v_capacidad THEN RAISE EXCEPTION 'Capacidad insuficiente: % personas para % plazas',p_personas,v_capacidad; END IF;
 INSERT INTO reservas(id_huesped,fecha_entrada,fecha_salida,cantidad_personas,total_noches) VALUES(p_huesped,p_entrada,p_salida,p_personas,v_total) RETURNING id_reserva INTO p_reserva;
 INSERT INTO reserva_habitaciones(id_reserva,id_habitacion,tarifa_aplicada) SELECT p_reserva,h.id_habitacion,t.tarifa_noche FROM habitaciones h JOIN tipos_habitacion t USING(id_tipo) WHERE h.id_habitacion=ANY(p_habitaciones);
END $$;
-- RF-08
CREATE OR REPLACE PROCEDURE pr_cancelar_reserva(p_reserva INT,p_motivo TEXT) LANGUAGE plpgsql AS $$
DECLARE v_estado TEXT;
BEGIN
 SELECT estado INTO v_estado FROM reservas WHERE id_reserva=p_reserva FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Reserva % no existe',p_reserva; END IF;
 IF v_estado NOT IN ('pendiente','confirmada') THEN RAISE EXCEPTION 'No se puede cancelar reserva % en estado %',p_reserva,v_estado; END IF;
 IF nullif(btrim(p_motivo),'') IS NULL THEN RAISE EXCEPTION 'El motivo es obligatorio'; END IF;
 UPDATE reservas SET estado='cancelada',motivo_cancelacion=p_motivo WHERE id_reserva=p_reserva;
END $$;
-- RF-10
CREATE OR REPLACE PROCEDURE pr_checkin(p_reserva INT) LANGUAGE plpgsql AS $$
DECLARE v_estado TEXT; v_hab INT;
BEGIN
 SELECT estado INTO v_estado FROM reservas WHERE id_reserva=p_reserva FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Reserva % no existe',p_reserva; END IF;
 IF v_estado<>'confirmada' THEN RAISE EXCEPTION 'Check-in exige reserva confirmada'; END IF;
 FOR v_hab IN SELECT id_habitacion FROM reserva_habitaciones WHERE id_reserva=p_reserva ORDER BY id_habitacion LOOP
  PERFORM 1 FROM habitaciones WHERE id_habitacion=v_hab AND estado='disponible' FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Habitación % no está disponible para check-in',v_hab; END IF;
 END LOOP;
 INSERT INTO estadias(id_reserva) VALUES(p_reserva);
 UPDATE habitaciones SET estado='ocupada' WHERE id_habitacion IN (SELECT id_habitacion FROM reserva_habitaciones WHERE id_reserva=p_reserva);
 UPDATE reservas SET estado='en curso' WHERE id_reserva=p_reserva;
END $$;
-- RF-13
CREATE OR REPLACE PROCEDURE pr_realizar_checkout(p_estadia INT) LANGUAGE plpgsql AS $$
DECLARE v_reserva INT; v_checkout TIMESTAMPTZ; v_noches NUMERIC; v_consumos NUMERIC; v_pagos NUMERIC; v_total NUMERIC;
BEGIN
 SELECT id_reserva,fecha_checkout INTO v_reserva,v_checkout FROM estadias WHERE id_estadia=p_estadia FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Estadía % no existe',p_estadia; END IF;
 IF v_checkout IS NOT NULL THEN RAISE EXCEPTION 'Estadía % ya tiene check-out',p_estadia; END IF;
 PERFORM 1 FROM reservas WHERE id_reserva=v_reserva AND estado='en curso' FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Reserva de estadía % no está en curso',p_estadia; END IF;
 SELECT total_noches INTO v_noches FROM reservas WHERE id_reserva=v_reserva;
 SELECT COALESCE(sum(cantidad*precio_unitario),0) INTO v_consumos FROM consumos WHERE id_estadia=p_estadia;
 SELECT COALESCE(sum(valor),0) INTO v_pagos FROM pagos WHERE id_reserva=v_reserva;
 v_total:=v_noches+v_consumos;
 IF v_pagos>v_total THEN RAISE EXCEPTION 'Pagos (%) exceden factura (%)',v_pagos,v_total; END IF;
 INSERT INTO facturas(id_estadia,subtotal_noches,subtotal_consumos,total,pagos_aplicados,saldo) VALUES(p_estadia,v_noches,v_consumos,v_total,v_pagos,v_total-v_pagos);
 UPDATE estadias SET fecha_checkout=now() WHERE id_estadia=p_estadia;
 UPDATE habitaciones SET estado='disponible' WHERE id_habitacion IN(SELECT id_habitacion FROM reserva_habitaciones WHERE id_reserva=v_reserva);
 UPDATE reservas SET estado='finalizada' WHERE id_reserva=v_reserva;
END $$;
-- RF-15: noches ocupadas por reservas no canceladas, por mes y tipo.
CREATE OR REPLACE FUNCTION fn_reporte_ocupacion(p_anio INT)
RETURNS TABLE(mes INT,tipo VARCHAR,noches_reservadas BIGINT,noches_disponibles BIGINT,porcentaje NUMERIC) LANGUAGE sql STABLE AS $$
 WITH meses AS (SELECT generate_series(make_date(p_anio,1,1),make_date(p_anio,12,1),interval '1 month')::date AS inicio),
 base AS (SELECT m.inicio,t.id_tipo,t.nombre,count(h.id_habitacion) AS habitaciones FROM meses m CROSS JOIN tipos_habitacion t LEFT JOIN habitaciones h ON h.id_tipo=t.id_tipo GROUP BY m.inicio,t.id_tipo,t.nombre),
 ocup AS (SELECT b.inicio,b.id_tipo,COALESCE(sum(GREATEST(0,LEAST(r.fecha_salida,(b.inicio+interval '1 month')::date)-GREATEST(r.fecha_entrada,b.inicio))),0)::bigint AS noches FROM base b LEFT JOIN habitaciones h ON h.id_tipo=b.id_tipo LEFT JOIN reserva_habitaciones rh ON rh.id_habitacion=h.id_habitacion LEFT JOIN reservas r ON r.id_reserva=rh.id_reserva AND r.estado<>'cancelada' GROUP BY b.inicio,b.id_tipo)
 SELECT extract(month from b.inicio)::int,b.nombre,o.noches,(b.habitaciones*((b.inicio+interval '1 month')::date-b.inicio))::bigint,CASE WHEN b.habitaciones=0 THEN 0 ELSE round(100.0*o.noches/(b.habitaciones*((b.inicio+interval '1 month')::date-b.inicio)),2) END FROM base b JOIN ocup o ON o.inicio=b.inicio AND o.id_tipo=b.id_tipo ORDER BY 1,2;
$$;
