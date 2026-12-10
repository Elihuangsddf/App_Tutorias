// Importa el avatar que se verifica en la barra del tutor.
import 'package:app_tutorias/core/widgets/avatarTutor.dart';
// Importa la aplicación para recorrer el flujo completo.
import 'package:app_tutorias/main.dart';
// Importa las imágenes disponibles en modo demostración.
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

  // Comprueba que guardar una foto actualiza el avatar del tutor.
  testWidgets('El avatar del panel se actualiza al guardar la foto del tutor', (
    // Recibe el probador que interactúa con la interfaz.
    probador,
  ) async {
    // Ejecuta el flujo en el tamaño de un teléfono.
    _tamanoTelefono(probador);
    // Abre Mi perfil con una cuenta de tutor de demostración.
    await _entrarComoTutor(probador);

    // Comprueba que una cuenta sin foto muestra el avatar con iniciales.
    final avatarDelPanel = find.descendant(
      // Limita la búsqueda al botón de Mi perfil.
      of: find.byTooltip('Mi perfil'),
      // Busca el componente circular dentro del botón.
      matching: find.byType(AvatarTutor),
    );
    // Vuelve al panel desde el formulario del tutor.
    await probador.tap(find.byTooltip('Volver'));
    // Espera que termine la transición al panel.
    await probador.pumpAndSettle();
    // Confirma que el tutor inicia con un avatar sin foto.
    expect(probador.widget<AvatarTutor>(avatarDelPanel).foto, isEmpty);

    // Guarda una foto desde el flujo que utiliza el tutor.
    await probador.tap(find.byTooltip('Mi perfil'));
    // Espera la transición hacia Mi perfil.
    await probador.pumpAndSettle();
    // Abre el selector de fotografía del tutor.
    await probador.tap(find.text('Cambiar foto'));
    // Espera que aparezcan las opciones de foto.
    await probador.pumpAndSettle();
    // Selecciona la primera foto de demostración.
    await probador.tap(find.byKey(const Key('foto-demo-0')));
    // Espera que se cierre el selector y se actualice la vista previa.
    await probador.pumpAndSettle();
    // Desplaza el formulario hasta mostrar el botón de guardado.
    await _irAlBotonGuardar(probador);
    // Envía la foto elegida al repositorio.
    await probador.tap(find.text('Guardar cambios'));
    // Procesa la escritura y el redibujado del formulario.
    await probador.pumpAndSettle();
    // Avanza el tiempo que usa la recarga simulada del catálogo.
    await probador.pump(const Duration(milliseconds: 500));

    // Confirma que el panel lee la foto guardada al volver.
    await probador.tap(find.byTooltip('Volver'));
    // Espera la navegación y la nueva consulta del perfil.
    await probador.pumpAndSettle();
    // Compara la foto que muestra el botón con la que se guardó.
    expect(
      // Lee la propiedad de foto del avatar de la barra.
      probador.widget<AvatarTutor>(avatarDelPanel).foto,
      // Usa como referencia la primera imagen de demostración.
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
