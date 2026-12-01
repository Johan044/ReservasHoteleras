# Guía de sustentación

La sustentación dura 15 minutos: 7 de demostración desde la interfaz y 8 de preguntas del docente a cualquier integrante. Lo que pide el enunciado para la demostración es el CRUD, el caso de uso principal con éxito y el mismo caso fallando a mitad de camino, mostrando en pgAdmin que no quedó nada a medias.

## Preparación (antes de entrar)

1. Reinstalar la base para empezar con los datos limpios: `.\scripts\instalar_bd.ps1`. Así la reserva que se cree en la demostración será la 45 y la del rollback la 46.
2. Arrancar la aplicación con `.\scripts\iniciar.ps1` y abrir `http://localhost:8000` en una ventana y pgAdmin en otra, con la base `reservas_hoteleras` conectada como `postgres`.
3. Dejar abiertos en pgAdmin tres Query Tool con `sql/pruebas/rollback_preparacion.sql`, `rollback_verificacion.sql` y `rollback_limpieza.sql`.
4. Tener a mano las contraseñas de demostración: recepcion / Recepcion123*, laura / Huesped123*, gerente / Gerente123*.
5. Probar una vez el recorrido completo. Si se ensayó antes, volver a ejecutar el paso 1, porque los ID de reserva cambian.

Nota: las fechas de entrada en el pasado se rechazan. Para la demostración conviene usar fechas de 2027, que no tienen reservas en los datos de prueba salvo la 43 (enero de 2027, habitación 112).

## Demostración (7 minutos)

| Tiempo | Quién | Qué se hace | Qué se dice |
|---|---|---|---|
| 0:00 a 0:45 | Integrante 1 | Iniciar sesión como `recepcion`. Mostrar la pantalla de inicio con los indicadores | La API se conecta como `app_reservas`, que no es superusuario, y en cada petición cambia al rol del usuario con SET LOCAL ROLE |
| 0:45 a 2:00 | Integrante 1 | CRUD en Huéspedes: crear uno nuevo (201), editar su teléfono (200), eliminarlo (204). Luego intentar eliminar a Laura Gómez, que tiene reservas | El borrado de Laura responde 409 porque la FK tiene ON DELETE RESTRICT; el mensaje viene de PostgreSQL traducido en `backend/exceptions.py` |
| 2:00 a 3:30 | Integrante 2 | Nueva reserva: huésped 5, del 10 al 12 de febrero de 2027, 3 personas. Consultar disponibilidad, elegir dos habitaciones, crear. Mostrar la reserva 45 en el listado y confirmarla; abrir su historial | La reserva es una sola transacción con CALL pr_crear_reserva. El historial lo escribe el trigger AFTER trg_historial_reserva |
| 3:30 a 4:15 | Integrante 2 | Intentar otra reserva con una habitación de la reserva 45 en fechas que se cruzan: sale el error 400. Intentar 5 personas en una habitación sencilla: error de capacidad | Los dos mensajes son RAISE EXCEPTION del procedimiento y la interfaz muestra el texto que devuelve la API |
| 4:15 a 6:15 | Integrante 3 | En pgAdmin ejecutar `rollback_preparacion.sql` y anotar los conteos (45 reservas). En la interfaz crear una reserva del 20 al 22 de febrero de 2027 con las habitaciones 301 y 304. Leer el mensaje. Volver a pgAdmin y ejecutar `rollback_verificacion.sql` cambiando 46 por el número del mensaje. Al final ejecutar `rollback_limpieza.sql` | El trigger de prueba rechaza la 304 cuando ya estaban insertadas la cabecera y la 301, y el mensaje lo dice. Los conteos siguen iguales y la reserva del mensaje no existe: el ROLLBACK deshizo todo |
| 6:15 a 7:00 | Integrante 3 | Cerrar sesión, entrar como `laura`: solo ve sus reservas. Opcional: entrar como `gerente` y abrir el reporte de ocupación | Las políticas de fila (RLS) de PostgreSQL filtran por el huésped de la sesión, no la interfaz |

Si sobra tiempo, la prueba de concurrencia se muestra con dos Query Tool: `concurrencia_sesion_a.sql` sin el COMMIT, luego `concurrencia_sesion_b.sql` (queda esperando), luego el COMMIT de A (B falla con el mensaje de cruce).

## Preguntas probables y dónde está la respuesta

Cada integrante debe poder responder cualquiera de estas, no solo las de su parte.

