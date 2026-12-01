# Informe final: ReservasHoteleras

Bases de Datos Avanzadas, Universidad Distrital Francisco José de Caldas
Docente: René Alejandro Lobo Quintero
Integrantes: Juan David Pulido Rodríguez (20202020063), Nicolás David Murillo Guerrero (20202020080), Johan Sebastián Gutiérrez Pérez (20211020098)
Fecha: 1 de diciembre de 2026

## 1. Descripción del sistema

ReservasHoteleras es el sistema de reservas del Hotel Mirador Andino, un hotel ficticio de Bogotá. El problema que resuelve es el de un hotel que lleva las reservas en hojas de cálculo: dos recepcionistas pueden vender la misma habitación para fechas que se cruzan, los cambios de estado de una reserva no quedan registrados y el gerente no tiene una forma confiable de saber la ocupación de cada mes.

El sistema tiene cuatro tipos de usuario. El huésped crea su cuenta, consulta las habitaciones libres para unas fechas. Luego hace o cancela sus propias reservas. El recepcionista registra huéspedes y reservas, confirma, hace el check-in, carga consumos de servicios, registra pagos y hace el check-out con la factura. El administrador mantiene el catálogo de tipos de habitación, tarifas, habitaciones y servicios adicionales. El gerente solo consulta: ocupación por mes y tipo, ingresos, tasa de cancelación y las diez preguntas de negocio de la entrega 1.

La base de datos es PostgreSQL 16 y concentra las reglas: restricciones CHECK, UNIQUE y FK, ocho triggers, cinco procedimientos, funciones de consulta, vistas y permisos por rol (GRANT y REVOKE) con políticas de fila. La API está hecha en Python con FastAPI y Psycopg 3, sin ORM, y la interfaz es HTML con Bootstrap y JavaScript que solo habla con la API. Elegimos FastAPI en lugar de Spring Boot porque el grupo trabaja más cómodo en Python y porque con Psycopg se escribe el SQL directamente, igual que con JdbcTemplate. Así los procedimientos de la entrega 2 se llaman con `CALL` sin ninguna capa en medio.

## 2. Casos de uso

| # | Caso de uso | Actor | Descripción |
|---|---|---|---|
| CU-01 | Registrar huésped (RF-01) | Recepcionista, huésped | Se guardan los datos del huésped. Si lo hace el mismo huésped, en la misma transacción se crea su usuario con la contraseña en hash Argon2 |
| CU-02 | Mantener el catálogo (RF-02 a RF-05, RF-11) | Administrador | Crear, modificar y eliminar tipos de habitación, tarifas, habitaciones y servicios adicionales. Una habitación ocupada no puede pasar a mantenimiento |
| CU-03 | Consultar disponibilidad (RF-06) | Huésped, recepcionista | Dadas unas fechas y una cantidad de personas, lista las habitaciones que no están en mantenimiento ni reservadas en esas fechas, con el valor de la estadía |
| CU-04 | Crear reserva (RF-07). Caso de uso principal | Huésped, recepcionista | Reserva una o varias habitaciones para un huésped en una sola transacción: bloquea las habitaciones, revisa cruces y capacidad, calcula el valor e inserta la reserva con sus detalles |
| CU-05 | Confirmar reserva | Recepcionista | Pasa una reserva de pendiente a confirmada. Es necesario porque el check-in solo acepta reservas confirmadas |
| CU-06 | Cancelar reserva (RF-08) | Huésped, recepcionista | Cancela una reserva pendiente o confirmada con su motivo. El trigger AFTER deja el cambio en el historial |
| CU-07 | Registrar pago (RF-09) | Recepcionista | Registra un pago con fecha, valor y medio. Se rechaza si la reserva está cancelada o ya tiene factura |
| CU-08 | Hacer check-in (RF-10) | Recepcionista | Crea la estadía de una reserva confirmada y marca sus habitaciones como ocupadas |
| CU-09 | Cargar consumo (RF-12) | Recepcionista | Agrega a una estadía abierta el consumo de un servicio. El precio lo toma PostgreSQL del catálogo |
| CU-10 | Hacer check-out (RF-13) | Recepcionista | Cierra la estadía, genera la factura con noches más consumos menos pagos y libera las habitaciones |
| CU-11 | Consultar historial de reservas (RF-14) | Huésped, recepcionista | Muestra las reservas de un huésped con fechas, habitaciones, estado y valor. El huésped solo ve las suyas |
| CU-12 | Reporte de ocupación (RF-15) | Gerente | Porcentaje de ocupación por mes y por tipo de habitación para un año |
| CU-13 | Panel de gerencia (RF-16) | Gerente | Ocupación, ingresos por tipo de habitación, tasa de cancelación y las preguntas P1 a P10 |
| CU-14 | Iniciar y cerrar sesión | Todos | Valida usuario y contraseña y guarda el rol en una cookie de sesión firmada |

