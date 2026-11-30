-- =====================================================================
-- ReservasHoteleras - 06_roles_permisos.sql
-- Roles de PostgreSQL por actor (RNF-03, RNF-04), politicas de seguridad por
-- filas para el huesped y el usuario de conexion de la aplicacion.
-- Ejecutar como superusuario (postgres) despues de 05. Se puede repetir.
--
-- Esquema de seguridad:
--   app_reservas      LOGIN. Es el unico usuario con el que se conecta FastAPI.
--                     No es superusuario y no hereda permisos de sus roles
--                     (INHERIT FALSE): por si solo solo puede leer usuarios_app.
--   rol_huesped       NOLOGIN. Disponibilidad, crear y cancelar SUS reservas.
--   rol_recepcionista NOLOGIN. Huespedes, reservas, estadias, consumos, pagos.
--   rol_administrador NOLOGIN. Tipos, tarifas, habitaciones y servicios.
--   rol_gerente       NOLOGIN. Solo lectura (SELECT) y reportes.
--   DBA               Es el superusuario postgres (copias, roles, estructura).
-- En cada peticion el backend abre una transaccion y ejecuta
--   SET LOCAL ROLE rol_x;  set_config('app.usuario'/'app.rol'/'app.id_huesped', ..., true)
-- LOCAL / true hace que todo se deshaga al terminar la transaccion: el rol no
-- queda activo para la siguiente peticion que use la conexion.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Creacion de roles (solo si no existen)
-- ---------------------------------------------------------------------
DO $$
DECLARE
    r TEXT;
BEGIN
    FOREACH r IN ARRAY ARRAY['rol_huesped', 'rol_recepcionista', 'rol_administrador', 'rol_gerente'] LOOP
        IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = r) THEN
            EXECUTE format('CREATE ROLE %I NOLOGIN', r);
        END IF;
    END LOOP;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'app_reservas') THEN
        -- Contrasena de demostracion: cambiarla con ALTER ROLE y en el archivo .env
        CREATE ROLE app_reservas LOGIN PASSWORD 'app_reservas_2026' NOSUPERUSER NOCREATEDB NOCREATEROLE;
    END IF;
END $$;

-- app_reservas puede hacer SET ROLE a cada rol, pero no hereda sus permisos.
GRANT rol_huesped, rol_recepcionista, rol_administrador, rol_gerente
    TO app_reservas WITH INHERIT FALSE, SET TRUE;

-- ---------------------------------------------------------------------
-- 2. Se parte de cero: nadie tiene permisos sobre tablas, vistas ni funciones
-- ---------------------------------------------------------------------
DO $$ BEGIN
    EXECUTE format('GRANT CONNECT ON DATABASE %I TO app_reservas', current_database());
END $$;
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC, app_reservas,
    rol_huesped, rol_recepcionista, rol_administrador, rol_gerente;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC, app_reservas,
    rol_huesped, rol_recepcionista, rol_administrador, rol_gerente;
REVOKE ALL ON ALL PROCEDURES IN SCHEMA public FROM PUBLIC, app_reservas,
    rol_huesped, rol_recepcionista, rol_administrador, rol_gerente;
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
GRANT USAGE ON SCHEMA public TO app_reservas, rol_huesped, rol_recepcionista, rol_administrador, rol_gerente;

-- ---------------------------------------------------------------------
-- 3. Permisos propios de app_reservas (antes de activar un rol)
-- ---------------------------------------------------------------------
-- Login: leer el hash del usuario para verificarlo en Python con Argon2.
GRANT SELECT ON usuarios_app TO app_reservas;

-- FUNCION: fn_registrar_huesped_usuario  (POST /api/auth/registro, RF-01)
-- Crea el huesped y su usuario web en una sola transaccion. SECURITY DEFINER
-- porque quien se registra todavia no tiene rol. Recibe el hash ya calculado:
-- la contrasena en claro nunca llega a la base de datos.
CREATE OR REPLACE FUNCTION fn_registrar_huesped_usuario(
    p_tipo_documento VARCHAR, p_numero_documento VARCHAR, p_nombres VARCHAR, p_apellidos VARCHAR,
    p_telefono VARCHAR, p_correo VARCHAR, p_pais VARCHAR, p_usuario VARCHAR, p_hash TEXT)
