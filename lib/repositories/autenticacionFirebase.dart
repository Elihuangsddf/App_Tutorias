import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/modeloTutor.dart';
import '../models/modeloUsuario.dart';
import 'repositorioAutenticacion.dart';
import 'repositorioTutores.dart';
import 'catalogoMaterias.dart';
import 'gestionCuentas.dart';

class FirebaseAuthRepository
    // Declara las capacidades disponibles con Firebase.
    implements
        // Permite restaurar la sesión de Firebase.
        SesionPersistente,
        // Permite registrar los datos iniciales de un perfil.
        RegistroConPerfil,
        // Habilita la gestión administrativa de cuentas.
        GestionCuentasRemotas,
        // Habilita el guardado personal del perfil de alumno.
        GestionPerfilAlumno {
  FirebaseAuthRepository(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _usuarios =>
      _db.collection('usuarios');

  @override
  // Actualiza los campos editables mediante Firestore.
  Future<Usuario> actualizarPerfilAlumno(
    // Recibe el identificador del documento de usuario.
    String id,
    // Recibe el nombre validado por el formulario.
    String nombre,
    // Recibe la foto que se guardará en el documento.
    String foto,
  ) async {
    // Verifica que Firebase Auth siga usando la cuenta que abrió el formulario.
    final cuenta = _auth.currentUser;
    // Comprueba que el identificador aún corresponde al usuario autenticado.
    if (cuenta == null || cuenta.uid != id) {
      // Detiene el guardado cuando cambia o caduca la sesión.
      throw const ErrorAutenticacion(
        // Pide al alumno que vuelva a autenticarse.
        'Tu sesión cambió. Vuelve a iniciar sesión.',
      );
    }
    // Localiza el documento de usuario en la colección existente.
    final referencia = _usuarios.doc(id);
    // Controla los errores que reporte la escritura de Firestore.
    try {
      // Lee y actualiza el perfil en conjunto frente a cambios administrativos.
      return await _db.runTransaction((transaccion) async {
        // Lee el documento dentro de la transacción.
        final documento = await transaccion.get(referencia);
        // Obtiene los datos para comprobar el estado de la cuenta.
        final datos = documento.data();
        // Comprueba si el documento todavía existe.
        if (datos == null ||
            // Comprueba si se desactivó la cuenta.
            datos['activo'] == false ||
            // Limita la edición a una cuenta de alumno.
            datos['rol'] != 'alumno') {
          // Interrumpe la transacción si no se cumplen las condiciones.
          throw const ErrorAutenticacion(
            // Explica que la cuenta de alumno dejó de estar disponible.
            'Tu cuenta de alumno no está disponible.',
          );
        }
        // Actualiza exactamente los dos campos editables del perfil.
        final cambios = {'nombre': nombre, 'foto': foto};
        // Aplica los cambios al documento que se acaba de validar.
        transaccion.update(referencia, cambios);
        // Usa el correo de la sesión para mostrar la cuenta actualizada.
        return Usuario.fromMap({
          // Conserva los campos originales del usuario.
          ...datos,
          // Incorpora el nombre y la foto enviados al repositorio.
          ...cambios,
          // Entrega el identificador usado al abrir el formulario.
          'id': id,
          // Usa el correo de la sesión para mostrar la cuenta.
          'correo': cuenta.email ?? '',
        });
      });
    // Recibe los errores del SDK de Firebase.
    } on FirebaseException catch (error) {
      // Explica cómo proceder si todavía están publicadas las reglas anteriores.
      if (error.code == 'permission-denied') {
        // Traduce el rechazo de permisos a un mensaje de la aplicación.
        throw const ErrorAutenticacion(
          // Indica que se deben revisar las reglas publicadas.
          'Firestore rechazó la edición del perfil. Pide al administrador que revise las reglas.',
        );
      }
      // Conserva los demás errores para el manejo general del formulario.
      rethrow;
    }
  }

  @override
  Future<Tutor?> cargarPerfilTutor(String id) => FirebaseTutoresRepository(
    _db,
  ).obtenerTutorPorId(id, opciones: const GetOptions(source: Source.server));

  @override
  Future<void> actualizarPerfilTutor(Tutor perfil) async {
    final cuenta = _auth.currentUser;
    if (cuenta == null || cuenta.uid != perfil.id) {
      throw const ErrorAutenticacion(
        'Solo el tutor puede editar su propio perfil.',
      );
    }
    final tarjeta = _db.collection('tutores').doc(perfil.id);
    final catalogo = _db.doc(CatalogoMateriasFirebase.ruta);
    try {
      await _db.runTransaction((transaccion) async {
        final actual = await transaccion.get(tarjeta);
        if (!actual.exists) {
          throw const ErrorAutenticacion(
            'No encontramos tu perfil de tutor. Vuelve a iniciar sesión.',
          );
        }
        // El nombre y la calificación los administran la cuenta y los alumnos.
        transaccion.update(tarjeta, {
          'materias': perfil.materias,
          'horariosDisponibles': perfil.horariosDisponibles,
          'descripcion': perfil.descripcion,
          'foto': perfil.foto,
        });
        // El catálogo usa esta revisión para refrescar los datos en pantalla.
        transaccion.update(catalogo, {
          'revisionPerfiles': FieldValue.increment(1),
        });
      });
    } on FirebaseException catch (error) {
      throw _errorPerfil(error);
    }
  }

  @override
  Future<void> enviarRestablecimiento(String correo) async {
    try {
      await _auth.sendPasswordResetEmail(email: correo.trim());
    } on FirebaseAuthException catch (error) {
      throw _errorAuth(error);
    }
  }

  @override
  Future<void> guardarCuentaRemota(
    Usuario usuario,
    String contrasena,
    Tutor? perfil, {
    required bool crear,
  }) async {
    if (usuario.rol == Rol.administrador) {
      throw const ErrorAutenticacion(
        'Las cuentas administradoras se gestionan en Firebase.',
      );
    }
    if (crear && contrasena.length < 8) {
      throw const ErrorAutenticacion(
        'La contraseña debe tener al menos 8 caracteres.',
      );
    }
    try {
      if (crear) {
        await _altaAdministrativa(usuario, contrasena, perfil);
      } else {
        await _guardarPerfilAdministrativo(usuario, perfil, crear: false);
      }
    } on FirebaseAuthException catch (error) {
      throw _errorAuth(error);
    } on FirebaseException catch (error) {
      throw _errorPerfil(error);
    }
  }

  Future<void> _altaAdministrativa(
    Usuario usuario,
    String contrasena,
    Tutor? perfil,
  ) async {
    final appAuxiliar = await Firebase.initializeApp(
      name: 'tutopar-alta-${DateTime.now().microsecondsSinceEpoch}',
      options: _auth.app.options,
    );
    final auxiliar = FirebaseAuth.instanceFor(app: appAuxiliar);
    try {
      final cuenta = await _crearORecuperarCuenta(
        usuario.correo.trim(),
        contrasena,
        auth: auxiliar,
      );
      final alta = Usuario(
        id: cuenta.uid,
        nombre: usuario.nombre,
        correo: cuenta.email ?? usuario.correo,
        rol: usuario.rol,
      );
      await _guardarPerfilAdministrativo(alta, perfil, crear: true);
    } finally {
      // La sesión del administrador pertenece a la app principal.
      try {
        await auxiliar.signOut();
      } on FirebaseException {
        // La instancia debe descartarse aun si falla el cierre de su sesión.
      }
      try {
        await appAuxiliar.delete();
      } on FirebaseException {
        // Un fallo de limpieza no cambia el resultado de la escritura.
      }
    }
  }

  Future<void> _guardarPerfilAdministrativo(
    Usuario usuario,
    Tutor? perfil, {
    required bool crear,
  }) async {
    final registro = _usuarios.doc(usuario.id);
    final tarjeta = _db.collection('tutores').doc(usuario.id);
    final catalogo = _db.doc(CatalogoMateriasFirebase.ruta);
    await _db.runTransaction((tx) async {
      final anterior = (await tx.get(registro)).data();
      if (crear
          ? anterior != null
          : anterior == null ||
                anterior['activo'] == false ||
                anterior['rol'] != usuario.rol.valor) {
        throw const ErrorAutenticacion(
          'El perfil ya está registrado o su acceso fue retirado. Actualiza el listado.',
        );
      }
      if (usuario.rol == Rol.tutor) {
        if (perfil == null ||
            perfil.horariosDisponibles.isEmpty ||
            (crear && perfil.materias.isEmpty)) {
          throw const ErrorAutenticacion(
            'Indica las materias y los horarios del tutor.',
          );
        }
        final anteriorTutor = (await tx.get(tarjeta)).data();
        final datosCatalogo = (await tx.get(catalogo)).data();
        final materias = {
          ...CatalogoMateriasFirebase.nombres(datosCatalogo),
          ...(anteriorTutor?['materias'] as List? ?? []).whereType<String>(),
        };
        if (!perfil.materias.every(materias.contains)) {
          throw const ErrorAutenticacion(
            'Selecciona las materias activas del catálogo.',
          );
        }
        tx.set(tarjeta, {
          ...perfil.toMap(),
          'id': usuario.id,
          'nombre': usuario.nombre,
          'foto': anteriorTutor?['foto'] ?? '',
        });
        tx.set(catalogo, {
          if (datosCatalogo == null) 'nombres': <String>[],
          'revisionPerfiles': FieldValue.increment(1),
        }, SetOptions(merge: true));
      }
      if (crear) {
        tx.set(registro, usuario.toMap());
      } else {
        tx.update(registro, {'nombre': usuario.nombre});
      }
    });
  }

  @override
  Future<void> retirarAcceso(String id) async {
    final registro = _usuarios.doc(id);
    final tarjeta = _db.collection('tutores').doc(id);
    final catalogo = _db.doc(CatalogoMateriasFirebase.ruta);
    try {
      await _db.runTransaction((tx) async {
        final datos = (await tx.get(registro)).data();
        if (datos == null || !['alumno', 'tutor'].contains(datos['rol'])) {
          throw const ErrorAutenticacion(
            'Solo se pueden retirar cuentas de alumno o tutor.',
          );
        }
        if (datos['activo'] == false) return;
        if (datos['rol'] == 'tutor' && (await tx.get(tarjeta)).exists) {
          final existeCatalogo = (await tx.get(catalogo)).exists;
          tx.set(catalogo, {
            if (!existeCatalogo) 'nombres': <String>[],
            'revisionPerfiles': FieldValue.increment(1),
          }, SetOptions(merge: true));
          tx.delete(tarjeta);
        }
        tx.update(registro, {'activo': false});
      });
    } on FirebaseException catch (error) {
      throw _errorPerfil(error);
    }
  }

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
    if (datos['activo'] == false) {
      throw const ErrorAutenticacion(
        'Un administrador retiró el acceso de esta cuenta a TutoPar.',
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
          transaccion.update(_db.doc(CatalogoMateriasFirebase.ruta), {
            'revisionPerfiles': FieldValue.increment(1),
          });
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

  Future<User> _crearORecuperarCuenta(
    String correo,
    String contrasena, {
    FirebaseAuth? auth,
  }) async {
    final sesion = auth ?? _auth;
    UserCredential acceso;
    try {
      acceso = await sesion.createUserWithEmailAndPassword(
        email: correo,
        password: contrasena,
      );
    } on FirebaseAuthException catch (error) {
      if (error.code != 'email-already-in-use') rethrow;
      // Permite reintentar un alta si Auth creó la cuenta y Firestore falló.
      acceso = await sesion.signInWithEmailAndPassword(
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
        .where((doc) => doc.data()['activo'] != false)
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

  ErrorAutenticacion _errorPerfil(
    FirebaseException error,
  ) => ErrorAutenticacion(switch (error.code) {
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
  Future<Tutor?> obtenerTutorPorId(String id, {GetOptions? opciones}) async {
    final doc = await _tutores.doc(id).get(opciones);
    final datos = doc.data();
    return datos == null ? null : Tutor.fromMap({...datos, 'id': doc.id});
  }
}