El caso de uso principal es CU-04, crear reserva. Es el mismo que se usó para el diseño transaccional de la entrega 2.

## 3. Diagrama entidad-relación

![Diagrama entidad-relación](diagrama_er.png)

El diagrama se generó leyendo el catálogo de PostgreSQL (`information_schema` y `pg_constraint`) después de ejecutar `sql/01_create.sql` sobre una base vacía, así que muestra exactamente las tablas, llaves y columnas del script. También está en `docs/diagrama_er.pdf` y en DBML en `docs/modelo_relacional.dbml`.

Las cardinalidades del modelo son estas:

| Relación | Cardinalidad | Cómo se implementa |
|---|---|---|
| huespedes a reservas | 1:N | `reservas.id_huesped` FK |
| tipos_habitacion a habitaciones | 1:N | `habitaciones.id_tipo` FK |
| reservas y habitaciones | N:M | tabla `reserva_habitaciones` con PK compuesta y la tarifa aplicada |
| reservas a estadias | 1:1 | `estadias.id_reserva` FK con UNIQUE |
| estadias a consumos | 1:N | `consumos.id_estadia` FK |
| servicios_adicionales a consumos | 1:N | `consumos.id_servicio` FK |
| reservas a pagos | 1:N | `pagos.id_reserva` FK |
| estadias a facturas | 1:1 | `facturas.id_estadia` FK con UNIQUE |
| reservas a historial_estado_reserva | 1:N | `historial_estado_reserva.id_reserva` FK |
| huespedes a usuarios_app | 1:0..1 | `usuarios_app.id_huesped` UNIQUE, nulo para el personal |

Las 11 tablas son las de la entrega 2. La tabla `usuarios_app` es técnica: guarda el usuario, el hash de la contraseña y el rol de la aplicación, y no hace parte del dominio del hotel. Todas las FK usan `ON DELETE RESTRICT`, por eso la API responde 409 cuando se intenta borrar, por ejemplo, un huésped con reservas.

## 4. Caso de uso principal: transacción

### 4.1 Cómo se ejecuta como una sola transacción

La reserva se crea con el procedimiento `pr_crear_reserva`, escrito en PL/pgSQL en `sql/03_procedimientos_triggers.sql`. El endpoint `POST /api/reservas` abre una transacción, llama `CALL pr_crear_reserva(...)` y confirma:

```python
with transaccion(usuario) as cur:          # BEGIN (conn.transaction())
    cur.execute("CALL pr_crear_reserva(%s, %s, %s, %s, %s, NULL)",
                (id_huesped, entrada, salida, personas, habitaciones))
    id_reserva = cur.fetchone()["p_reserva"]
# al salir del bloque: COMMIT, o ROLLBACK si hubo una excepción
```

Elegimos el procedimiento en lugar de armar la transacción en Python por tres razones. La primera es que la regla queda en un solo sitio: el procedimiento se ejecuta igual desde la API, desde pgAdmin o desde las pruebas, y ningún cliente puede saltarse un paso. La segunda es que todas las validaciones y escrituras ocurren dentro del servidor, en una sola llamada, sin ir y volver por la red mientras las habitaciones están bloqueadas. La tercera es que el procedimiento ya existía en la entrega 2 y el enunciado pide reutilizarlo corregido.

El procedimiento no hace COMMIT. La transacción la abre quien lo llama, porque la API necesita ejecutar antes, dentro de la misma transacción, `SET LOCAL ROLE` al rol del usuario y `set_config('app.id_huesped', ..., true)` para las políticas de fila. Al terminar el bloque `with`, Psycopg hace COMMIT. En ese momento corren los dos constraint triggers diferidos que revisan la capacidad de la reserva (RN-16). Si cualquier paso lanza una excepción, sea del procedimiento, de un trigger BEFORE o de un trigger diferido en el COMMIT, Psycopg hace ROLLBACK y la API devuelve el error.

Los pasos del procedimiento son:

1. Exige nivel de aislamiento READ COMMITTED (ver 4.3).
2. Valida fechas, que la entrada no esté en el pasado, personas, que haya al menos una habitación, que no haya habitaciones repetidas y que el huésped exista.
3. Recorre las habitaciones en orden ascendente de ID. Por cada una toma un bloqueo `FOR UPDATE`, rechaza si está en mantenimiento y vuelve a revisar el cruce de fechas ya con el bloqueo tomado.
4. Suma la capacidad y el valor (tarifa por noches). Si las personas superan la capacidad, rechaza.
5. Inserta la cabecera en `reservas` y una fila por habitación en `reserva_habitaciones` con la tarifa del momento. El trigger `trg_validar_asignacion` valida cada fila antes de insertarla.

Los errores de negocio usan `RAISE EXCEPTION` (SQLSTATE P0001) y la API los devuelve como 400 con el mismo mensaje. Las violaciones de restricciones (23505, 23503, 23514) se devuelven como 409. La traducción está en un solo archivo, `backend/exceptions.py`.

### 4.2 Qué filas se bloquean y qué problema se evita

El problema de concurrencia es la sobreventa: dos personas reservan al mismo tiempo la misma habitación para fechas que se cruzan. Sin control, las dos transacciones consultan, las dos ven la habitación libre y las dos insertan.

La solución es bloquear la fila de la habitación en `habitaciones` con `SELECT ... FOR UPDATE` (función `fn_bloquear_habitacion`) antes de revisar el cruce. La segunda transacción que pide el mismo bloqueo se queda esperando hasta que la primera termina. Solo se bloquean las habitaciones de la reserva, así que dos reservas de habitaciones distintas no se estorban. No se bloquea la tabla `reservas`, porque eso detendría todas las reservas del hotel.

Las habitaciones se bloquean siempre en orden ascendente de ID. Si una reserva pidiera 104 y 105 y otra 105 y 104 en ese orden, cada una podría quedarse con una y esperar la otra (deadlock). Con un orden fijo, la segunda siempre espera la primera habitación y el cruce no puede ocurrir.

La prueba se hizo con dos sesiones de psql sobre la habitación 104 (id 4). La sesión A reserva del 12 al 14 de febrero de 2027 y espera 6 segundos antes del COMMIT. La sesión B intenta reservar del 13 al 15. Salidas reales (`docs/evidencias/concurrencia_sesion_a.txt` y `concurrencia_sesion_b.txt`):

```
-- Sesión A
 a_inicio  21:00:05
CALL pr_crear_reserva(5, '2027-02-12', '2027-02-14', 2, ARRAY[4], NULL);
 p_reserva  47
-- consulta a pg_stat_activity mientras A no ha confirmado:
 application_name | state  | wait_event_type |  wait_event
 sesion_A         | active |                 |
 sesion_B         | active | Lock            | transactionid
COMMIT;
 a_commit  21:00:11

-- Sesión B
 b_inicio  21:00:07
CALL pr_crear_reserva(6, '2027-02-13', '2027-02-15', 2, ARRAY[4], NULL);
ERROR:  La habitación 4 ya está reservada entre 2027-02-13 y 2027-02-15
 b_fin  21:00:11
```

B empezó a las 21:00:07, quedó esperando el bloqueo (`Lock / transactionid`) y solo continuó a las 21:00:11, cuando A confirmó. Al despertar, la revisión de cruces vio la reserva 47 y rechazó. Al final hay una sola reserva activa sobre esa habitación. El mensaje muestra el ID interno de la habitación (4) y no su número (104); es un detalle que queda anotado en la sección 8. La misma prueba está automatizada con dos conexiones e hilos en `tests/test_transacciones.py::test_concurrencia_misma_habitacion`.

### 4.3 Por qué READ COMMITTED

En READ COMMITTED cada sentencia ve lo que ya está confirmado cuando empieza. Por eso la sesión B, al obtener el bloqueo después del COMMIT de A, ejecuta la revisión de cruces y sí ve la reserva nueva.

En REPEATABLE READ o SERIALIZABLE la transacción ve una foto tomada en su primera consulta, antes del bloqueo. La fila de la habitación no la modificó A (solo la bloqueó), así que B obtendría el bloqueo sin error de serialización, pero su foto no incluiría la reserva de A y la revisión diría que la habitación está libre. Eso es exactamente la sobreventa. Por eso el procedimiento comprueba `current_setting('transaction_isolation')` y rechaza cualquier otro nivel. Esto lo cubre la prueba `test_repeatable_read_rechazado`.

### 4.4 Evidencia del rollback

Para mostrar una falla a mitad de camino, con escrituras ya hechas, se instala un trigger de prueba aislado (`sql/pruebas/rollback_preparacion.sql`) que rechaza la inserción de la habitación 304 en `reserva_habitaciones`. Como el procedimiento inserta las habitaciones en orden de ID, cuando llega a la 304 ya insertó la cabecera de la reserva y la habitación 301. Este trigger no hace parte de la instalación y se quita con `rollback_limpieza.sql`.