RETURNS INT
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public, pg_temp AS $$
DECLARE
    v_id INT;
BEGIN
    INSERT INTO huespedes (tipo_documento, numero_documento, nombres, apellidos, telefono, correo, pais_origen)
    VALUES (p_tipo_documento, p_numero_documento, p_nombres, p_apellidos, p_telefono, p_correo, COALESCE(p_pais, 'Colombia'))
    RETURNING id_huesped INTO v_id;
    INSERT INTO usuarios_app (usuario, hash_contrasena, rol, id_huesped)
    VALUES (p_usuario, p_hash, 'huesped', v_id);
    RETURN v_id;
END $$;
REVOKE ALL ON FUNCTION fn_registrar_huesped_usuario FROM PUBLIC;
GRANT EXECUTE ON FUNCTION fn_registrar_huesped_usuario TO app_reservas;

-- ---------------------------------------------------------------------
-- 4. Funciones auxiliares que usan los procedimientos (las llama quien invoca)
-- ---------------------------------------------------------------------
GRANT EXECUTE ON FUNCTION fn_hay_cruce(INT, DATE, DATE, INT), fn_bloquear_habitacion(INT),
                          fn_huesped_actual(), fn_consultar_disponibilidad(DATE, DATE, INT)
    TO rol_huesped, rol_recepcionista, rol_administrador, rol_gerente;

-- ---------------------------------------------------------------------
-- 5. rol_huesped: catalogo publico y sus propias reservas
-- ---------------------------------------------------------------------
GRANT SELECT ON tipos_habitacion, habitaciones, servicios_adicionales TO rol_huesped;
GRANT SELECT ON huespedes TO rol_huesped;                              -- filtrado por politica
GRANT SELECT, INSERT ON reservas TO rol_huesped;                       -- filtrado por politica
GRANT UPDATE (estado, motivo_cancelacion, fecha_cancelacion) ON reservas TO rol_huesped;
GRANT SELECT, INSERT ON reserva_habitaciones TO rol_huesped;           -- filtrado por politica
GRANT SELECT ON historial_estado_reserva TO rol_huesped;               -- filtrado por politica
GRANT SELECT ON vw_reservas_detalle TO rol_huesped;                    -- security_invoker
GRANT EXECUTE ON PROCEDURE pr_crear_reserva(INT, DATE, DATE, INT, INT[], INT),
                           pr_cancelar_reserva(INT, TEXT) TO rol_huesped;

-- ---------------------------------------------------------------------
-- 6. rol_recepcionista: operacion diaria, sin tocar tarifas ni catalogos
-- ---------------------------------------------------------------------
GRANT SELECT ON ALL TABLES IN SCHEMA public TO rol_recepcionista;
REVOKE SELECT ON usuarios_app FROM rol_recepcionista;
GRANT INSERT, UPDATE, DELETE ON huespedes TO rol_recepcionista;
GRANT INSERT ON reservas, reserva_habitaciones, estadias, consumos, facturas TO rol_recepcionista;
GRANT UPDATE (estado, motivo_cancelacion, fecha_cancelacion, fecha_entrada, fecha_salida, cantidad_personas)
    ON reservas TO rol_recepcionista;
GRANT UPDATE (fecha_checkout) ON estadias TO rol_recepcionista;
GRANT UPDATE (estado) ON habitaciones TO rol_recepcionista;            -- check-in / check-out
GRANT INSERT, UPDATE, DELETE ON pagos TO rol_recepcionista;
GRANT EXECUTE ON PROCEDURE pr_crear_reserva(INT, DATE, DATE, INT, INT[], INT),
                           pr_confirmar_reserva(INT), pr_cancelar_reserva(INT, TEXT),
                           pr_checkin(INT, INT), pr_realizar_checkout(INT, INT) TO rol_recepcionista;
-- No recibe INSERT/UPDATE/DELETE sobre tipos_habitacion ni servicios_adicionales (RNF-03).

-- ---------------------------------------------------------------------
-- 7. rol_administrador: configuracion del hotel
-- ---------------------------------------------------------------------
GRANT SELECT ON ALL TABLES IN SCHEMA public TO rol_administrador;
REVOKE SELECT ON usuarios_app FROM rol_administrador;
GRANT INSERT, UPDATE, DELETE ON tipos_habitacion, habitaciones, servicios_adicionales TO rol_administrador;
GRANT EXECUTE ON FUNCTION fn_reporte_ocupacion(INT) TO rol_administrador;

