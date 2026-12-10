import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'datosEjemplo.dart';

abstract interface class CatalogoMaterias {
  Stream<List<String>> observar();
  Future<bool> agregar(String nombre);
  Future<bool> renombrar(String actual, String nueva);
  Future<bool> eliminar(String nombre);
}

class CatalogoMateriasFirebase implements CatalogoMaterias {
  CatalogoMateriasFirebase(this._db);

  final FirebaseFirestore _db;

  static const ruta = 'catalogos/materias';
  static const _limiteLectura = Duration(seconds: 10);

  DocumentReference<Map<String, dynamic>> get _documento => _db.doc(ruta);

  static List<String> nombres(Map<String, dynamic>? datos) {
    final valores = datos?['nombres'];
    return valores is List ? _ordenar(valores.whereType<String>()) : const [];
  }

  @override
  Stream<List<String>> observar() async* {
    final inicial = await _documento
        .get(const GetOptions(source: Source.server))
        .timeout(_limiteLectura);
    yield nombres(inicial.data());

    // La lectura inicial ya confirmó el estado del servidor.
    yield* _documento
        .snapshots(includeMetadataChanges: true)
        .where((doc) => !doc.metadata.isFromCache)
        .map((doc) => nombres(doc.data()));
  }

  @override
  Future<bool> agregar(String nombre) async {
    final materia = _validar(nombre);
    return _db.runTransaction((transaccion) async {
      final actuales = nombres((await transaccion.get(_documento)).data());
      if (_contiene(actuales, materia)) return false;
      transaccion.set(_documento, {
        'nombres': _ordenar([...actuales, materia]),
      }, SetOptions(merge: true));
      return true;
    });
  }

  @override
  Future<bool> renombrar(String actual, String nueva) =>
      _actualizar(actual, _validar(nueva));

  @override
  Future<bool> eliminar(String nombre) => _actualizar(nombre, null);

  int _revision(Map<String, dynamic>? datos) =>
      (datos?['revisionPerfiles'] as int?) ?? 0;

  Future<bool> _actualizar(String actual, String? nueva) async {
    const servidor = GetOptions(source: Source.server);
    for (var intento = 0; intento < 4; intento++) {
      final revision = _revision((await _documento.get(servidor)).data());
      final afectados = await _db
          .collection('tutores')
          .where('materias', arrayContains: actual)
          .get(servidor);
      try {
        return await _db.runTransaction((tx) async {
          final catalogo = (await tx.get(_documento)).data();
          if (_revision(catalogo) != revision) {
            throw const _PerfilesModificados();
          }
          final actuales = nombres(catalogo);
          if (!actuales.contains(actual)) return false;
          if (nueva == actual) return true;
          if (nueva != null &&
              actuales.any(
                (nombre) =>
                    nombre != actual &&
                    nombre.toLowerCase() == nueva.toLowerCase(),
              )) {
            throw const FormatException(
              'Ya existe una materia con ese nombre.',
            );
          }
          final documentos = await Future.wait(
            afectados.docs.map((doc) => tx.get(doc.reference)),
          );
          for (final doc in documentos) {
            final materias = doc.data()?['materias'];
            if (materias is List && materias.contains(actual)) {
              tx.update(doc.reference, {
                'materias': _reemplazar(
                  materias.whereType<String>(),
                  actual,
                  nueva,
                ),
              });
            }
          }
          tx.update(_documento, {
            'nombres': _ordenar(_reemplazar(actuales, actual, nueva)),
            'revisionPerfiles': FieldValue.increment(1),
          });
          return true;
        });
      } on _PerfilesModificados {
        // Se volvió a editar un perfil entre la consulta y la transacción.
      }
    }
    throw const FormatException(
      'Los perfiles están cambiando. Inténtalo de nuevo.',
    );
  }
}

class _PerfilesModificados implements Exception {
  const _PerfilesModificados();
}

class CatalogoMateriasLocal implements CatalogoMaterias {
  var _materias = _ordenar(tutoresDemo.expand((tutor) => tutor.materias));
  final _cambios = StreamController<List<String>>.broadcast();

  @override
  Stream<List<String>> observar() => Stream.multi((listener) {
    listener.add(_materias);
    final suscripcion = _cambios.stream.listen(listener.add);
    listener.onCancel = suscripcion.cancel;
  });

  @override
  Future<bool> agregar(String nombre) async {
    final materia = _validar(nombre);
    if (_contiene(_materias, materia)) return false;
    _materias = _ordenar([..._materias, materia]);
    _cambios.add(_materias);
    return true;
  }

  @override
  Future<bool> renombrar(String actual, String nueva) async {
    final nombre = _validar(nueva);
    if (!_materias.contains(actual)) return false;
    if (_materias.any(
      (materia) =>
          materia != actual && materia.toLowerCase() == nombre.toLowerCase(),
    )) {
      throw const FormatException('Ya existe una materia con ese nombre.');
    }
    _publicar(_reemplazar(_materias, actual, nombre));
    return true;
  }

  @override
  Future<bool> eliminar(String nombre) async {
    if (!_materias.contains(nombre)) return false;
    _publicar(_reemplazar(_materias, nombre, null));
    return true;
  }

  void _publicar(Iterable<String> materias) {
    _materias = _ordenar(materias);
    _cambios.add(_materias);
  }

  void dispose() => unawaited(_cambios.close());
}

List<String> _reemplazar(
  Iterable<String> valores,
  String actual,
  String? nueva,
) {
  final resultado = <String>{};
  for (final valor in valores) {
    final materia = valor == actual ? nueva : valor;
    if (materia != null) resultado.add(materia);
  }
  return resultado.toList();
}

String _validar(String nombre) {
  final limpio = nombre.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (limpio.isEmpty) {
    throw const FormatException('Escribe el nombre de la materia.');
  }
  return limpio;
}

bool _contiene(List<String> actuales, String materia) =>
    actuales.any((actual) => actual.toLowerCase() == materia.toLowerCase());

List<String> _ordenar(Iterable<String> materias) {
  final lista = materias.toSet().toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  return List.unmodifiable(lista);
}