Antes de la petición (`docs/evidencias/rollback_1_antes.txt`):

```
 total_reservas | total_detalles | ultima_reserva
             45 |             50 |             45
-- reservas que incluyan las habitaciones 301 o 304: (0 rows)
```

Petición desde la API y respuesta (`docs/evidencias/rollback_2_peticion_respuesta.json`):

```
POST /api/reservas
{"fecha_entrada":"2027-02-10","fecha_salida":"2027-02-12","cantidad_personas":2,
 "habitaciones":[21,24],"id_huesped":5}

HTTP 400
{"status":400,"error":"Regla de negocio",
 "message":"PRUEBA DE ROLLBACK: la reserva 46 ya tenía su cabecera y 1 habitación(es) insertadas; se rechaza la habitación 304 y se revierte todo",
 "path":"/api/reservas"}
```

El mensaje lo arma el trigger dentro de la transacción y confirma que en ese momento existían la reserva 46 y una fila de detalle. Después de la petición (`docs/evidencias/rollback_3_despues.txt`):

```
 total_reservas | total_detalles | ultima_reserva
             45 |             50 |             45
SELECT * FROM reservas WHERE id_reserva = 46;                  (0 rows)
SELECT * FROM reserva_habitaciones WHERE id_reserva = 46;      (0 rows)
SELECT * FROM historial_estado_reserva WHERE id_reserva = 46;  (0 rows)
```

Los conteos son iguales antes y después. No quedó la cabecera de la reserva 46 ni el detalle de la habitación 301, aunque los dos alcanzaron a insertarse. La captura de la interfaz con el mensaje está en `docs/evidencias/20_rollback_respuesta_api.png`. La prueba `test_rollback_despues_de_escribir` repite este caso de forma automática, y `test_trigger_diferido_falla_en_commit` muestra el otro camino: una reserva que pasa todas las validaciones de fila y falla en el COMMIT por capacidad.

## 5. Seguridad y roles

La aplicación se conecta como `app_reservas`, un usuario sin privilegios de superusuario y sin permisos propios sobre las tablas. Fue creado por `sql/06_roles_permisos.sql` como miembro de los cuatro roles de grupo con `INHERIT FALSE, SET TRUE`: no hereda sus permisos, solo puede cambiar a ellos con `SET ROLE`. En cada petición la API ejecuta `SET LOCAL ROLE` al rol del usuario de la sesión, así que si la API tuviera un error de lógica, PostgreSQL igual rechazaría la operación.

| Rol | Permisos principales |
|---|---|
| rol_huesped | SELECT de catálogo y de sus datos; crear y cancelar sus reservas. RLS limita huespedes, reservas, reserva_habitaciones e historial a su propio id |
| rol_recepcionista | huéspedes, reservas, estadías, consumos, pagos y facturas. Sin INSERT, UPDATE ni DELETE en tipos, tarifas ni servicios (RNF-03) |
| rol_administrador | catálogo completo y lectura de reportes |
| rol_gerente | solo SELECT (RNF-04) |

Los procedimientos de casos de uso son SECURITY INVOKER: corren con los permisos y las políticas de fila de quien los llama. Las funciones que deben ver filas de otros usuarios para validar una regla, como la revisión de cruces o la auditoría, son SECURITY DEFINER con `search_path` fijo. Por ejemplo, un huésped no puede leer las reservas de otros, pero la revisión de cruces sí debe verlas para no venderle una habitación ocupada. Las contraseñas se guardan con Argon2 y la sesión es una cookie firmada que expira en 8 horas.

Estas reglas tienen pruebas directas en `tests/test_permisos.py`: el recepcionista no puede cambiar una tarifa ni en la base ni en la API, el gerente no puede insertar, `app_reservas` sin rol no lee ninguna tabla y un huésped que pide la reserva de otro recibe 404.

## 6. Pruebas y resultados

Todas las cifras de esta sección vienen de ejecuciones reales cuyas salidas están en `docs/evidencias/`. Las pruebas se corrieron la noche del 29 de noviembre de 2026 (hora de Bogotá) en PostgreSQL 16 sobre Linux.

