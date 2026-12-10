import 'package:app_tutorias/core/widgets/botonesAplicacion.dart';
import 'package:app_tutorias/core/widgets/campoTexto.dart';
import 'package:app_tutorias/core/widgets/tarjetaSeccion.dart';
import 'package:app_tutorias/core/widgets/tarjetaTutor.dart';
import 'package:app_tutorias/main.dart';
import 'package:app_tutorias/models/modeloTutor.dart';
import 'package:app_tutorias/models/modeloUsuario.dart';
import 'package:app_tutorias/repositories/repositorioAutenticacion.dart';
import 'package:app_tutorias/repositories/repositorioSolicitudes.dart';
import 'package:app_tutorias/repositories/repositorioTutores.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Repositorio que falla a propósito para comprobar el estado de error.
class _TutoresQueFallan implements TutoresRepository {
  @override
  Future<List<Tutor>> obtenerTutores() async {
    throw Exception('Fallo simulado del catálogo.');
  }

  @override
  Future<Tutor?> obtenerTutorPorId(String id) async {
    throw Exception('Fallo simulado del catálogo.');
  }
}

/// Delega el inicio de sesión sin exponer las operaciones de administración,
/// para que el catálogo consulte el repositorio que falla.
class _AuthSinGestion implements AuthRepository {
  final MockAuthRepository _base = MockAuthRepository();

  @override
  Future<List<Usuario>> obtenerUsuarios() => _base.obtenerUsuarios();

  @override
  Future<Usuario> iniciarSesion(String correo, String contrasena) {
    return _base.iniciarSesion(correo, contrasena);
  }

  @override
  Future<Usuario> registrar({
    required String nombre,
    required String correo,
    required String contrasena,
    required Rol rol,
  }) {
    return _base.registrar(
      nombre: nombre,
      correo: correo,
      contrasena: contrasena,
      rol: rol,
    );
  }

  @override
  Future<void> cerrarSesion() => _base.cerrarSesion();
}

AppTutorias _crearAplicacion({
  AuthRepository? autenticacion,
  TutoresRepository? tutores,
}) {
  return AppTutorias(
    repositorioAutenticacion: autenticacion ?? MockAuthRepository(),
    repositorioTutores: tutores ?? MockTutoresRepository(),
    repositorioSolicitudes: MockSolicitudesRepository(),
  );
}

/// Fija el tamaño lógico de la ventana para una prueba.
void _tamano(WidgetTester probador, double ancho, double alto) {
  probador.view.physicalSize = Size(ancho, alto);
  probador.view.devicePixelRatio = 1;
  addTearDown(probador.view.resetPhysicalSize);
  addTearDown(probador.view.resetDevicePixelRatio);
}

Future<void> _entrar(
  WidgetTester probador, {
  required String rol,
  AuthRepository? autenticacion,
  TutoresRepository? tutores,
}) async {
  await probador.pumpWidget(
    _crearAplicacion(autenticacion: autenticacion, tutores: tutores),
  );
  await probador.pump(const Duration(milliseconds: 1600));
  await probador.pumpAndSettle();

  final correo = rol == 'Tutor'
      ? 'ana.tutor@tutopar.local'
      : 'ana.alumno@tutopar.local';
  await probador.enterText(find.byType(TextField).at(0), correo);
  await probador.enterText(find.byType(TextField).at(1), 'admin1234');
  await probador.tap(find.text('Iniciar sesión'));
  await probador.pumpAndSettle();
}

