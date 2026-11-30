# ReservasHoteleras

Sistema de reservas del Hotel Mirador Andino, un hotel ficticio de Bogotá. Lo usan cuatro tipos de usuario: el huésped consulta habitaciones libres y hace o cancela sus propias reservas; el recepcionista registra huéspedes, reservas, check-in, consumos, pagos y check-out; el administrador mantiene el catálogo de tipos, tarifas, habitaciones y servicios; y el gerente consulta los reportes de ocupación, ingresos y cancelaciones.

La lógica de negocio vive en PostgreSQL (restricciones, triggers, procedimientos, vistas y permisos por rol). La API REST en FastAPI llama esos objetos con Psycopg 3 sin ORM, y la interfaz web, hecha en HTML y JavaScript con Bootstrap, usa solo la API.

Proyecto final de Bases de Datos Avanzadas, Universidad Distrital Francisco José de Caldas, docente René Alejandro Lobo Quintero. Entrega: 1 de diciembre de 2026.

## Contenido

- [Tecnologías](#tecnologías)
- [Requerimientos funcionales implementados](#requerimientos-funcionales-implementados)
- [Instalación y configuración (Windows)](#instalación-y-configuración-windows)
- [Usuarios de demostración](#usuarios-de-demostración)
- [Diagrama ER](#diagrama-er)
- [Endpoints principales](#endpoints-principales)
- [Procedimientos, triggers, vistas e índices](#procedimientos-triggers-vistas-e-índices)
- [Pruebas](#pruebas)
- [Estructura del repositorio](#estructura-del-repositorio)
- [Integrantes del grupo](#integrantes-del-grupo)

## Tecnologías

| Capa | Herramienta |
|---|---|
| Base de datos | PostgreSQL 16 o superior (SQL, PL/pgSQL, procedimientos, funciones, triggers, vistas, índices, RLS) |
| API | Python 3.12, FastAPI 0.165, Uvicorn, Psycopg 3 (binario), Pydantic 2, python-dotenv |
| Sesiones y contraseñas | SessionMiddleware de Starlette (cookie firmada) y hashes Argon2 con pwdlib |
| Interfaz | HTML, CSS, JavaScript sin frameworks, Bootstrap 5.3.3 (copiado en `frontend/vendor`, no depende de un CDN), Fetch API |
| Pruebas | Pytest (35 pruebas) y una colección de Postman (71 peticiones) |

No se usa ORM: todas las consultas son SQL escrito a mano con parámetros (`%s`) o con `psycopg.sql.Identifier` para nombres de tabla.

## Requerimientos funcionales implementados

Los 16 requerimientos vienen de la entrega 1 y conservan su numeración.

| RF | Funcionalidad | Dónde se implementa |
|---|---|---|
| RF-01 | Registrar un huésped (lo hace el recepcionista o el mismo huésped al crear su cuenta) | `POST /api/huespedes`, `POST /api/auth/registro`, función `fn_registrar_huesped_usuario` |
| RF-02 | Registrar tipos de habitación con capacidad y tarifa | `POST /api/tipos-habitacion` |
| RF-03 | Registrar habitaciones con número, piso y tipo | `POST /api/habitaciones` |
| RF-04 | Modificar la tarifa por noche de un tipo | `PUT /api/tipos-habitacion/{id}` (solo administrador) |
| RF-05 | Cambiar el estado de una habitación a disponible o mantenimiento | `PUT /api/habitaciones/{id}` y trigger `trg_validar_estado_habitacion` |
| RF-06 | Listar habitaciones disponibles por fechas y personas | `GET /api/disponibilidad`, función `fn_consultar_disponibilidad` |
| RF-07 | Crear una reserva de una o varias habitaciones (caso de uso principal) | `POST /api/reservas`, procedimiento `pr_crear_reserva` en una sola transacción |
| RF-08 | Cancelar una reserva pendiente o confirmada con su motivo | `POST /api/reservas/{id}/cancelar`, procedimiento `pr_cancelar_reserva` |
| RF-09 | Registrar pagos de una reserva | `POST /api/pagos` y trigger `trg_validar_pago` |
| RF-10 | Check-in de una reserva confirmada | `POST /api/reservas/{id}/checkin`, procedimiento `pr_checkin` |
| RF-11 | Registrar servicios adicionales en el catálogo | `POST /api/servicios` |
| RF-12 | Cargar consumos a una estadía | `POST /api/estadias/{id}/consumos` y trigger `trg_validar_consumo` |
| RF-13 | Check-out con factura (noches más consumos menos pagos) | `POST /api/estadias/{id}/checkout`, procedimiento `pr_realizar_checkout` |
| RF-14 | Historial de reservas de un huésped | `GET /api/huespedes/{id}/reservas` (vista `vw_reservas_detalle`) |
| RF-15 | Porcentaje de ocupación por mes y tipo para un año | `GET /api/reportes/ocupacion?anio=2026`, función `fn_reporte_ocupacion` |
| RF-16 | Panel del gerente con ocupación, ingresos por tipo y tasa de cancelación | sección Reportes de la interfaz y `GET /api/reportes/*` |

Además se agregó la confirmación de reservas (`POST /api/reservas/{id}/confirmar`, procedimiento `pr_confirmar_reserva`), porque el check-in de RF-10 exige una reserva confirmada y en la entrega 2 no había forma de pasar de pendiente a confirmada. Las diez preguntas de negocio P1 a P10 se consultan en `GET /api/reportes/preguntas/{1..10}`.

## Instalación y configuración (Windows)

Requisitos: PostgreSQL 16 o superior con `psql` en el PATH (por ejemplo `C:\Program Files\PostgreSQL\16\bin`), Python 3.12 y Git. Todos los comandos se ejecutan en PowerShell desde la carpeta del proyecto.

1. Clonar el repositorio.

   ```powershell
   git clone https://github.com/Johan044/ReservasHoteleras.git
   cd ReservasHoteleras
   ```

2. Crear la base de datos y ejecutar los scripts 01 a 06 en orden. El script pide la contraseña del usuario `postgres`.

   ```powershell
   .\scripts\instalar_bd.ps1
   ```

   Advertencia: `instalar_bd.ps1` borra y vuelve a crear la base que se le indique (por defecto `reservas_hoteleras`). No usarlo sobre una base que tenga datos que se quieran conservar. Si se prefiere hacerlo a mano, o desde pgAdmin, se crea la base vacía y se ejecutan en este orden:

   ```powershell
   createdb -U postgres reservas_hoteleras
   psql -U postgres -d reservas_hoteleras -v ON_ERROR_STOP=1 -f sql\01_create.sql
   psql -U postgres -d reservas_hoteleras -v ON_ERROR_STOP=1 -f sql\02_datos.sql
   psql -U postgres -d reservas_hoteleras -v ON_ERROR_STOP=1 -f sql\03_procedimientos_triggers.sql
   psql -U postgres -d reservas_hoteleras -v ON_ERROR_STOP=1 -f sql\04_vistas_indices.sql
   psql -U postgres -d reservas_hoteleras -v ON_ERROR_STOP=1 -f sql\05_consultas_negocio.sql
   psql -U postgres -d reservas_hoteleras -v ON_ERROR_STOP=1 -f sql\06_roles_permisos.sql
   ```

   El script 06 crea los roles de grupo y el usuario de conexión `app_reservas`, que no es superusuario. Los roles son objetos del servidor, así que si ya existen de una instalación anterior el script los reutiliza.

3. Configurar la conexión. Copiar `.env.example` a `.env` y revisar `DB_NAME`, `DB_PASSWORD` y `SECRET_KEY`. La contraseña de `app_reservas` que trae el ejemplo es solo para desarrollo; para cambiarla se edita en `sql/06_roles_permisos.sql` y en `.env`.

   ```powershell
   Copy-Item .env.example .env
   ```

4. Arrancar la API y la interfaz. El script crea el entorno virtual `.venv`, instala `backend/requirements.txt` y levanta Uvicorn.

   ```powershell
   .\scripts\iniciar.ps1
   ```

   Equivalente manual:

   ```powershell
   python -m venv .venv
   .\.venv\Scripts\Activate.ps1
   pip install -r backend\requirements.txt
   python -m uvicorn backend.main:app --reload --port 8000
   ```

5. Abrir `http://localhost:8000` para la interfaz y `http://localhost:8000/docs` para Swagger.

Si PowerShell no deja ejecutar los scripts, se habilita para la sesión actual con `Set-ExecutionPolicy -Scope Process Bypass`.

### Respaldo y restauración (RNF-06)

`scripts\backup.ps1` hace una copia completa con `pg_dump -Fc` en la carpeta `backups\` y borra las de más de 30 días. En el encabezado del script están los dos comandos para programarlo como tarea diaria de Windows a las 2:00 a. m. `scripts\restore.ps1 -Archivo backups\<archivo>.dump` restaura la copia en una base nueva (`reservas_restaurada`) y compara el número de reservas con la base original.

## Usuarios de demostración

Los crea `sql/02_datos.sql` con contraseñas guardadas como hash Argon2. Son datos de prueba y no credenciales reales.

| Usuario | Contraseña | Rol | Qué puede hacer |
|---|---|---|---|
| recepcion | Recepcion123* | recepcionista | huéspedes, reservas, check-in, consumos, pagos y check-out |
| admin | Admin123* | administrador | catálogo de tipos, tarifas, habitaciones y servicios; ve reportes |
| gerente | Gerente123* | gerente | solo consulta (SELECT) y reportes |
| laura | Huesped123* | huésped (id 1) | ve y cancela solo sus reservas, reserva para sí misma |
| andres | Huesped123* | huésped (id 2) | igual que laura, con sus propios datos |

Cada petición abre una transacción, ejecuta `SET LOCAL ROLE` al rol de PostgreSQL que corresponde al usuario (`rol_huesped`, `rol_recepcionista`, `rol_administrador` o `rol_gerente`) y guarda el usuario y el id del huésped con `set_config(..., true)`. Así los permisos los aplica PostgreSQL con GRANT y REVOKE, y las políticas de fila (RLS) impiden que un huésped lea o modifique reservas de otra persona aunque llame la API directamente.

## Diagrama ER

![Diagrama entidad-relación](docs/diagrama_er.png)

Versión en PDF: [docs/diagrama_er.pdf](docs/diagrama_er.pdf). Modelo en DBML para dbdiagram.io: [docs/modelo_relacional.dbml](docs/modelo_relacional.dbml). El diagrama se generó a partir del catálogo de PostgreSQL después de ejecutar `01_create.sql`, por eso coincide con el script.

Son 11 tablas del dominio (huespedes, tipos_habitacion, habitaciones, reservas, reserva_habitaciones, estadias, servicios_adicionales, consumos, pagos, facturas, historial_estado_reserva) y una tabla técnica, usuarios_app, para el inicio de sesión. La relación N:M entre reservas y habitaciones se resuelve con reserva_habitaciones, que también guarda la tarifa aplicada.

## Endpoints principales

Todas las respuestas de error tienen el formato `{"status", "error", "message", "path"}`. Los códigos SQLSTATE de PostgreSQL se traducen en un solo lugar (`backend/exceptions.py`): RAISE EXCEPTION de una regla de negocio (P0001) da 400, recurso inexistente (P0002) da 404, violación de UNIQUE, FK o CHECK (23xxx) da 409, falta de permisos (42501) da 403 y los errores de validación de Pydantic se devuelven como 400.

| Método | URL | Descripción |
|---|---|---|
| POST | /api/auth/login | Iniciar sesión |
| POST | /api/auth/logout | Cerrar sesión |
| GET | /api/auth/me | Usuario de la sesión |
| POST | /api/auth/registro | Registro de huésped con su cuenta (RF-01) |
| GET, POST | /api/huespedes | Listar y crear huéspedes |
| GET, PUT, DELETE | /api/huespedes/{id} | Consultar, actualizar y eliminar un huésped |
| GET | /api/huespedes/{id}/reservas | Historial de reservas del huésped (RF-14) |
| GET, POST | /api/tipos-habitacion | Listar y crear tipos de habitación |
| GET, PUT, DELETE | /api/tipos-habitacion/{id} | Consultar, actualizar (tarifa, RF-04) y eliminar |
| GET, POST | /api/habitaciones | Listar y crear habitaciones |
| GET, PUT, DELETE | /api/habitaciones/{id} | Consultar, cambiar estado (RF-05) y eliminar |
| GET, POST | /api/servicios | Listar y crear servicios adicionales |
| GET, PUT, DELETE | /api/servicios/{id} | Consultar, actualizar y eliminar un servicio |
| GET, POST | /api/pagos | Listar y registrar pagos (RF-09) |
| GET, PUT, DELETE | /api/pagos/{id} | Consultar, corregir y anular un pago |
| GET | /api/disponibilidad?entrada=&salida=&personas= | Habitaciones disponibles (RF-06) |
| GET | /api/reservas?estado= | Listar reservas desde la vista `vw_reservas_detalle` |
| POST | /api/reservas | Crear reserva con `CALL pr_crear_reserva` (RF-07) |
| GET | /api/reservas/{id} | Detalle de una reserva |
| POST | /api/reservas/{id}/confirmar | Confirmar una reserva pendiente |
| POST | /api/reservas/{id}/cancelar | Cancelar con motivo (RF-08) |
| POST | /api/reservas/{id}/checkin | Check-in, crea la estadía (RF-10) |
| GET | /api/reservas/{id}/historial | Historial de estados que llena el trigger AFTER |
| GET | /api/reservas/{id}/pagos | Pagos de la reserva |
| GET | /api/estadias | Listar estadías (vista `vw_estadias_detalle`) |
| GET | /api/estadias/{id} | Detalle de una estadía |
| GET, POST | /api/estadias/{id}/consumos | Consumos y registro de un consumo (RF-12) |
| POST | /api/estadias/{id}/checkout | Check-out y factura (RF-13) |
| GET | /api/estadias/{id}/factura | Factura de la estadía |
| GET | /api/reportes/ocupacion?anio= | Ocupación mensual por tipo de habitación (RF-15) |
| GET | /api/reportes/ingresos | Ingresos por tipo de habitación (RF-16) |
| GET | /api/reportes/cancelaciones | Tasa de cancelación por tipo (RF-16, P5) |
| GET | /api/reportes/preguntas | Lista de las preguntas P1 a P10 |
| GET | /api/reportes/preguntas/{n} | Resultado de la pregunta n (P7 a P10 usan subconsultas) |
| GET | /api/dashboard | Indicadores de la pantalla de inicio |

Los códigos de éxito son 200 para consultas y actualizaciones, 201 para creaciones y 204 para eliminaciones. La colección `postman/ReservasHoteleras.postman_collection.json` tiene una petición de ejemplo para cada caso, incluidos los errores 400, 403, 404 y 409.

## Procedimientos, triggers, vistas e índices

Todos están comentados en el código SQL con su propósito, cuándo se ejecutan y qué hace cada bloque.

| Objeto | Tipo | Qué hace |
|---|---|---|
| `pr_crear_reserva` | procedimiento | RF-07. Valida fechas, huésped y habitaciones, bloquea las habitaciones con FOR UPDATE en orden de ID, vuelve a revisar cruces y capacidad, e inserta la reserva y sus detalles. Devuelve el id por un parámetro INOUT |
| `pr_confirmar_reserva` | procedimiento | Pasa una reserva de pendiente a confirmada |
| `pr_cancelar_reserva` | procedimiento | RF-08. Cancela con motivo y fecha de cancelación |
| `pr_checkin` | procedimiento | RF-10. Crea la estadía y marca las habitaciones como ocupadas |
| `pr_realizar_checkout` | procedimiento | RF-13. Calcula noches más consumos menos pagos, genera la factura y libera las habitaciones |
| `fn_consultar_disponibilidad` | función | RF-06. Habitaciones libres para unas fechas, con el valor de la estadía |
| `fn_reporte_ocupacion` | función | RF-15. Ocupación por mes y tipo de habitación |
| `trg_validar_asignacion` | trigger BEFORE | Rechaza habitaciones en mantenimiento o con fechas cruzadas (RN-15, RN-19) |
| `trg_validar_cambio_reserva` | trigger BEFORE | Solo permite transiciones de estado válidas y revisa cruces si cambian las fechas |
| `trg_capacidad_detalle`, `trg_capacidad_cabecera` | constraint triggers diferidos | Revisan al hacer COMMIT que la capacidad alcance para las personas y que la reserva tenga habitaciones (RN-16) |
| `trg_validar_consumo` | trigger BEFORE | Rechaza consumos de estadías cerradas y toma el precio del catálogo (RN-17) |
| `trg_validar_pago` | trigger BEFORE | Rechaza pagos de reservas canceladas o ya facturadas |
| `trg_validar_estado_habitacion` | trigger BEFORE | Impide pasar a mantenimiento una habitación ocupada |
| `trg_historial_reserva` | trigger AFTER | Escribe en historial_estado_reserva cada cambio de estado con fecha, usuario y estados (RN-18, RNF-07) |
| `vw_reservas_detalle` | vista | Une reservas, huéspedes, habitaciones y tipos; la usa `GET /api/reservas` |
| `vw_estadias_detalle` | vista | Estadías con consumos, pagos y saldo calculados con subconsultas escalares |
| `vw_p01` a `vw_p10` | vistas | Preguntas de negocio; P7 usa NOT EXISTS, P8 una subconsulta en HAVING y P9 y P10 subconsultas correlacionadas |
| `idx_reserva_habitacion`, `idx_reserva_fechas`, `idx_reserva_huesped`, `idx_pago_reserva`, `idx_consumo_estadia` | índices | Cada uno tiene COMMENT ON INDEX con la consulta que lo usa |

## Pruebas

Las pruebas automáticas crean una base aparte (`reservas_test`) con un superusuario y ejecutan la API contra ella, así que no tocan la base de trabajo.

```powershell
.\.venv\Scripts\Activate.ps1
$env:TEST_PG_PASSWORD = "<contraseña de postgres>"
python -m pytest -v
```

Resultado de la última ejecución: 35 pruebas pasaron (`docs/evidencias/salida_pytest.txt`). Hay pruebas de CRUD y códigos HTTP, del flujo completo de reserva, de rollback después de una escritura, de concurrencia con dos conexiones sobre la misma habitación, del trigger diferido que falla en el COMMIT y de permisos por rol y RLS.

Los scripts de `sql/pruebas/` se ejecutan en pgAdmin o psql y sus salidas reales están en `docs/evidencias/`:

| Script | Qué demuestra |
|---|---|
| restricciones.sql | CHECK, UNIQUE y FK rechazando datos inválidos |
| procedimientos.sql | Los procedimientos con casos correctos y con errores |
| triggers.sql | Cada trigger rechazando su caso y el historial del trigger AFTER |
| rollback_preparacion.sql, rollback_verificacion.sql, rollback_limpieza.sql | Reserva que falla a mitad de camino sin dejar filas (sección 4.4 del informe) |
| concurrencia_sesion_a.sql, concurrencia_sesion_b.sql | Dos sesiones reservando la misma habitación: la segunda espera y es rechazada |
| rendimiento.sql | Base aparte con 500 habitaciones y 200.000 reservas; EXPLAIN ANALYZE de RF-06 |

En la prueba de rendimiento la función de disponibilidad respondió en 163 ms y su consulta interna en 132 ms, por debajo de los 2 segundos de RNF-05. La colección de Postman se ejecutó con newman: 71 peticiones y 69 aserciones sin fallos (`docs/evidencias/salida_postman_newman.txt`).

## Estructura del repositorio

```
ReservasHoteleras/
  README.md
  .env.example
  backend/
    main.py, config.py, database.py, exceptions.py, requirements.txt
    routers/      un archivo por recurso (huespedes, reservas, estadias, reportes, auth...)
    schemas/      modelos Pydantic de entrada
    services/     SQL de cada operación y autenticación
  frontend/
    index.html, login.html, css/, js/, vendor/ (Bootstrap)
  sql/
    01_create.sql  02_datos.sql  03_procedimientos_triggers.sql
    04_vistas_indices.sql  05_consultas_negocio.sql  06_roles_permisos.sql
    pruebas/       scripts de prueba para pgAdmin o psql
  tests/           pruebas Pytest (CRUD, reservas, transacciones, permisos)
  postman/         colección de Postman
  scripts/         instalar_bd.ps1, iniciar.ps1, backup.ps1, restore.ps1
  docs/
    informe_final.md, matriz_cumplimiento.md, guia_sustentacion.md, plan_commits.md
    diagrama_er.png, diagrama_er.pdf, modelo_relacional.dbml
    evidencias/    salidas de pruebas y capturas de la interfaz
    fuentes/       documentos y scripts de las entregas anteriores
```

## Integrantes del grupo

| Integrante | Código | Rol propuesto |
|---|---|---|
| Juan David Pulido Rodríguez | 20202020063 | Por confirmar |
| Nicolás David Murillo Guerrero | 20202020080 | Por confirmar |
| Johan Sebastián Gutiérrez Pérez | 20211020098 | Por confirmar |

El equipo debe confirmar la distribución de responsabilidades antes de la entrega. Una propuesta, para discutir, está en [docs/plan_commits.md](docs/plan_commits.md): una persona a cargo de la base de datos (scripts 01 a 06 y pruebas SQL), otra de la interfaz y de las pruebas en Windows y en navegadores, y otra de la API, las pruebas Pytest y la documentación. Todos deben poder explicar el proyecto completo, porque en la sustentación las preguntas son individuales.
