// Prueba ambos flujos por sus rutas normales con repositorios de demostración.
import 'package:app_tutorias/core/widgets/avatarTutor.dart';
// Importa la aplicación donde están las rutas protegidas.
import 'package:app_tutorias/main.dart';
// Importa el controlador que inicia una sesión de prueba.
import 'package:app_tutorias/providers/controladorSesion.dart';
// Importa el controlador que protege el historial.
import 'package:app_tutorias/providers/controladorSolicitudes.dart';
// Importa el repositorio de cuentas de demostración.
import 'package:app_tutorias/repositories/repositorioAutenticacion.dart';
// Importa las fotos de demostración del selector.
import 'package:app_tutorias/repositories/repositorioFotos.dart';
// Importa el repositorio de solicitudes en memoria.
import 'package:app_tutorias/repositories/repositorioSolicitudes.dart';
// Importa el catálogo local de tutores.
import 'package:app_tutorias/repositories/repositorioTutores.dart';
// Importa los tipos de controles que inspeccionan las pruebas.
import 'package:flutter/material.dart';
// Importa las utilidades de pruebas de Flutter.
import 'package:flutter_test/flutter_test.dart';

// Inicia la aplicación con las dependencias del escenario.
Future<void> _entrar(
  // Recibe el probador que ejecuta el inicio de sesión.
  WidgetTester probador,
  // Acepta un repositorio que permite comprobar datos guardados.
  MockAuthRepository cuentas,
  // Recibe el correo de la cuenta de prueba.
  String correo,
) async {
  // Inicia la aplicación y espera a que termine la pantalla de bienvenida.
  await probador.pumpWidget(
    // Monta la aplicación completa para usar sus rutas reales.
    AppTutorias(
      // Comparte las cuentas con las comprobaciones del escenario.
      repositorioAutenticacion: cuentas,
      // Carga el catálogo de prueba desde la memoria.
      repositorioTutores: MockTutoresRepository(),
      // Carga las solicitudes de prueba desde la memoria.
      repositorioSolicitudes: MockSolicitudesRepository(),
    ),
  );
  // Avanza el tiempo de la pantalla de bienvenida.
  await probador.pump(const Duration(seconds: 2));
  // Espera que aparezca el formulario de inicio de sesión.
  await probador.pumpAndSettle();

  // Usa las cuentas de demostración del repositorio en memoria.
  await probador.enterText(find.byType(TextField).first, correo);
  // Escribe la contraseña de la cuenta de demostración.
  await probador.enterText(find.byType(TextField).at(1), 'admin1234');
  // Envía las credenciales por la interfaz.
  await probador.tap(find.text('Iniciar sesión'));
  // Espera que se abra el panel correspondiente al rol.
  await probador.pumpAndSettle();
}

