# TutoPar

App móvil de tutorías académicas entre estudiantes, hecha con Flutter y Firebase para la
materia de Desarrollo de Aplicaciones Móviles con Flutter (docente: Mtro. Mario Alberto Gea Pérez).

Un **alumno** busca tutores y envía solicitudes (y puede cancelarlas mientras estén pendientes);
un **tutor** las acepta o rechaza y mantiene su perfil con foto; un **administrador** gestiona
cuentas y el catálogo de materias. Atiende el **rezago académico** (ODS 4, Educación de calidad).

Cuentas y datos viven en **Firebase Authentication y Cloud Firestore**. Existe además un modo
demostración con datos en memoria, solo para desarrollo (ver más abajo).

## Ejecutarlo en 5 pasos

1. Instala Flutter (el proyecto se probó con **Flutter 3.47.2 / Dart 3.13.2**) y el SDK de Android.
2. Clona el repositorio y, desde su raíz, ejecuta `flutter pub get`.
3. Coloca `lib/firebase_options.dart` (no se versiona porque contiene la configuración del
   proyecto Firebase). [COMPLETAR: cómo se entrega este archivo al docente].
4. Conecta un teléfono o abre un emulador Android y ejecuta `flutter run`.
5. Crea tu cuenta desde "Crear una cuenta" (alumno o tutor). Para la cuenta de administrador
   consulta el [apartado 6 de la documentación](docs/DOCUMENTACION_FINAL.md#6-instalación-y-uso).

APK de prueba: `flutter build apk --debug` → `build/app/outputs/flutter-apk/app-debug.apk`.

> **Modo demostración (solo desarrollo).** Si la plataforma no tiene opciones de Firebase
> (por ejemplo Windows), la app arranca con repositorios mock en memoria: nada se guarda y las
> reglas de seguridad no intervienen. También puede forzarse con
> `flutter run -t lib/main_demo.dart`. No es la versión de entrega.

## Documentación

| Documento | Contenido |
|---|---|
| [docs/DOCUMENTACION_FINAL.md](docs/DOCUMENTACION_FINAL.md) | Documento principal para la rúbrica (7 apartados) |
| [docs/ANEXO_TECNICO.md](docs/ANEXO_TECNICO.md) | Reglas de Firestore, transiciones, pruebas y registro de pendientes |
| [AI_LOG.md](AI_LOG.md) | Bitácora de uso de inteligencia artificial |
| [Capturas necesarias](docs/DOCUMENTACION_FINAL.md#72-capturas-necesarias) | Lista de evidencias pendientes |
| [docs/Diseño/](docs/Diseño/) | Bocetos originales |

Documento de definición y validación del equipo:
[enlace externo](https://docs.google.com/document/d/1wgrwFpcxMS3E_8LmBLUwJRN8LDnaPhpGpQ6fEEzfg6w/edit?usp=sharing).

## Comandos útiles

```powershell
flutter analyze
flutter test
firebase deploy --only firestore:rules   # publica firestore.login.rules
```

## Equipo

| Integrante | Rol |
|---|---|
| [COMPLETAR: nombre completo] (Elihu) | Arquitectura y Git |
| [COMPLETAR: nombre completo] (Heidi) | Coordinación y documentación |
| [COMPLETAR: nombre completo] (Erick, "ERI") | UI/UX |

Proyecto académico, sin licencia definida.