-- ---------------------------------------------------------------------
-- 8. rol_gerente: solo lectura (RNF-04)
-- ---------------------------------------------------------------------
GRANT SELECT ON ALL TABLES IN SCHEMA public TO rol_gerente;            -- incluye vistas
REVOKE SELECT ON usuarios_app FROM rol_gerente;
GRANT EXECUTE ON FUNCTION fn_reporte_ocupacion(INT) TO rol_gerente;

-- Las vistas de reportes y el tablero se ejecutan con los permisos de su dueno.
REVOKE ALL ON vw_p01_reservas_por_mes, vw_p02_facturado_tipo_mes, vw_p03_huespedes_por_pais,
    vw_p04_ingresos_servicios, vw_p05_cancelacion_por_tipo, vw_p06_top_huespedes_noches,
    vw_p07_habitaciones_sin_reserva, vw_p08_huespedes_sobre_promedio,
    vw_p09_reservas_sobre_promedio_mes, vw_p10_servicio_favorito, vw_ingresos_tipo
    FROM rol_recepcionista;
GRANT SELECT ON vw_dashboard TO rol_recepcionista, rol_administrador, rol_gerente;

-- ---------------------------------------------------------------------
-- 9. Seguridad por filas (RLS): el huesped solo ve y modifica lo suyo.
-- El dueno de las tablas (postgres) y los triggers SECURITY DEFINER no se
-- ven afectados. El personal del hotel tiene una politica que deja ver todo.
-- ---------------------------------------------------------------------
ALTER TABLE huespedes                ENABLE ROW LEVEL SECURITY;
ALTER TABLE reservas                 ENABLE ROW LEVEL SECURITY;
ALTER TABLE reserva_habitaciones     ENABLE ROW LEVEL SECURITY;
ALTER TABLE historial_estado_reserva ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS pol_personal ON huespedes;
DROP POLICY IF EXISTS pol_huesped  ON huespedes;
CREATE POLICY pol_personal ON huespedes TO rol_recepcionista, rol_administrador, rol_gerente
    USING (true) WITH CHECK (true);
CREATE POLICY pol_huesped ON huespedes TO rol_huesped
    USING (id_huesped = fn_huesped_actual());

DROP POLICY IF EXISTS pol_personal ON reservas;
DROP POLICY IF EXISTS pol_huesped  ON reservas;
CREATE POLICY pol_personal ON reservas TO rol_recepcionista, rol_administrador, rol_gerente
    USING (true) WITH CHECK (true);
-- El huesped solo ve sus reservas y solo puede crear o modificar las suyas.
CREATE POLICY pol_huesped ON reservas TO rol_huesped
    USING (id_huesped = fn_huesped_actual())
    WITH CHECK (id_huesped = fn_huesped_actual());

DROP POLICY IF EXISTS pol_personal ON reserva_habitaciones;
DROP POLICY IF EXISTS pol_huesped  ON reserva_habitaciones;
CREATE POLICY pol_personal ON reserva_habitaciones TO rol_recepcionista, rol_administrador, rol_gerente
    USING (true) WITH CHECK (true);
-- La subconsulta sobre reservas tambien pasa por la politica de reservas.
CREATE POLICY pol_huesped ON reserva_habitaciones TO rol_huesped
    USING (EXISTS (SELECT 1 FROM reservas r WHERE r.id_reserva = reserva_habitaciones.id_reserva))
    WITH CHECK (EXISTS (SELECT 1 FROM reservas r WHERE r.id_reserva = reserva_habitaciones.id_reserva));

DROP POLICY IF EXISTS pol_personal ON historial_estado_reserva;
DROP POLICY IF EXISTS pol_huesped  ON historial_estado_reserva;
CREATE POLICY pol_personal ON historial_estado_reserva TO rol_recepcionista, rol_administrador, rol_gerente
    USING (true);
CREATE POLICY pol_huesped ON historial_estado_reserva TO rol_huesped
    USING (EXISTS (SELECT 1 FROM reservas r WHERE r.id_reserva = historial_estado_reserva.id_reserva));
