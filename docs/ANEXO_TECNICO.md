# Anexo técnico — TutoPar

Complementa [DOCUMENTACION_FINAL.md](DOCUMENTACION_FINAL.md). Describe lo que existe en el código al 10 de diciembre de 2026.

## A. Reglas de Firestore (`firestore.login.rules`)

| Documento | Lectura | Escritura |
|---|---|---|
| `admins/{uid}` | `get` solo del titular | Ninguna (se crea desde la consola de Firebase) |
| `catalogos/materias` | `get` público | Admin: crear/actualizar con solo `nombres` y `revisionPerfiles`. Tutor: solo incrementar `revisionPerfiles` en 1. |
| `usuarios/{uid}` | `get`: titular o admin. `list`: admin | Crear: el titular (alumno, o tutor si crea su perfil en la misma operación, con su correo de Auth) o un admin sobre cuentas ajenas que no sean admin. Campos permitidos: `id`, `nombre`, `correo`, `rol`. Actualizar: solo admin, solo `nombre` y `activo`; no puede desactivar a un tutor sin borrar su perfil. |
| `tutores/{uid}` | Cualquier usuario autenticado con cuenta vigente (o admin) | Crear: titular o admin; `materias` y `horariosDisponibles` no vacíos, materias del catálogo, `foto` vacía; si no es admin, `calificacion = 0` y `descripcion = ''`. Actualizar (admin): `nombre`, `materias`, `horariosDisponibles`, `calificacion` (0–5), `descripcion`. Actualizar (titular vigente): `materias`, `horariosDisponibles`, `descripcion`, `foto` (texto de máximo 700000 caracteres). Borrar: admin, solo si el `usuarios/{uid}` quedó `activo == false`. Toda escritura debe avanzar `revisionPerfiles` en 1. |
| `solicitudes/{id}` | Alumno dueño, tutor destinatario o admin | Crear: usuario vigente con `idAlumno` propio, `estado = 'pendiente'`, tutor existente y solo los 10 campos del modelo. Actualizar (tutor destinatario): de `pendiente` a `aceptada` o `rechazada`, solo `estado`. Actualizar (alumno dueño): de `pendiente` a `cancelada`, solo `estado`. Borrar: admin. |

Los cambios de cancelación y de "solo desde `pendiente`" están en el archivo local sin commit;
deben publicarse con `firebase deploy` (apartado 6 del documento principal).
`tool/verificar_reglas.mjs` y `tool/seed_demo.mjs` son scripts de apoyo (requieren sesión de Firebase CLI); no forman parte de la app.

## B. Modos de arranque

| Entrada | Comportamiento |
|---|---|
| `lib/main.dart` (también `main_firebase.dart`) | Si `DefaultFirebaseOptions.currentPlatform` existe (web y Android): Firebase Auth + Firestore. Si devuelve `null`: modo demostración con repositorios mock. |
| `lib/main_demo.dart` | Siempre mock. Solo desarrollo; no persiste datos. |

## C. Pruebas (`test/`)

`administracion_test`, `autenticacion_test`, `avatar_tutor_test`, `catalogo_tutores_test`,
`entrada_local_test`, `flujo_visual_test`, `foto_data_uri_test`, `mi_perfil_tutor_test`,
`modelo_tutor_test`, `pantalla_materias_test`, `perfil_remoto_test`, `registro_directorio_test`,
`responsive_tutores_test`, `seleccion_tutor` y `widget_test`: 50 pruebas, todas pasan. Ninguna se conecta a Firebase real.

## D. Registro de pendientes de documentación

**Marcadores `[COMPLETAR]`:** nombres completos de los tres integrantes; grupo; parte del código de
cada integrante; confirmación de la funcionalidad complementaria; razón real de usar data URI en
lugar de Storage; entrega de `lib/firebase_options.dart`; ID del proyecto Firebase; instalación del
APK en un dispositivo real; capturas listadas en el apartado 7.2.

**Contradicciones corregidas (manda el código):**
- README anterior: "solicitudes en memoria", "sin Firebase", tres estados, filtro por horario, 26 pruebas, siete pantallas. Real: Firestore, cuatro estados, sin filtro de día en la interfaz, 50 pruebas, además "Mi perfil" y "Materias".
- `AGENTS.md` y `ESTADO_PROYECTO.md` (no versionados): siguen describiendo la Etapa 1 con 26 pruebas y sin Firebase.
- Comentario en `modeloTutor.dart` y plan de Erick: mencionan Firebase Storage; el código guarda un data URI en Firestore.
- Plan de Erick asigna a Elihu el núcleo Firebase y a Heidi las solicitudes; esta documentación usa los roles indicados por el equipo (Arquitectura y Git / Coordinación y documentación / UI/UX).
- Estado del repositorio: merge sin terminar (`pantallaDetalleTutor.dart`) y reglas sin commit.
