# Mi perfil del tutor y foto local — Plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Entregar un avance demostrable del módulo de tutores: avatar con foto/fallback en catálogo y detalle, y pantalla “Mi perfil” editable con cambio de foto, todo sobre los repositorios en memoria (sin Firebase).

**Architecture:** `AvatarTutor` centraliza la presentación de foto o iniciales. `PantallaMiPerfilTutor` edita el `Tutor` guardado en `MockAuthRepository` (vía `SesionProvider`) y refresca el catálogo con `TutoresProvider.cargarTutores()`. `RepositorioFotos` abstrae la selección de imagen; la implementación de esta etapa abre una galería de fotos incluidas en la app, y en la siguiente fase se sustituye por la galería del dispositivo + Firebase Storage sin tocar la pantalla.

**Tech Stack:** Flutter 3.47 / Dart 3.13, `provider`, pruebas con `flutter_test`.

**Spec:** conversación del 3 de diciembre de 2026 (alcance aprobado por Erick).

## Global Constraints

- Sin Firebase ni Storage: la foto se guarda en memoria como ruta de asset (`assets/images/tutores/...`).
- La ruta `/mi-perfil` solo admite `Rol.tutor`.
- Español en nombres, textos de UI y comentarios, siguiendo el estilo del repo.
- `flutter analyze` sin issues y `flutter test` en verde antes de terminar.
- No se agregan plugins nativos: la demo debe correr igual en Windows y en Edge sin activar el Modo desarrollador.

## Review Focus

- Foto vacía o asset inexistente: el avatar muestra iniciales y nunca rompe la tarjeta ni el detalle.
- Cerrar el selector de fotos sin elegir: no cambia nada y no muestra error.
- Guardar sin materias u horarios: mensajes junto al campo y no se guarda nada.
- Guardar correctamente: el catálogo y el detalle muestran la foto y los datos nuevos tras cerrar y abrir sesión como alumno.
- En Windows y Edge: la galería de demostración se abre y las fotos se ven en todos los tamaños.

---

### Task 1: Widget `AvatarTutor`

**Files:**
- Create: `lib/core/widgets/avatarTutor.dart`
- Test: `test/avatar_tutor_test.dart`

**Interfaces:**
- Consumes: `InitialsAvatar(nombre, tamano)`, `Formato.iniciales`.
- Produces: `AvatarTutor({required String nombre, String foto, double tamano})`.

- [x] **Step 1:** Prueba: `foto: ''` muestra las iniciales “AM” de “Ana Martínez”.
- [x] **Step 2:** Prueba: un data URI inválido y un asset inexistente caen en las iniciales.
- [x] **Step 3:** Implementar `AvatarTutor`: vacío → `InitialsAvatar`; `data:image` → `Image.memory`; `http(s)` → `Image.network` con `loadingBuilder`/`errorBuilder`; otro texto → `Image.asset` con `errorBuilder`. Todo recortado en círculo del tamaño pedido.
- [x] **Step 4:** `flutter test test/avatar_tutor_test.dart` en verde.

### Task 2: Usar el avatar y limpiar datos demo

**Files:**
- Modify: `lib/core/widgets/tarjetaTutor.dart`
- Modify: `lib/features/tutores/pantallaDetalleTutor.dart`
- Modify: `lib/features/solicitudes/pantallaNuevaSolicitud.dart`
- Modify: `lib/repositories/datosEjemplo.dart`
- Modify: `lib/models/modeloTutor.dart`
- Modify: `lib/core/widgets/avatarIniciales.dart`

**Interfaces:**
- Consumes: `AvatarTutor` de la Task 1.
- Produces: catálogo y detalle muestran la foto del tutor; datos demo con `foto: ''`.

- [x] **Step 1:** Reemplazar `InitialsAvatar` por `AvatarTutor(nombre: ..., foto: tutor.foto, ...)` en tarjeta, detalle y formulario de solicitud.
- [x] **Step 2:** Poner `foto: ''` en los seis tutores demo.
- [x] **Step 3:** Actualizar el comentario de `InitialsAvatar` y del campo `foto`.
- [x] **Step 4:** `flutter analyze` sin issues.

### Task 3: Abstracción de selección de foto

**Files:**
- Create: `lib/repositories/repositorioFotos.dart`
- Create: `assets/images/tutores/` (tres fotos de demostración)

**Interfaces:**
- Produces: `abstract class RepositorioFotos { Future<String?> elegirFoto(BuildContext contexto); }` y `RepositorioFotosDemo` con tres fotos incluidas.

- [x] **Step 1:** Añadir las tres fotos y registrarlas en `pubspec.yaml`.
- [x] **Step 2:** Implementar la interfaz y la galería de demostración; cancelar devuelve `null`.
- [x] **Step 3:** `flutter analyze` sin issues.

### Task 4: Guardar el perfil desde la sesión

**Files:**
- Modify: `lib/providers/controladorSesion.dart`

**Interfaces:**
- Produces: `Future<void> actualizarPerfilTutor(Tutor perfil)`; valida rol tutor y que `perfil.id` sea el de la sesión; usa `GestionCuentas.guardarPerfil` y `notifyListeners()`.

- [x] **Step 1:** Implementar el método con `ErrorAutenticacion` si no hay sesión de tutor o el id no coincide.
- [x] **Step 2:** `flutter analyze` sin issues.

### Task 5: Pantalla “Mi perfil”

**Files:**
- Create: `lib/features/tutores/pantallaMiPerfilTutor.dart`
- Test: `test/mi_perfil_tutor_test.dart`

**Interfaces:**
- Consumes: `SesionProvider.perfilTutor`, `actualizarPerfilTutor`; `TutoresProvider.cargarTutores`; `RepositorioFotos`.
- Produces: `PantallaMiPerfilTutor({RepositorioFotos? repositorioFotos})`.

- [x] **Step 1:** Formulario con avatar, nombre y calificación de solo lectura; materias y horarios separados por comas; descripción; botones “Cambiar foto” y “Guardar cambios”.
- [x] **Step 2:** Validar al menos una materia y un horario; mostrar “Indica al menos una materia.” / “Indica al menos un horario.”.
- [x] **Step 3:** Guardado con indicador, aviso de éxito “Perfil actualizado.” y aviso de error controlado; refrescar catálogo.
- [x] **Step 4:** Pruebas de widget: validación vacía, guardado correcto y apertura del selector de fotos.
- [x] **Step 5:** `flutter test test/mi_perfil_tutor_test.dart` en verde.

### Task 6: Ruta y acceso desde el panel del tutor

**Files:**
- Modify: `lib/core/routes/rutasAplicacion.dart`
- Modify: `lib/features/solicitudes/pantallaSolicitudes.dart`

**Interfaces:**
- Produces: `AppRoutes.miPerfil = '/mi-perfil'`, protegida para `Rol.tutor`; botón “Mi perfil” en la barra del panel del tutor.

- [x] **Step 1:** Registrar la ruta y su rol.
- [x] **Step 2:** Añadir `IconButton` con tooltip “Mi perfil” solo cuando `esTutor`.
- [x] **Step 3:** `flutter analyze` y `flutter test` completos en verde (33/33).
