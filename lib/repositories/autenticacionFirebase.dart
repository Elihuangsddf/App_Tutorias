import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/modeloTutor.dart';
import '../models/modeloUsuario.dart';
import 'repositorioAutenticacion.dart';
import 'repositorioTutores.dart';
import 'catalogoMaterias.dart';

class FirebaseAuthRepository implements SesionPersistente, RegistroConPerfil {
  FirebaseAuthRepository(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _usuarios =>
      _db.collection('usuarios');

  Future<Usuario> _cargarPerfil(User cuenta) async {
    final membresia = await _db
        .collection('admins')
        .doc(cuenta.uid)
        .get(const GetOptions(source: Source.server));
    if (membresia.exists) {
      final nombre = membresia.data()?['nombre'];
      return Usuario(
        id: cuenta.uid,
        nombre: nombre is String && nombre.trim().isNotEmpty
            ? nombre
            : cuenta.displayName ?? 'Administrador',
        correo: cuenta.email ?? '',
        rol: Rol.administrador,
      );
    }
    final perfil = await _usuarios
        .doc(cuenta.uid)
        .get(const GetOptions(source: Source.server));
    final datos = perfil.data();
    if (datos == null) {
      throw const ErrorAutenticacion(
        'Esta cuenta no tiene perfil. Si es administradora, revisa que el ID en admins sea su UID de Firebase Auth.',
      );
    }
    final rol = Rol.desdeValor(datos['rol'] as String?);
    if (rol == Rol.administrador) {
      throw const ErrorAutenticacion(
        'Tu cuenta no está autorizada como administradora.',
      );
    }
    return Usuario.fromMap({
      ...datos,
      'id': cuenta.uid,
      'correo': cuenta.email ?? '',
    });
  }

  @override
  Future<Usuario?> restaurarSesion() async {
    final cuenta = await _auth.authStateChanges().first;
    if (cuenta == null) return null;
    try {
      return await _cargarPerfil(cuenta);
    } on FirebaseException catch (error) {
      await _auth.signOut();
      throw _errorPerfil(error);
    } catch (_) {
      await _auth.signOut();
      rethrow;
    }
  }

  @override
  Future<Usuario> iniciarSesion(String correo, String contrasena) async {
    final User cuenta;
    try {
      final acceso = await _auth.signInWithEmailAndPassword(
        email: correo.trim(),
        password: contrasena,
      );
      cuenta =
          acceso.user ??
          (throw const ErrorAutenticacion('Firebase no devolvió una cuenta.'));
    } on FirebaseAuthException catch (error) {
      throw _errorAuth(error);
    }
    try {
      return await _cargarPerfil(cuenta);
    } on FirebaseException catch (error) {
      await _auth.signOut();
      throw _errorPerfil(error);
    } catch (_) {
      await _auth.signOut();
      rethrow;
    }
  }

  @override
  Future<Usuario> registrar({
    required String nombre,
    required String correo,
    required String contrasena,
    required Rol rol,
  }) => registrarConPerfil(
    nombre: nombre,
    correo: correo,
    contrasena: contrasena,
    rol: rol,
    materias: const [],
    horarios: const [],
  );

  @override
  Future<Usuario> registrarConPerfil({
    required String nombre,
    required String correo,
    required String contrasena,
    required Rol rol,
    required List<String> materias,
    required List<String> horarios,
  }) async {
    final materiasValidas = _limpiar(materias);
    final horariosValidos = _limpiar(horarios);
    if (rol == Rol.administrador ||
        nombre.trim().isEmpty ||
        (rol == Rol.tutor &&
            (materiasValidas.isEmpty || horariosValidos.isEmpty))) {
      throw const ErrorAutenticacion(
        'Completa los datos y elige alumno o tutor.',
      );
    }

    try {
      final cuenta = await _crearORecuperarCuenta(correo.trim(), contrasena);
      final referencia = _usuarios.doc(cuenta.uid);
      final membresia = _db.collection('admins').doc(cuenta.uid);
      final usuario = Usuario(
        id: cuenta.uid,
        nombre: nombre.trim(),
        correo: cuenta.email ?? correo.trim(),
        rol: rol,
      );
      final perfilTutor = Tutor(
        id: cuenta.uid,
        nombre: usuario.nombre,
        materias: materiasValidas,
        calificacion: 0,
        horariosDisponibles: horariosValidos,
        descripcion: '',
        foto: '',
      );

      await _db.runTransaction((transaccion) async {
        final perfil = await transaccion.get(referencia);
        final admin = await transaccion.get(membresia);
        if (perfil.exists || admin.exists) {
          throw const ErrorAutenticacion(
            'La cuenta ya existe. Usa Iniciar sesión.',
          );
        }
        if (rol == Rol.tutor) {
          final catalogo = await transaccion.get(
            _db.doc(CatalogoMateriasFirebase.ruta),
          );
          final disponibles = CatalogoMateriasFirebase.nombres(catalogo.data());
          if (!materiasValidas.every(disponibles.contains)) {
            throw const ErrorAutenticacion(
              'Elige materias que estén en el catálogo del administrador.',
            );
          }
        }
        transaccion.set(referencia, usuario.toMap());
        if (rol == Rol.tutor) {
          transaccion.set(
            _db.collection('tutores').doc(cuenta.uid),
            perfilTutor.toMap(),
          );
        }
      });
      return usuario;
    } on FirebaseAuthException catch (error) {
      throw _errorAuth(error);
    } on FirebaseException catch (error) {
      await _auth.signOut();
      throw _errorPerfil(error);
    } catch (_) {
      await _auth.signOut();
      rethrow;
    }
  }

  Future<User> _crearORecuperarCuenta(String correo, String contrasena) async {
    UserCredential acceso;
    try {
      acceso = await _auth.createUserWithEmailAndPassword(
        email: correo,
        password: contrasena,
      );
    } on FirebaseAuthException catch (error) {
      if (error.code != 'email-already-in-use') rethrow;
      // Permite reintentar un alta si Auth creó la cuenta y Firestore falló.
      acceso = await _auth.signInWithEmailAndPassword(
        email: correo,
        password: contrasena,
      );
    }
    return acceso.user ??
        (throw const ErrorAutenticacion('Firebase no devolvió una cuenta.'));
  }

  List<String> _limpiar(List<String> valores) => valores
      .map((valor) => valor.trim())
      .where((valor) => valor.isNotEmpty)
      .toSet()
      .toList();

  @override
  Future<void> cerrarSesion() => _auth.signOut();

  @override
  Future<List<Usuario>> obtenerUsuarios() async {
    final directorio = await _usuarios.get(
      const GetOptions(source: Source.server),
    );
    final usuarios = directorio.docs
        .map((doc) => Usuario.fromMap({...doc.data(), 'id': doc.id}))
        .toList();
    final cuenta = _auth.currentUser;
    if (cuenta != null &&
        !usuarios.any((usuario) => usuario.id == cuenta.uid)) {
      usuarios.add(await _cargarPerfil(cuenta));
    }
    return usuarios;
  }

  ErrorAutenticacion _errorAuth(FirebaseAuthException error) =>
      ErrorAutenticacion(switch (error.code) {
        'invalid-credential' ||
        'user-not-found' ||
        'wrong-password' => 'Correo o contraseña incorrectos.',
        'user-disabled' => 'Esta cuenta está deshabilitada.',
        'operation-not-allowed' =>
          'Habilita correo y contraseña en Firebase Authentication.',
        'weak-password' => 'La contraseña no cumple los requisitos.',
        'invalid-email' => 'Escribe un correo válido.',
        'network-request-failed' => 'No se pudo conectar con Firebase.',
        'too-many-requests' => 'Demasiados intentos. Inténtalo más tarde.',
        _ => 'No se pudo autenticar la cuenta.',
      });

  ErrorAutenticacion _errorPerfil(FirebaseException error) =>
      ErrorAutenticacion(switch (error.code) {
        'permission-denied' =>
          'Firebase Auth validó tu cuenta, pero Firestore rechazó el acceso. Revisa las reglas publicadas de admins y usuarios.',
        'unavailable' => 'Firestore no está disponible. Inténtalo de nuevo.',
        _ => 'No se pudo cargar o guardar el perfil en Firestore.',
      });
}

class FirebaseTutoresRepository implements TutoresRepository {
  FirebaseTutoresRepository(FirebaseFirestore db)
    : _tutores = db.collection('tutores');

  final CollectionReference<Map<String, dynamic>> _tutores;

  @override
  Future<List<Tutor>> obtenerTutores() async {
    final datos = await _tutores.get();
    return datos.docs
        .map((doc) => Tutor.fromMap({...doc.data(), 'id': doc.id}))
        .toList();
  }

  @override
  Future<Tutor?> obtenerTutorPorId(String id) async {
    final doc = await _tutores.doc(id).get();
    final datos = doc.data();
    return datos == null ? null : Tutor.fromMap({...datos, 'id': doc.id});
  }
}
