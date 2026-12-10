# TutoPar — Documentación final

Proyecto final · Desarrollo de Aplicaciones Móviles con Flutter
Fecha de esta versión: 10 de diciembre de 2026 (rama `feature/tutores-ui`).

---

## 1. Identificación

| Dato | Valor |
|---|---|
| Proyecto | TutoPar (paquete `app_tutorias`, versión `1.0.0+1`) |
| Docente | Mtro. Mario Alberto Gea Pérez |
| Grupo | [COMPLETAR: grupo] |

| Integrante | Rol |
|---|---|
| [COMPLETAR: nombre completo] (**Elihu**) | Arquitectura y Git |
| [COMPLETAR: nombre completo] (**Heidi**) | Coordinación y documentación |
| [COMPLETAR: nombre completo] (**Erick "ERI"**) | UI/UX |

[COMPLETAR: parte del código que desarrolló cada integrante, para la exposición].

---

## 2. Descripción

**Problema.** El rezago académico: estudiantes que se atrasan en materias concretas y no
encuentran apoyo cercano. Se alinea con el **ODS 4 (Educación de calidad)** de la Agenda 2030.

**Objetivo.** Conectar a estudiantes que necesitan apoyo con compañeros que pueden darlo,
y que la solicitud, su respuesta y el perfil del tutor queden guardados en la nube.

**Usuarios.**

| Rol | Qué hace |
|---|---|
| Alumno | Busca tutores, consulta su perfil, envía solicitudes y las cancela si siguen pendientes. |
| Tutor | Recibe solicitudes y las acepta o rechaza; mantiene su perfil (materias, horarios, descripción y foto). |
| Administrador | Gestiona cuentas de alumnos y tutores y el catálogo de materias. |

---

## 3. Funcionalidades

### 3.1 Funciones terminadas por rol

**Todos:** registro (alumno o tutor), inicio de sesión con Firebase Authentication, restauración
de la sesión al abrir la app, cierre de sesión y rutas protegidas por rol.

**Alumno**
- Catálogo de tutores con búsqueda por nombre o materia y filtros (cuatro materias fijas y calificación 4.8+).
- Detalle del tutor (foto, materias, horarios, descripción, calificación).
- Solicitud de tutoría con validaciones: materia, horario y mensaje (de 10 a 300 caracteres).
- Panel "Mis solicitudes" con filtro por estado.
- **Cancelar** una solicitud pendiente (con confirmación) → estado `cancelada`.
- Botón **Actualizar** en el panel de solicitudes.

**Tutor**
- Panel "Solicitudes recibidas" con filtro por estado, botón **Actualizar**, aceptar y rechazar.
- **Mi perfil**: edita materias (del catálogo), horarios, descripción y foto.

**Administrador**
- Directorio de cuentas con total y alta, edición y baja de alumnos y tutores (incluido el perfil del tutor y su calificación de 0 a 5).
- Envío de enlace para restablecer contraseña.
- Catálogo de materias: agregar, renombrar y eliminar.

### 3.2 Flujo principal

1. El alumno abre la app e inicia sesión (o se registra).
2. En el catálogo busca o filtra y abre el perfil de un tutor.
3. Pulsa "Solicitar tutoría", elige materia y horario, escribe el mensaje y envía.
4. La solicitud queda en Firestore como `pendiente` y aparece en "Mis solicitudes".
5. El tutor inicia sesión, abre "Solicitudes recibidas" (pulsa Actualizar si hace falta) y acepta o rechaza.
6. El alumno actualiza su panel y ve el nuevo estado. Mientras estuvo pendiente pudo cancelarla.

### 3.3 Funcionalidad complementaria

**"Mi perfil" del tutor con foto de perfil** (`pantallaMiPerfilTutor.dart`, `repositorioFotos.dart`):
el tutor elige una foto de galería o cámara, se comprime y se refleja en el catálogo y el
detalle. [COMPLETAR: confirmar con el equipo que esta es la funcionalidad complementaria declarada].

Mejoras recientes: cancelación de solicitudes por el alumno (solo si está pendiente) y botón
"Actualizar" en el panel de solicitudes.

### 3.4 Funciones pendientes y limitaciones

- **Modo demostración (mock):** cuando la plataforma no tiene opciones de Firebase, la app usa
  repositorios en memoria. Es solo para desarrollo: no persiste ni aplica reglas de seguridad.
- **"Rechazar" una solicitud ya aceptada:** la interfaz del tutor muestra el botón, pero las
  reglas solo permiten responder solicitudes `pendiente`. En Firebase esa acción falla con un aviso de error.
- **Reglas con cambios sin publicar:** el archivo local `firestore.login.rules` incluye la
  cancelación del alumno y la condición `pendiente` del tutor; hay que publicarlas (apartado 6).