// Registra las pruebas del perfil y del historial.
void main() {
  // Comprueba la edición desde el avatar del catálogo.
  testWidgets('El alumno cambia su nombre y foto desde el catálogo', (
    // Recibe el probador que usa el formulario de alumno.
    probador,
  ) async {
    // Crea las cuentas del escenario en memoria.
    final cuentas = MockAuthRepository();
    // Identifica la cuenta que se actualizará en la prueba.
    const correo = 'ana.alumno@tutopar.local';
    // Abre el catálogo con la cuenta de alumno.
    await _entrar(probador, cuentas, correo);

    // Accede desde el avatar, elige una foto y guarda un nombre actualizado.
    await probador.tap(find.byTooltip('Mi perfil'));
    // Espera a que termine la navegación hacia Mi perfil.
    await probador.pumpAndSettle();
    // Reemplaza el nombre desde el formulario.
    await probador.enterText(find.byType(TextFormField), 'Ana López García');
    // Abre el selector de fotos.
    await probador.tap(find.text('Cambiar foto'));
    // Espera que las opciones del selector estén disponibles.
    await probador.pumpAndSettle();
    // Elige la primera foto de demostración.
    await probador.tap(find.byKey(const Key('foto-demo-0')));
    // Espera que el selector se cierre.
    await probador.pumpAndSettle();
    // Desplaza el formulario hasta el botón de guardado.
    await probador.ensureVisible(find.text('Guardar cambios'));
    // Guarda el nombre y la foto editados.
    await probador.tap(find.text('Guardar cambios'));
    // Espera la actualización de la cuenta.
    await probador.pumpAndSettle();

    // Comprueba que la cuenta persistida conserva su correo.
    final actualizado = await cuentas.obtenerUsuarios();
    // Localiza la cuenta que se acaba de modificar.
    final alumno = actualizado.singleWhere(
      // Compara el correo para seleccionar la cuenta correcta.
      (usuario) => usuario.correo == correo,
    );
    // Comprueba que se guardó el nombre actualizado.
    expect(alumno.nombre, 'Ana López García');
    // Comprueba que se guardó la foto elegida.
    expect(alumno.foto, RepositorioFotosDispositivo.fotosDemo.first);

    // Al volver al catálogo, la sesión muestra la foto sin iniciar sesión de nuevo.
    await probador.pageBack();
    // Espera que el catálogo vuelva a mostrarse.
    await probador.pumpAndSettle();
    // Busca el avatar que está dentro del botón de perfil.
    final localizador = find.descendant(
      // Limita la búsqueda al acceso Mi perfil.
      of: find.byTooltip('Mi perfil'),
      // Selecciona el componente que muestra la fotografía.
      matching: find.byType(AvatarTutor),
    );
    // Comprueba que el catálogo usa la foto recién guardada.
    expect(probador.widget<AvatarTutor>(localizador).foto, alumno.foto);
  });

  // Comprueba que administración puede ver y filtrar los registros.
  testWidgets('Administración consulta y filtra las sesiones registradas', (
    // Recibe el probador que navega por el panel administrativo.
    probador,
  ) async {
    // Inicia sesión con la cuenta de administrador.
    await _entrar(probador, MockAuthRepository(), 'admin@tutopar.local');
    // Abre el historial desde el panel.
    await probador.tap(find.text('Historial de sesiones'));
    // Espera que termine la consulta inicial.
    await probador.pumpAndSettle();
    // Comprueba el número de solicitudes antes del filtro.
    expect(find.text('Registros: 3'), findsOneWidget);

    // Las tutorías aceptadas se distinguen de las pendientes en el historial.
    await probador.tap(find.widgetWithText(ChoiceChip, 'Aceptada'));
    // Espera el redibujado después de elegir el estado.
    await probador.pumpAndSettle();
    // Comprueba cuántos registros quedaron tras aplicar el filtro.
    expect(find.text('Registros: 1'), findsOneWidget);
    // Verifica que la tarjeta muestra el horario solicitado.
    expect(find.textContaining('Horario solicitado:'), findsOneWidget);
    // Verifica que la tarjeta muestra la fecha de registro.
    expect(find.textContaining('Solicitud registrada:'), findsOneWidget);
  });

  // Registra una prueba del control de acceso sin interfaz.
  test(
    // Identifica el escenario de acceso denegado al alumno.
    'El controlador impide que un alumno consulte el historial general',
    // Ejecuta la comprobación asíncrona del permiso.
    () async {
      // Crea una sesión para autenticar al alumno.
      final sesion = SesionProvider(MockAuthRepository());
      // Crea un controlador con el historial de demostración.
      final solicitudes = SolicitudesProvider(MockSolicitudesRepository());
      // Libera el controlador de sesión después de la prueba.
      addTearDown(sesion.dispose);
      // Libera el controlador de solicitudes después de la prueba.
      addTearDown(solicitudes.dispose);
      // Inicia la sesión con el rol que se debe bloquear.
      await sesion.iniciarSesion('ana.alumno@tutopar.local', 'admin1234');

      // Espera el rechazo de la consulta general.
      await expectLater(
        // Intenta cargar el historial con la sesión de alumno.
        solicitudes.cargarHistorialAdministrativo(sesion),
        // Exige un error de estado por falta de autorización.
        throwsStateError,
      );
    },
  );
}
