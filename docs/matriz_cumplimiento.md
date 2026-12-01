# Matriz de cumplimiento

Relaciona cada requerimiento del enunciado con el código que lo implementa, la prueba que lo verifica y la evidencia guardada en `docs/evidencias/`. El estado "Cumple" solo se marca cuando hay una ejecución real que lo demuestra.

## Requerimientos técnicos R1 a R9

| Req. | Qué pide | Dónde está | Prueba | Evidencia | Estado |
|---|---|---|---|---|---|
| R1 | Mínimo 10 tablas con FK y restricciones; scripts en orden sin errores sobre una base vacía | `sql/01_create.sql` (11 tablas del dominio y `usuarios_app`, CHECK, UNIQUE, NOT NULL, FK con ON DELETE RESTRICT), scripts 01 a 06 | `sql/pruebas/restricciones.sql`; `tests/conftest.py` instala los seis scripts en una base nueva en cada ejecución | `salida_restricciones.txt`, `salida_pytest.txt`, `diagrama_er.pdf` | Cumple |
| R2 | CRUD de entidades principales con 200/201/204, 404 y 409 | `backend/routers/huespedes.py`, `tipos_habitacion.py`, `habitaciones.py`, `servicios.py`, `pagos.py`; `backend/services/crud.py`; `backend/exceptions.py` | `tests/test_crud.py` (6 pruebas), carpeta 1 de Postman | `salida_postman_newman.txt`, `12_crud_huespedes_409.png`, `13_crud_huespedes_formulario.png` | Cumple |
| R3 | Procedimientos de los casos de uso de la entrega 2, corregidos; al menos 2 llamados desde la API con sus mensajes de error | `pr_crear_reserva`, `pr_cancelar_reserva`, `pr_checkin`, `pr_realizar_checkout`, `pr_confirmar_reserva`, `fn_consultar_disponibilidad`, `fn_reporte_ocupacion` en `sql/03_procedimientos_triggers.sql`; llamados desde `backend/services/reservas.py` y `routers/reportes.py` | `sql/pruebas/procedimientos.sql`, `tests/test_reservas.py` | `salida_procedimientos.txt`, `06_error_fechas_cruzadas.png`, `07_error_capacidad.png`, `11_factura.png` | Cumple (los 5 procedimientos se llaman desde la API) |
| R4 | Un trigger BEFORE que rechace y uno AFTER con efecto en otra tabla, disparados por la API | BEFORE: `trg_validar_asignacion`, `trg_validar_consumo`, `trg_validar_pago`, `trg_validar_cambio_reserva`, `trg_validar_estado_habitacion`. AFTER: `trg_historial_reserva` escribe en `historial_estado_reserva` | `sql/pruebas/triggers.sql`, `test_cancelacion_e_historial`, `test_habitacion_en_mantenimiento` | `salida_triggers.txt`, `08_historial_trigger_after.png`, `10_error_consumo_trigger_before.png` | Cumple |
| R5 | Al menos 1 endpoint con subconsulta | `GET /api/reportes/preguntas/7` (NOT EXISTS), `/8` (subconsulta en HAVING), `/9` y `/10` (correlacionadas), `GET /api/estadias` (subconsultas escalares en `vw_estadias_detalle`) | `test_subconsultas_y_reportes` | `15_pregunta_p10.png`, `16_pregunta_p7.png` | Cumple |
| R6 | Al menos 1 vista con JOINs usada desde un endpoint | `vw_reservas_detalle` en `sql/04_vistas_indices.sql`, usada por `GET /api/reservas`, `GET /api/reservas/{id}` y `GET /api/huespedes/{id}/reservas` | `test_flujo_completo_reserva` | `03_listado_reservas.png` | Cumple |
| R7 | Al menos 2 índices con comentario | `idx_reserva_habitacion`, `idx_reserva_fechas` (parcial), `idx_reserva_huesped`, `idx_pago_reserva`, `idx_consumo_estadia` en `sql/01_create.sql`, con comentario en el script y COMMENT ON INDEX en `04_vistas_indices.sql` | `sql/pruebas/rendimiento.sql` (EXPLAIN ANALYZE) | `salida_rendimiento.txt` (Index Only Scan using idx_reserva_habitacion) | Cumple |
| R8 | El caso de uso principal en una sola transacción; negocio 400, restricciones 409; evidencia de rollback | `POST /api/reservas` en `backend/routers/reservas.py`, `crear_reserva` en `backend/services/reservas.py` (BEGIN, CALL, COMMIT), `transaccion()` en `backend/database.py` | `tests/test_transacciones.py` (rollback después de escribir, trigger diferido en COMMIT, concurrencia, REPEATABLE READ rechazado); `sql/pruebas/rollback_*.sql`, `concurrencia_sesion_*.sql` | `rollback_1_antes.txt`, `rollback_2_peticion_respuesta.json`, `rollback_3_despues.txt`, `20_rollback_respuesta_api.png`, `concurrencia_sesion_a.txt`, `concurrencia_sesion_b.txt`; informe sección 4 | Cumple |
| R9 | Interfaz que use la API: listar la entidad principal, ejecutar el caso principal y mostrar el error de la API | `frontend/index.html`, `frontend/js/reservas.js` (listado, nueva reserva en 4 pasos, estadías), `frontend/js/api.js` (muestra "HTTP código: mensaje") | Recorrido con Playwright | `01_login.png` a `19_movil_360.png` | Cumple |