- **Sin calificaciones de alumnos:** la calificación del tutor solo la edita el administrador; no hay reseñas.
- **Sin notificaciones, chat ni videollamada.** El alumno ve cambios al pulsar "Actualizar" (no hay actualización en tiempo real de solicitudes).
- **Filtros del catálogo:** las materias de los chips son cuatro fijas. El filtro por día existe en el provider, pero la interfaz no lo expone.
- **Baja de cuentas:** en Firebase "Borrar" solo retira el acceso (`activo=false`) y elimina el perfil de tutor; no borra la cuenta de Authentication.
- **Sin interfaz para borrar solicitudes** (las reglas lo permiten solo al administrador).
- **Requiere internet** en modo Firebase. Sin conexión no se puede iniciar sesión ni cargar datos.
- **APK:** se verificó la compilación del APK debug. [COMPLETAR: confirmar instalación y apertura en un dispositivo Android real]. El `applicationId` sigue siendo `com.example.app_tutorias` y el build release usa la firma de depuración.
- **Sin CI** ni pruebas contra Firebase real (las pruebas usan repositorios falsos o en memoria).

---

## 4. Tecnologías

| Tecnología | Versión (`pubspec.yaml` / `pubspec.lock`) | Uso |
|---|---|---|
| Dart SDK | `^3.12.1` (probado con Dart 3.13.2) | Lenguaje |
| Flutter | probado con 3.47.2 | Interfaz Material, pruebas de widgets |
| `provider` | `^6.1.2` (6.1.5+1) | Estado compartido: sesión, tutores, solicitudes |
| `firebase_core` | `^5.2.0` (5.2.0) | Inicialización de Firebase |
| `firebase_auth` | `^7.1.0` (7.1.0) | Registro, inicio y cierre de sesión, restablecer contraseña |
| `cloud_firestore` | `^7.2.0` (7.2.0) | Base de datos: usuarios, tutores, solicitudes, materias |
| `image_picker` | `^1.2.4` (1.2.4) | Galería o cámara para la foto de perfil |
| `cupertino_icons` | `^1.0.8` | Iconos |
| `flutter_lints` (dev) | `^6.0.0` | Análisis estático |
| Fuentes | Poppins (títulos) e Inter (texto), incluidas en `assets/fonts/` | Identidad visual |

Assets: `assets/images/logoTutopar.png` y tres fotos de demostración en `assets/images/tutores/`.
Permisos Android: `INTERNET`. `firebase_storage` **no** se usa.

---

## 5. Datos y arquitectura

### 5.1 Colecciones de Firestore

| Colección / documento | Campos | Notas |
|---|---|---|
| `usuarios/{uid}` | `id`, `nombre`, `correo`, `rol` (`alumno` o `tutor`), `activo` (opcional, `false` = acceso retirado) | `uid` es el de Firebase Auth. |
| `tutores/{uid}` | `id`, `nombre`, `materias[]`, `calificacion` (0–5), `horariosDisponibles[]` (ej. `Lunes 08:00 - 10:00`), `descripcion`, `foto` | Mismo `uid` que `usuarios`. |
| `solicitudes/{id}` | `id`, `idAlumno`, `idTutor`, `nombreAlumno`, `nombreTutor`, `materia`, `horario`, `mensaje`, `estado`, `fecha` (texto ISO 8601) | Id generado por Firestore. |
| `catalogos/materias` | `nombres[]`, `revisionPerfiles` (contador entero) | Documento único. |
| `admins/{uid}` | `nombre` (opcional) | Solo existe para administradores; se crea a mano en la consola. |

**Relaciones:** `usuarios/{uid}` ↔ `tutores/{uid}` (mismo uid, 1 a 1 para tutores);
`solicitudes.idAlumno` y `solicitudes.idTutor` apuntan a esos uid; `tutores.materias` solo
puede contener nombres de `catalogos/materias`; `admins/{uid}` marca al administrador.
`revisionPerfiles` se incrementa en cada cambio de perfiles para validar los cambios de materias.

### 5.2 Reglas de seguridad por rol (`firestore.login.rules`)

| Rol | Puede |
|---|---|
| Sin sesión | Solo leer `catalogos/materias` (necesario para registrarse como tutor). |
| Alumno | Leer su `usuarios/{uid}`; leer `tutores`; crear solicitudes propias (`pendiente`); leer sus solicitudes; cancelar las suyas pendientes. |
| Tutor | Lo anterior de lectura; crear su perfil al registrarse; editar solo `materias`, `horariosDisponibles`, `descripcion` y `foto` (≤ 700000 caracteres); leer y responder solicitudes dirigidas a él. |
| Administrador (existe `admins/{uid}`) | Listar `usuarios`; crear, editar nombre y retirar cuentas de alumno/tutor (no de otros administradores ni la propia); gestionar `tutores` y `catalogos/materias`; leer y borrar solicitudes. |