**¿Por qué un procedimiento con CALL y no la transacción en Python?**
La regla queda en un solo lugar y se ejecuta igual desde la API, pgAdmin o las pruebas. Todo pasa en el servidor en una sola llamada, así que las habitaciones están bloqueadas el menor tiempo posible. La API solo abre la transacción porque antes necesita ejecutar SET LOCAL ROLE en la misma transacción. Informe, sección 4.1; `backend/services/reservas.py`, función `crear_reserva`.

**¿Qué filas se bloquean?**
Las filas de `habitaciones` de la reserva, con FOR UPDATE, en orden ascendente de ID para evitar deadlocks. No se bloquea la tabla `reservas`. Función `fn_bloquear_habitacion` y bloque 3 de `pr_crear_reserva` en `sql/03_procedimientos_triggers.sql`.

**¿Qué pasaría en REPEATABLE READ?**
La foto de la transacción es anterior al bloqueo, así que la segunda sesión no vería la reserva de la primera y habría sobreventa. Por eso el procedimiento revisa `current_setting('transaction_isolation')` y rechaza otros niveles. Informe, sección 4.3.

**¿Cuándo corren los triggers de capacidad y por qué son diferidos?**
Son CONSTRAINT TRIGGER DEFERRABLE INITIALLY DEFERRED: corren en el COMMIT. La capacidad depende de la cabecera y de todas sus habitaciones, que se insertan en sentencias distintas, así que solo se puede revisar cuando la reserva está completa. Prueba `test_trigger_diferido_falla_en_commit`.

**¿Cómo llega el mensaje del RAISE EXCEPTION a la interfaz?**
Psycopg lanza una excepción con el SQLSTATE y el mensaje. El manejador de `backend/exceptions.py` convierte P0001 en 400, 23xxx en 409, P0002 en 404 y 42501 en 403, y devuelve `{status, error, message, path}`. `frontend/js/api.js` muestra "HTTP código: mensaje".

**¿Dónde están la subconsulta y la vista?**
Las preguntas P7 (NOT EXISTS), P8 (subconsulta en HAVING), P9 y P10 (correlacionadas) en `sql/05_consultas_negocio.sql`, expuestas en `GET /api/reportes/preguntas/{n}`. La vista `vw_reservas_detalle` en `sql/04_vistas_indices.sql` la usa `GET /api/reservas`.

**¿Para qué sirve cada índice?**
`idx_reserva_habitacion` acelera la búsqueda de reservas por habitación, que es el corazón de la revisión de cruces y de la disponibilidad; en la prueba de 200.000 reservas aparece como Index Only Scan. `idx_reserva_fechas` es parcial (sin canceladas) y sirve a los reportes por fechas. Los comentarios están en `sql/01_create.sql`.

**¿Cómo se impide que un huésped vea reservas ajenas?**
Con RLS: las políticas `pol_huesped` comparan `id_huesped` con `fn_huesped_actual()`, que lee `app.id_huesped` fijado por la API con `set_config(..., true)`. Aunque alguien llame la API a mano con otro ID, PostgreSQL no devuelve la fila y la API responde 404. `sql/06_roles_permisos.sql`.

**¿Por qué algunas funciones son SECURITY DEFINER?**
La revisión de cruces tiene que ver reservas de otros huéspedes, que el huésped no puede leer por RLS. Esas funciones corren con los permisos de su dueño y tienen `search_path` fijo para que no se pueda suplantar una tabla con otra del mismo nombre. Los procedimientos de casos de uso son SECURITY INVOKER.

**¿Qué cambió frente a la entrega 2?**
Informe, sección 7. Lo principal: se corrigió `fn_reporte_ocupacion`, la disponibilidad ya no excluye habitaciones por capacidad individual, se agregaron `pr_confirmar_reserva` y `trg_validar_cambio_reserva`, y los pagos de estadías facturadas se rechazan.

**¿Cómo se hace el respaldo?**
`scripts/backup.ps1` con `pg_dump -Fc`, programado como tarea diaria de Windows, borra las copias de más de 30 días. `scripts/restore.ps1` restaura en otra base y compara el número de reservas.

## Reparto sugerido

La tabla anterior usa "Integrante 1, 2 y 3" a propósito. El grupo decide quién presenta cada parte según lo que aportó cada uno (tabla de integrantes del README). Lo razonable es que cada uno presente la parte que construyó y que todos repasen las preguntas.
