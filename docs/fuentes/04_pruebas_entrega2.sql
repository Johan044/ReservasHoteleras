-- Ejecutar cada prueba por separado en pgAdmin; las fallas son intencionales.
-- CHECK RN-05
INSERT INTO tipos_habitacion(nombre,capacidad_maxima,tarifa_noche) VALUES('Tarifa inválida',2,-100);
-- FK RN-04
INSERT INTO habitaciones(numero,piso,id_tipo) VALUES('999',9,99999);
-- UNIQUE RN-03
INSERT INTO habitaciones(numero,piso,id_tipo) VALUES('101',1,1);
-- RN-15: choque de fechas (habitacion 1 tiene reserva 1, del 1 al 3 enero 2026)
CALL pr_crear_reserva(1,'2026-01-02','2026-01-04',1,ARRAY[1],NULL);
-- Éxito RF-06
SELECT * FROM fn_consultar_disponibilidad('2027-02-10','2027-02-12',1);
-- Éxito RF-07 (usar nueva fecha para no chocar)
CALL pr_crear_reserva(1,'2027-02-10','2027-02-12',1,ARRAY[1],NULL);
-- Éxito RF-08: reserva 6 está confirmada
CALL pr_cancelar_reserva(6,'El huésped cambió su itinerario');
SELECT id_reserva,estado,motivo_cancelacion FROM reservas WHERE id_reserva=6;
SELECT * FROM historial_estado_reserva WHERE id_reserva=6;
-- Error RF-08: reserva 1 finalizada
CALL pr_cancelar_reserva(1,'Solicitud tardía');
-- Error RF-10: reserva 1 finalizada
CALL pr_checkin(1);
-- Éxito RF-10: reserva 7 confirmada; sus fechas históricas no impiden prueba de flujo
CALL pr_checkin(7);
SELECT * FROM estadias WHERE id_reserva=7;
-- Éxito RF-13: estadía creada para reserva 7
CALL pr_realizar_checkout((SELECT id_estadia FROM estadias WHERE id_reserva=7));
SELECT * FROM facturas WHERE id_estadia=(SELECT id_estadia FROM estadias WHERE id_reserva=7);
-- Error RN-17: consumo posterior al checkout
INSERT INTO consumos(id_estadia,id_servicio,cantidad,precio_unitario) VALUES(1,1,1,32000);
-- Error RF-13: estadía 1 ya finalizada
CALL pr_realizar_checkout(1);
-- RF-15
SELECT * FROM fn_reporte_ocupacion(2026);
-- Conteos
SELECT 'reservas' tabla,count(*) FROM reservas UNION ALL SELECT 'huespedes',count(*) FROM huespedes UNION ALL SELECT 'facturas',count(*) FROM facturas;
