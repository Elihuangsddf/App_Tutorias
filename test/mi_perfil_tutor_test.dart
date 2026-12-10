import 'package:app_tutorias/core/widgets/avatarTutor.dart';
import 'package:app_tutorias/main.dart';
import 'package:app_tutorias/repositories/repositorioFotos.dart';
import 'package:app_tutorias/repositories/repositorioAutenticacion.dart';
import 'package:app_tutorias/repositories/repositorioSolicitudes.dart';
import 'package:app_tutorias/repositories/repositorioTutores.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

AppTutorias _crearAplicacion() {
  return AppTutorias(
    repositorioAutenticacion: MockAuthRepository(),
    repositorioTutores: MockTutoresRepository(),
    repositorioSolicitudes: MockSolicitudesRepository(),
  );
}

/// Frame de iPhone 13/14: el mismo de los diseños de Figma.
void _tamanoTelefono(WidgetTester probador) {
  probador.view.physicalSize = const Size(390, 844);
  probador.view.devicePixelRatio = 1;
  addTearDown(probador.view.resetPhysicalSize);
  addTearDown(probador.view.resetDevicePixelRatio);
}

Future<void> _entrarComoTutor(WidgetTester probador) async {
  await probador.pumpWidget(_crearAplicacion());
  await probador.pump(const Duration(milliseconds: 1600));
  await probador.pumpAndSettle();

  await probador.enterText(
    find.byType(TextField).at(0),
    'ana.tutor@tutopar.local',
  );
  await probador.enterText(find.byType(TextField).at(1), 'admin1234');
  await probador.tap(find.text('Iniciar sesión'));
  await probador.pumpAndSettle();

  await probador.tap(find.byTooltip('Mi perfil'));
  await probador.pumpAndSettle();
}

// El botón queda al final del formulario; esta lista se construye por demanda.
Future<void> _irAlBotonGuardar(WidgetTester probador) async {
  await probador.dragUntilVisible(
    find.text('Guardar cambios'),
    find.byType(ListView),
    const Offset(0, -240),
  );
  await probador.pumpAndSettle();
  // Deja el botón completamente visible antes de tocarlo.
  await probador.ensureVisible(find.text('Guardar cambios'));
  await probador.pumpAndSettle();
}

void main() {
  testWidgets('Mi perfil carga los datos del tutor y valida los campos', (
    probador,
  ) async {
    _tamanoTelefono(probador);
    await _entrarComoTutor(probador);

    expect(find.text('Mi perfil'), findsOneWidget);
    expect(find.text('Ana Martínez'), findsOneWidget);
    // El texto aparece en el campo editable y en el texto interno de Flutter.
    expect(find.text('Matemáticas, Física'), findsWidgets);

    // Deja materias y horarios vacíos y comprueba los mensajes.
    await probador.enterText(find.byType(TextField).at(0), '');
    await probador.enterText(find.byType(TextField).at(1), '');
    await _irAlBotonGuardar(probador);
    await probador.tap(find.text('Guardar cambios'));
    await probador.pumpAndSettle();

    expect(find.text('Indica al menos una materia.'), findsOneWidget);
    expect(find.text('Indica al menos un horario.'), findsOneWidget);
  });

  testWidgets('Mi perfil guarda materias, horarios y descripción', (
    probador,
  ) async {
    _tamanoTelefono(probador);
    await _entrarComoTutor(probador);

    await probador.enterText(
      find.byType(TextField).at(0),
      'Álgebra, Física',
    );
    await probador.enterText(
      find.byType(TextField).at(1),
      'Lunes 08:00 - 10:00, Jueves 16:00 - 18:00',
    );
    await probador.enterText(
      find.byType(TextField).at(2),
      'Perfil actualizado desde la prueba de widget.',
    );

    await _irAlBotonGuardar(probador);
    await probador.tap(find.text('Guardar cambios'));
    await probador.pump();
    // cargarTutores simula una carga de 350 ms antes de confirmar.
    await probador.pump(const Duration(milliseconds: 500));
    await probador.pump();

    expect(find.text('Perfil actualizado.'), findsOneWidget);
  });

  testWidgets('Mi perfil solo acepta materias del catálogo', (probador) async {
    _tamanoTelefono(probador);
    await _entrarComoTutor(probador);

    await probador.enterText(find.byType(TextField).at(0), 'Astronomía');
    await probador.enterText(
      find.byType(TextField).at(1),
      'Lunes 08:00 - 10:00',
    );
    await _irAlBotonGuardar(probador);
    await probador.tap(find.text('Guardar cambios'));
    await probador.pumpAndSettle();

    expect(find.text('Elige una materia del catálogo.'), findsOneWidget);
    expect(find.text('Perfil actualizado.'), findsNothing);
  });

  testWidgets('El avatar del panel se actualiza al guardar la foto del tutor', (
    probador,
  ) async {
    _tamanoTelefono(probador);
    await _entrarComoTutor(probador);

    // Comprueba que una cuenta sin foto muestra el avatar con iniciales.
    final avatarDelPanel = find.descendant(
      of: find.byTooltip('Mi perfil'),
      matching: find.byType(AvatarTutor),
    );
    await probador.tap(find.byTooltip('Volver'));
    await probador.pumpAndSettle();
    expect(probador.widget<AvatarTutor>(avatarDelPanel).foto, isEmpty);

    // Guarda una foto desde el flujo que utiliza el tutor.
    await probador.tap(find.byTooltip('Mi perfil'));
    await probador.pumpAndSettle();
    await probador.tap(find.text('Cambiar foto'));
    await probador.pumpAndSettle();
    await probador.tap(find.byKey(const Key('foto-demo-0')));
    await probador.pumpAndSettle();
    await _irAlBotonGuardar(probador);
    await probador.tap(find.text('Guardar cambios'));
    await probador.pumpAndSettle();
    await probador.pump(const Duration(milliseconds: 500));

    // Confirma que el panel lee la foto guardada al volver.
    await probador.tap(find.byTooltip('Volver'));
    await probador.pumpAndSettle();
    expect(
      probador.widget<AvatarTutor>(avatarDelPanel).foto,
      RepositorioFotosDispositivo.fotosDemo.first,
    );
  });

  testWidgets('Cambiar foto abre el selector de demostración', (
    probador,
  ) async {
    _tamanoTelefono(probador);
    await _entrarComoTutor(probador);

    await probador.tap(find.text('Cambiar foto'));
    await probador.pumpAndSettle();

    expect(find.text('Elige una foto'), findsOneWidget);
    expect(find.byKey(const Key('foto-demo-0')), findsOneWidget);
    expect(find.byKey(const Key('quitar-foto')), findsOneWidget);
  });
}
