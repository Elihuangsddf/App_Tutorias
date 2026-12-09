import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'datosEjemplo.dart';

abstract interface class CatalogoMaterias {
  Stream<List<String>> observar();
  Future<bool> agregar(String nombre);
}

class CatalogoMateriasFirebase implements CatalogoMaterias {
  CatalogoMateriasFirebase(this._db);

  final FirebaseFirestore _db;

  static const ruta = 'catalogos/materias';

  DocumentReference<Map<String, dynamic>> get _documento => _db.doc(ruta);

  static List<String> nombres(Map<String, dynamic>? datos) {
    final valores = datos?['nombres'];
    return valores is List ? _ordenar(valores.whereType<String>()) : const [];
  }

  @override
  Stream<List<String>> observar() =>
      _documento.snapshots().map((doc) => nombres(doc.data()));

  @override
  Future<bool> agregar(String nombre) async {
    final materia = _validar(nombre);
    return _db.runTransaction((transaccion) async {
      final actuales = nombres((await transaccion.get(_documento)).data());
      if (_contiene(actuales, materia)) return false;
      transaccion.set(_documento, {
        'nombres': _ordenar([...actuales, materia]),
      });
      return true;
    });
  }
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

  void dispose() => unawaited(_cambios.close());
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