## Requerimientos funcionales RF-01 a RF-16

| RF | Endpoint | Objeto de base de datos | Prueba | Estado |
|---|---|---|---|---|
| RF-01 | `POST /api/huespedes`, `POST /api/auth/registro` | `fn_registrar_huesped_usuario`, `uq_huesped_documento` | `test_crud_huespedes`, `test_registro_huesped` | Cumple |
| RF-02 | `POST /api/tipos-habitacion` | CHECK de capacidad y tarifa | `test_crud_tipos_y_habitaciones` | Cumple |
| RF-03 | `POST /api/habitaciones` | UNIQUE de número, `ck_piso` | `test_crud_tipos_y_habitaciones` | Cumple |
| RF-04 | `PUT /api/tipos-habitacion/{id}` | GRANT solo a `rol_administrador` | `test_recepcionista_no_modifica_tarifas_api` | Cumple |
| RF-05 | `PUT /api/habitaciones/{id}` | `trg_validar_estado_habitacion` | `sql/pruebas/triggers.sql` | Cumple |
| RF-06 | `GET /api/disponibilidad` | `fn_consultar_disponibilidad` | `test_disponibilidad`, `rendimiento.sql` | Cumple |
| RF-07 | `POST /api/reservas` | `pr_crear_reserva`, triggers de asignación y capacidad | `test_flujo_completo_reserva`, `test_reserva_fechas_cruzadas`, `test_capacidad_insuficiente`, `tests/test_transacciones.py` | Cumple |
| RF-08 | `POST /api/reservas/{id}/cancelar` | `pr_cancelar_reserva`, `trg_historial_reserva` | `test_cancelacion_e_historial` | Cumple |
| RF-09 | `POST /api/pagos` | `trg_validar_pago` | `test_crud_pagos` | Cumple |
| RF-10 | `POST /api/reservas/{id}/checkin` | `pr_checkin` | `test_flujo_completo_reserva` | Cumple |
| RF-11 | `POST /api/servicios` | UNIQUE de nombre, CHECK de precio | `test_crud_servicios` | Cumple |
| RF-12 | `POST /api/estadias/{id}/consumos` | `trg_validar_consumo` | `test_flujo_completo_reserva`, `triggers.sql` | Cumple |
| RF-13 | `POST /api/estadias/{id}/checkout` | `pr_realizar_checkout` | `test_flujo_completo_reserva` | Cumple |
| RF-14 | `GET /api/huespedes/{id}/reservas` | `vw_reservas_detalle`, RLS | `test_huesped_solo_ve_sus_reservas_bd` | Cumple |
| RF-15 | `GET /api/reportes/ocupacion` | `fn_reporte_ocupacion` | `test_subconsultas_y_reportes` | Cumple |
| RF-16 | `GET /api/reportes/ingresos`, `/cancelaciones`, sección Reportes | `vw_ingresos_tipo`, `vw_p05_cancelacion_por_tipo` | `test_subconsultas_y_reportes` | Cumple |

## Requerimientos no funcionales

| RNF | Criterio | Evidencia | Estado |
|---|---|---|---|
| RNF-01 | Un consumo para una estadía inexistente es rechazado por la base | `salida_restricciones.txt` ("La estadía 9999 no existe"), FK de consumos | Cumple |
| RNF-02 | Dos sesiones sobre la misma habitación y fechas: una termina y la otra es rechazada | `concurrencia_sesion_a.txt`, `concurrencia_sesion_b.txt`, `test_concurrencia_misma_habitacion` | Cumple |
| RNF-03 | El recepcionista no modifica tarifas | `test_recepcionista_no_modifica_tarifas_bd` y `_api` (42501 y HTTP 403) | Cumple |
| RNF-04 | El gerente solo consulta | `test_gerente_no_inserta_bd` y `_api` | Cumple |
| RNF-05 | RF-06 en menos de 2 s con 500 habitaciones y 200.000 reservas | `salida_rendimiento.txt`: 163 ms | Cumple |
| RNF-06 | Respaldo diario con pg_dump, 30 días de retención, restauración | `scripts/backup.ps1`, `scripts/restore.ps1`, `salida_respaldo.txt` (restauración en 0,20 s con conteos iguales) | Cumple en Linux; falta ejecutar los .ps1 en Windows |
| RNF-07 | Todo cambio de estado queda en el historial con fecha, usuario y estados | `trg_historial_reserva`, `08_historial_trigger_after.png` | Cumple |
| RNF-08 | Chrome, Firefox y Edge, desde 360 px, reserva en máximo 4 pantallas | `19_movil_360.png` (Chromium a 360 px, una pantalla con 4 pasos) | Parcial: falta probar en Firefox y Edge |

## Parte 3 del enunciado (GitHub)

| Ítem | Estado |
|---|---|
| README con descripción, RF, instalación, diagrama ER, endpoints e integrantes | Hecho |
| Carpeta `sql/` con scripts numerados | Hecho |
| Comentarios en procedimientos, triggers y subconsultas | Hecho |
| Mínimo 10 commits descriptivos de todos los integrantes | Hecho: los tres integrantes tienen commits en el repositorio |
