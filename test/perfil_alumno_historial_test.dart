// Prueba ambos flujos por sus rutas normales con repositorios de demostración.
import 'package:app_tutorias/core/widgets/avatarTutor.dart';
import 'package:app_tutorias/main.dart';
import 'package:app_tutorias/providers/controladorSesion.dart';
import 'package:app_tutorias/providers/controladorSolicitudes.dart';
import 'package:app_tutorias/repositories/repositorioAutenticacion.dart';
import 'package:app_tutorias/repositories/repositorioFotos.dart';
import 'package:app_tutorias/repositories/repositorioSolicitudes.dart';
import 'package:app_tutorias/repositories/repositorioTutores.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _entrar(
  WidgetTester probador,
  MockAuthRepository cuentas,
  String correo,
) async {
  // Inicia la aplicación y espera a que termine la pantalla de bienvenida.
  await probador.pumpWidget(
    AppTutorias(
      repositorioAutenticacion: cuentas,
      repositorioTutores: MockTutoresRepository(),
      repositorioSolicitudes: MockSolicitudesRepository(),
    ),
  );
  await probador.pump(const Duration(seconds: 2));
  await probador.pumpAndSettle();

  // Usa las cuentas de demostración del repositorio en memoria.
  await probador.enterText(find.byType(TextField).first, correo);
  await probador.enterText(find.byType(TextField).at(1), 'admin1234');
  await probador.tap(find.text('Iniciar sesión'));
  await probador.pumpAndSettle();
}

void main() {
  testWidgets('El alumno cambia su nombre y foto desde el catálogo', (
    probador,
  ) async {
    final cuentas = MockAuthRepository();
    const correo = 'ana.alumno@tutopar.local';
    await _entrar(probador, cuentas, correo);

    // Accede desde el avatar, elige una foto y guarda un nombre actualizado.
    await probador.tap(find.byTooltip('Mi perfil'));
    await probador.pumpAndSettle();
    await probador.enterText(find.byType(TextFormField), 'Ana López García');
    await probador.tap(find.text('Cambiar foto'));
    await probador.pumpAndSettle();
    await probador.tap(find.byKey(const Key('foto-demo-0')));
    await probador.pumpAndSettle();
    await probador.ensureVisible(find.text('Guardar cambios'));
    await probador.tap(find.text('Guardar cambios'));
    await probador.pumpAndSettle();

    // Comprueba que la cuenta persistida conserva su correo.
    final actualizado = await cuentas.obtenerUsuarios();
    final alumno = actualizado.singleWhere(
      (usuario) => usuario.correo == correo,
    );
    expect(alumno.nombre, 'Ana López García');
    expect(alumno.foto, RepositorioFotosDispositivo.fotosDemo.first);

    // Al volver al catálogo, la sesión muestra la foto sin iniciar sesión de nuevo.
    await probador.pageBack();
    await probador.pumpAndSettle();
    final localizador = find.descendant(
      of: find.byTooltip('Mi perfil'),
      matching: find.byType(AvatarTutor),
    );
    expect(probador.widget<AvatarTutor>(localizador).foto, alumno.foto);
  });

  testWidgets('Administración consulta y filtra las sesiones registradas', (
    probador,
  ) async {
    await _entrar(probador, MockAuthRepository(), 'admin@tutopar.local');
    await probador.tap(find.text('Historial de sesiones'));
    await probador.pumpAndSettle();
    expect(find.text('Registros: 3'), findsOneWidget);

    // Las tutorías aceptadas se distinguen de las pendientes en el historial.
    await probador.tap(find.widgetWithText(ChoiceChip, 'Aceptada'));
    await probador.pumpAndSettle();
    expect(find.text('Registros: 1'), findsOneWidget);
    expect(find.textContaining('Horario solicitado:'), findsOneWidget);
    expect(find.textContaining('Solicitud registrada:'), findsOneWidget);
  });

  test(
    'El controlador impide que un alumno consulte el historial general',
    () async {
      final sesion = SesionProvider(MockAuthRepository());
      final solicitudes = SolicitudesProvider(MockSolicitudesRepository());
      addTearDown(sesion.dispose);
      addTearDown(solicitudes.dispose);
      await sesion.iniciarSesion('ana.alumno@tutopar.local', 'admin1234');

      await expectLater(
        solicitudes.cargarHistorialAdministrativo(sesion),
        throwsStateError,
      );
    },
  );
}
