import 'package:app_tutorias/models/modeloTutor.dart';
import 'package:app_tutorias/models/modeloUsuario.dart';
import 'package:app_tutorias/providers/controladorSesion.dart';
import 'package:app_tutorias/repositories/gestionCuentas.dart';
import 'package:app_tutorias/repositories/repositorioAutenticacion.dart';
import 'package:flutter_test/flutter_test.dart';

class _RepositorioRemotoFalso implements AuthRepository, GestionCuentasRemotas {
  _RepositorioRemotoFalso(this.perfil);

  final Tutor perfil;
  Tutor? guardado;
  String? idCargado;

  @override
  Future<Usuario> iniciarSesion(String correo, String contrasena) async {
    return Usuario(
      id: perfil.id,
      nombre: perfil.nombre,
      correo: correo,
      rol: Rol.tutor,
    );
  }

  @override
  Future<Usuario> registrar({
    required String nombre,
    required String correo,
    required String contrasena,
    required Rol rol,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<List<Usuario>> obtenerUsuarios() async => const [];

  @override
  Future<void> cerrarSesion() async {}

  @override
  Future<Tutor?> cargarPerfilTutor(String id) async {
    idCargado = id;
    return id == perfil.id ? perfil : null;
  }

  @override
  Future<void> actualizarPerfilTutor(Tutor nuevo) async {
    guardado = nuevo;
  }

  @override
  Future<void> guardarCuentaRemota(
    Usuario usuario,
    String contrasena,
    Tutor? perfil, {
    required bool crear,
  }) async {}

  @override
  Future<void> retirarAcceso(String id) async {}

  @override
  Future<void> enviarRestablecimiento(String correo) async {}
}

Tutor _perfil({String id = 'uid-ana'}) {
  return Tutor(
    id: id,
    nombre: 'Ana Martínez',
    materias: const ['Matemáticas'],
    calificacion: 4.9,
    horariosDisponibles: const ['Lunes 08:00 - 10:00'],
    descripcion: 'Perfil de prueba',
    foto: '',
  );
}

void main() {
  test('SesionProvider carga y guarda el perfil remoto del tutor', () async {
    final repositorio = _RepositorioRemotoFalso(_perfil());
    final sesion = SesionProvider(repositorio);

    expect(
      await sesion.iniciarSesion('ana.tutor@tutopar.local', 'admin1234'),
      isTrue,
    );

    final cargado = await sesion.cargarPerfilTutor('uid-ana');
    expect(repositorio.idCargado, 'uid-ana');
    expect(cargado?.nombre, 'Ana Martínez');

    final actualizado = Tutor(
      id: 'uid-ana',
      nombre: 'Ana Martínez',
      materias: const ['Matemáticas', 'Algebra Lineal'],
      calificacion: 4.9,
      horariosDisponibles: const ['Lunes 08:00 - 10:00'],
      descripcion: 'Descripción nueva',
      foto: 'data:image/jpeg;base64,AAAA',
    );
    await sesion.actualizarPerfilTutor(actualizado);

    expect(repositorio.guardado, same(actualizado));
  });

  test('SesionProvider no deja que un tutor edite un perfil ajeno', () async {
    final repositorio = _RepositorioRemotoFalso(_perfil());
    final sesion = SesionProvider(repositorio);
    await sesion.iniciarSesion('ana.tutor@tutopar.local', 'admin1234');

    expect(
      () => sesion.actualizarPerfilTutor(_perfil(id: 'uid-otro')),
      throwsA(isA<ErrorAutenticacion>()),
    );
    expect(repositorio.guardado, isNull);
  });
}