La cuenta solo se considera vigente si `activo` no es `false`. Detalle completo en el [anexo técnico](ANEXO_TECNICO.md).

### 5.3 Estados de solicitud y transiciones

| Transición | Quién | Permitido por reglas |
|---|---|---|
| (nueva) → `pendiente` | Alumno | Sí (solo con `idAlumno` propio) |
| `pendiente` → `aceptada` | Tutor destinatario | Sí |
| `pendiente` → `rechazada` | Tutor destinatario | Sí |
| `pendiente` → `cancelada` | Alumno que la creó | Sí |
| `aceptada` → `rechazada` | Tutor (botón en la interfaz) | **No** (ver limitaciones) |
| Cualquier otra desde estado final | — | No |

### 5.4 Estructura de carpetas

```text
lib/
├── main.dart                 # Arranque: Firebase si hay opciones; si no, modo demostración
├── main_firebase.dart        # Alias de main.dart
├── main_demo.dart            # Fuerza repositorios mock (solo desarrollo)
├── firebase_options.dart     # NO versionado (.gitignore)
├── core/                     # routes (rutas y permisos), theme, utils, widgets reutilizables
├── features/                 # admin, auth, solicitudes, tutores (pantallas)
├── models/                   # Usuario (+Rol), Tutor, Solicitud (+EstadoSolicitud)
├── providers/                # SesionProvider, TutoresProvider, SolicitudesProvider
└── repositories/             # contratos + implementaciones Firebase y mock
```

### 5.5 Patrón Provider y repositorios

Las pantallas leen el estado con `context.watch` y lanzan acciones con `context.read`. Los tres
`ChangeNotifier` (`SesionProvider`, `TutoresProvider`, `SolicitudesProvider`) reciben un
repositorio por constructor; `SolicitudesProvider` se sincroniza con la sesión mediante
`ChangeNotifierProxyProvider`. Las rutas nombradas y la protección por rol están en `rutasAplicacion.dart`.

| Contrato | Implementación Firebase | Implementación mock |
|---|---|---|
| `AuthRepository` (+ `SesionPersistente`, `RegistroConPerfil`, `GestionCuentasRemotas`) | `FirebaseAuthRepository` | `MockAuthRepository` |
| `TutoresRepository` | `FirebaseTutoresRepository` | `MockTutoresRepository` |
| `SolicitudesRepository` | `FirestoreSolicitudesRepository` | `MockSolicitudesRepository` |
| `CatalogoMaterias` | `CatalogoMateriasFirebase` | `CatalogoMateriasLocal` |
| `RepositorioFotos` | `RepositorioFotosDispositivo` (también usado en Firebase) | falso en pruebas |

### 5.6 Recursos multimedia

Las fotos de perfil **no** usan Firebase Storage. `RepositorioFotosDispositivo` pide la imagen
con `image_picker` (máximo 640 × 640 px, calidad 70), rechaza archivos originales de más de
5 MB o ya comprimidos de más de 500 KiB, y la guarda como **data URI base64** en el campo
`foto` de `tutores/{uid}`. `AvatarTutor` la decodifica y, si falla o no hay foto, muestra las iniciales.

**Límites reales:** app: 5 MB (original) y 500 KiB (comprimida); reglas: `foto.size() <= 700000`
caracteres (500 KiB en base64 ≈ 683 000, por lo que cabe); Firestore limita cada documento a 1 MiB.

**Justificación.** Con el límite de 500 KiB la foto cabe en el propio documento del tutor, se lee
junto con el catálogo en una sola consulta y no requiere un servicio ni reglas adicionales. El
código indica que así la foto funciona "aunque el proyecto no tenga Firebase Storage habilitado".
[COMPLETAR: razón real de la decisión según el equipo (por ejemplo, plan o facturación de Storage)].

---

## 6. Instalación y uso

**Requisitos:** Flutter (probado con 3.47.2 / Dart 3.13.2), Android SDK, un dispositivo o emulador
Android, un proyecto Firebase con Authentication (correo y contraseña) y Firestore, y el archivo
`lib/firebase_options.dart`. Para publicar reglas: Firebase CLI.

```powershell
flutter pub get          # dependencias
flutter run              # ejecutar en el dispositivo conectado o emulador
flutter analyze          # análisis estático
flutter test             # pruebas
```

**`lib/firebase_options.dart`.** No está en el repositorio. Debe definir
`DefaultFirebaseOptions.currentPlatform` (web y Android). [COMPLETAR: cómo se entrega el archivo]. Alternativa
(no probada aquí): generarlo con `flutterfire configure` para tu proyecto Firebase.

**Generar e instalar el APK**

```powershell
flutter build apk --debug      # salida: build\app\outputs\flutter-apk\app-debug.apk
adb install -r build\app\outputs\flutter-apk\app-debug.apk
```