| Prueba | Resultado |
|---|---|
| Instalación de los scripts 01 a 06 sobre una base vacía | Sin errores |
| Pytest (`tests/`) | 35 pruebas pasaron, 0 fallaron |
| Colección de Postman con newman | 71 peticiones, 69 aserciones, 0 fallos |
| Scripts SQL de restricciones, procedimientos y triggers | Cada caso inválido es rechazado con su mensaje |
| Rendimiento de RF-06 con 500 habitaciones y 200.000 reservas | 163 ms la función completa, 132 ms su consulta interna (límite de RNF-05: 2 s) |
| Respaldo y restauración (RNF-06) | pg_dump en 0,08 s y pg_restore en 0,20 s; los conteos de reservas, detalles, facturas, historial, políticas y triggers coinciden (46, 51, 31, 107, 8 y 8) |
| Interfaz a 360 px de ancho (RNF-08) | El flujo de reserva se completa en una pantalla con cuatro pasos |

En el plan de ejecución de RF-06 con 200.000 reservas, PostgreSQL usa `Index Only Scan using idx_reserva_habitacion` para buscar las reservas de cada habitación y hace un anti join, así que no recorre la tabla completa de reservas. Ese índice tiene un comentario en `sql/01_create.sql` y un `COMMENT ON INDEX` que explica que existe para esta consulta.

La prueba de rendimiento se ejecuta en una base aparte (`sql/pruebas/rendimiento.sql`) y desactiva los triggers solo durante la carga masiva, para que los 200.000 INSERT no tarden horas; después los vuelve a activar antes de medir. Los navegadores Firefox y Edge de RNF-08 no se pudieron probar en el entorno donde se generaron las capturas, que solo tenía Chromium. Queda pendiente probarlos en el equipo de un integrante.

## 7. Cambios frente a la entrega 2

Se mantuvieron las 11 tablas y los procedimientos de la entrega 2 (`pr_crear_reserva`, `pr_checkin`, `pr_realizar_checkout`, `fn_reporte_ocupacion`), con estas correcciones:

- `fn_reporte_ocupacion` contaba como ocupados los meses de reservas canceladas por un LEFT JOIN que dejaba nulos. Ahora excluye las canceladas.
- La disponibilidad filtraba por la capacidad de cada habitación por separado y excluía las que estaban ocupadas hoy aunque se liberaran antes de las fechas pedidas. Ahora solo excluye las que están en mantenimiento o tienen cruce de fechas, y la capacidad se valida sobre el total de la reserva.
- Una reserva podía quedar sin habitaciones. El trigger diferido de capacidad ahora también lo rechaza.
- Cambiar las fechas o el estado de una reserva con un UPDATE no volvía a validar nada. El nuevo `trg_validar_cambio_reserva` controla las transiciones de estado y los cruces.
- Se agregó `pr_confirmar_reserva`, porque el check-in exige reservas confirmadas y no había forma de confirmarlas.
- El precio de un consumo llegaba en el INSERT y podía no coincidir con el catálogo. Ahora el trigger lo toma del catálogo.
- Se podían registrar pagos de una estadía ya facturada, lo que dejaba la factura con un saldo incorrecto. Ahora `trg_validar_pago` lo impide.
- Los scripts de prueba usaban `CALL f((SELECT ...))`, que PostgreSQL no acepta ("cannot use subquery in CALL argument"). Se reescribieron con bloques DO.
- En `01_create.sql` se agregaron `fecha_cancelacion` con su CHECK, validaciones de correo, tipo de documento, piso y totales de factura, el índice `idx_reserva_huesped` y la tabla `usuarios_app`.
- Los mensajes de error se tradujeron al español y los recursos inexistentes usan `ERRCODE 'no_data_found'` para que la API responda 404 en lugar de 400.

Los datos de `02_datos.sql` se ampliaron a 44 reservas con estadías, consumos, pagos y facturas coherentes entre sí, de forma que haya reservas en todos los estados para la demostración.

## 8. Limitaciones y pendientes

Los scripts de PowerShell (`instalar_bd.ps1`, `iniciar.ps1`, `backup.ps1`, `restore.ps1`) se escribieron para Windows, pero las pruebas de este informe se hicieron en Linux con los comandos equivalentes de psql, pg_dump y pg_restore. Antes de la sustentación hay que ejecutarlos una vez en Windows. También falta probar la interfaz en Firefox y Edge.

Los mensajes de los procedimientos nombran las habitaciones por su ID interno y no por su número (por ejemplo "habitación 4" en lugar de 104). No afecta el funcionamiento, pero se puede mejorar consultando el número dentro del mensaje.

La contraseña de `app_reservas` y los usuarios de demostración están en los scripts porque son datos de prueba para la sustentación. En una instalación real habría que cambiarlos y no versionarlos.