void main() {
  testWidgets('el catálogo se adapta a 320 px sin desbordes', (probador) async {
    _tamano(probador, 320, 640);
    await _entrar(probador, rol: 'Alumno');

    // La cabecera con los filtros ocupa casi toda la pantalla a 320 px.
    await probador.dragUntilVisible(
      find.text('Ana Martínez'),
      find.byType(ListView).first,
      const Offset(0, -200),
    );
    expect(find.byType(TutorCard), findsWidgets);
    expect(find.text('Ana Martínez'), findsOneWidget);

    // Recorre la lista completa para dibujar también las últimas tarjetas.
    await probador.drag(find.byType(ListView).first, const Offset(0, -2000));
    await probador.pumpAndSettle();
    expect(find.text('Marco Jiménez'), findsOneWidget);
  });

  testWidgets('el detalle del tutor se adapta a 320 px sin desbordes', (
    probador,
  ) async {
    // Se comprueba el ancho de 320 px; el alto mayor evita que la tarjeta
    // quede tapada por la barra inferior al tocarla.
    _tamano(probador, 320, 900);
    await _entrar(probador, rol: 'Alumno');

    await probador.dragUntilVisible(
      find.text('Ana Martínez'),
      find.byType(ListView).first,
      const Offset(0, -200),
    );
    await probador.tap(find.text('Ana Martínez'));
    await probador.pumpAndSettle();
    expect(find.text('Perfil del tutor'), findsOneWidget);

    // Baja hasta las materias para dibujar las secciones inferiores.
    await probador.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -1200),
    );
    await probador.pumpAndSettle();

    expect(find.text('Materias'), findsOneWidget);
    expect(find.text('Solicitar tutoría'), findsOneWidget);
  });

  testWidgets('el catálogo limita el ancho de lectura en pantallas grandes', (
    probador,
  ) async {
    _tamano(probador, 1280, 720);
    await _entrar(probador, rol: 'Alumno');

    final ancho = probador.getSize(find.byType(TutorCard).first).width;
    expect(ancho, lessThanOrEqualTo(760));
  });

  testWidgets('el detalle limita el ancho de lectura en pantallas grandes', (
    probador,
  ) async {
    _tamano(probador, 1280, 720);
    await _entrar(probador, rol: 'Alumno');

    await probador.tap(find.text('Ana Martínez'));
    await probador.pumpAndSettle();

    final ancho = probador.getSize(find.byType(SectionCard).first).width;
    expect(ancho, lessThanOrEqualTo(760));
  });

  testWidgets('Mi perfil limita el ancho de lectura en pantallas grandes', (
    probador,
  ) async {
    _tamano(probador, 1280, 720);
    await _entrar(probador, rol: 'Tutor');

    await probador.tap(find.byTooltip('Mi perfil'));
    await probador.pumpAndSettle();

    final ancho = probador.getSize(find.byType(AppTextField).first).width;
    expect(ancho, lessThanOrEqualTo(760));
  });

  testWidgets('el aviso sin resultados funciona a 320 px', (probador) async {
    _tamano(probador, 320, 640);
    await _entrar(probador, rol: 'Alumno');

    await probador.enterText(find.byType(TextField).first, 'zzzz');
    await probador.pumpAndSettle();
    await probador.dragUntilVisible(
      find.text('No encontramos tutores'),
      find.byType(ListView).first,
      const Offset(0, -200),
    );
    expect(find.text('No encontramos tutores'), findsOneWidget);

    await probador.ensureVisible(find.text('Limpiar filtros'));
    await probador.pumpAndSettle();
    await probador.tap(find.text('Limpiar filtros'));
    await probador.pumpAndSettle();
    await probador.dragUntilVisible(
      find.text('Ana Martínez'),
      find.byType(ListView).first,
      const Offset(0, -200),
    );
    expect(find.text('Ana Martínez'), findsOneWidget);
  });

  testWidgets('el error del catálogo ofrece reintentar a 320 px', (
    probador,
  ) async {
    _tamano(probador, 320, 640);
    await _entrar(
      probador,
      rol: 'Alumno',
      autenticacion: _AuthSinGestion(),
      tutores: _TutoresQueFallan(),
    );

    expect(find.text('No se pudo cargar el catálogo'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
    expect(find.byType(PrimaryButton), findsOneWidget);
  });
}