También se puede copiar el `.apk` al teléfono y abrirlo (hay que permitir "instalar apps
desconocidas"). `flutter build apk` (release) genera `app-release.apk` en la misma carpeta, firmado con la
clave de depuración; no se verificó en esta entrega.

**Crear la cuenta de administrador** (no se puede registrar desde la app)

1. En Firebase Console → Authentication → Users, crea un usuario con correo y contraseña propios (ficticios) y copia su **UID**.
2. En Firestore, crea el documento `admins/{UID}` (el id del documento es el UID) con el campo `nombre` (texto, opcional).
3. Inicia sesión en la app con ese correo. En el panel entra a "Gestionar materias" y crea las materias **antes** de registrar tutores: un tutor solo puede elegir materias del catálogo.

**Publicar las reglas de Firestore**

```powershell
firebase login
firebase use <ID_DEL_PROYECTO>
firebase deploy --only firestore:rules --config firebase.login.json
```

`firebase.json` está en `.gitignore`; `firebase.login.json` (versionado) apunta a `firestore.login.rules`.
[COMPLETAR: ID del proyecto Firebase; aparece en `tool/*.mjs`].

**Sin internet.** En modo Firebase la app necesita conexión (inicio de sesión, catálogo y solicitudes
se consultan al servidor). Para una demostración sin red usa el modo mock, **solo de desarrollo**:
`flutter run -t lib/main_demo.dart` (o `flutter build apk --debug -t lib/main_demo.dart`; esta
variante no se compiló en esta entrega). En ese modo los datos de ejemplo están en memoria y se pierden al cerrar la app.
Antes de la exposición verifica la conexión y prepara datos de prueba en Firebase.

---

## 7. Evidencias

### 7.1 Análisis y pruebas (ejecutados el 10 de diciembre de 2026)

```text
> flutter analyze
Analyzing App_Tutorias...
No issues found! (ran in 42.7s)

> flutter test
00:15 +50: All tests passed!

> flutter build apk --debug
Running Gradle task 'assembleDebug'...                             90.6s
√ Built build\app\outputs\flutter-apk\app-debug.apk
```

50 pruebas en 15 archivos de `test/`: autenticación y roles, catálogo y filtros, flujos visuales
(solicitud, aceptar, cancelar), administración, materias, "Mi perfil", foto (data URI), avatar,
perfil remoto, registro y diseño adaptable (320 px y pantallas grandes). Las pruebas no usan
Firebase real. Estado del repositorio al medir: commit `c142d10` más cambios locales sin commitear.

### 7.2 Capturas necesarias

Guárdalas en `docs/capturas/` con estos nombres (las seis capturas existentes `01-…` a `06-…` son de la versión mock anterior; conviene reemplazarlas).

**Todos**
![Pantalla de bienvenida](docs/capturas/01_bienvenida.png)
![Inicio de sesión](docs/capturas/02_inicio_sesion.png)
![Registro de tutor con materias y horarios](docs/capturas/03_registro_tutor.png)

**Alumno**
![Catálogo de tutores](docs/capturas/04_alumno_catalogo.png)
![Catálogo con búsqueda y filtros](docs/capturas/05_alumno_filtros.png)
![Detalle del tutor](docs/capturas/06_alumno_detalle_tutor.png)
![Formulario de solicitud con validaciones](docs/capturas/07_alumno_solicitud_validacion.png)
![Mis solicitudes (pendiente)](docs/capturas/08_alumno_mis_solicitudes.png)
![Confirmación para cancelar](docs/capturas/09_alumno_cancelar_confirmacion.png)
![Solicitud cancelada](docs/capturas/10_alumno_solicitud_cancelada.png)

**Tutor**
![Solicitudes recibidas con Aceptar y Rechazar](docs/capturas/11_tutor_solicitudes.png)
![Solicitud aceptada](docs/capturas/12_tutor_solicitud_aceptada.png)
![Mi perfil](docs/capturas/13_tutor_mi_perfil.png)
![Selector de foto](docs/capturas/14_tutor_cambiar_foto.png)
![Foto del tutor visible en el catálogo](docs/capturas/15_catalogo_con_foto.png)

**Administrador**
![Panel de administración](docs/capturas/16_admin_panel.png)
![Formulario de alta o edición de cuenta](docs/capturas/17_admin_formulario_cuenta.png)
![Catálogo de materias](docs/capturas/18_admin_materias.png)

**Firebase y APK**
![Colecciones en Firestore](docs/capturas/19_firestore_colecciones.png)
![Documento admins/{uid}](docs/capturas/20_firestore_admins.png)
![Usuarios en Authentication](docs/capturas/21_firebase_auth_usuarios.png)
![APK instalado en el dispositivo](docs/capturas/22_apk_instalado.png)
