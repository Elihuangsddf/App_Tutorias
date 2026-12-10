import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../repositories/catalogoMaterias.dart';

class PantallaMaterias extends StatefulWidget {
  const PantallaMaterias({super.key});

  @override
  State<PantallaMaterias> createState() => _PantallaMateriasState();
}

class _PantallaMateriasState extends State<PantallaMaterias> {
  final _nombre = TextEditingController();
  late final _catalogo = context.read<CatalogoMaterias>();
  late Stream<List<String>> _materias = _catalogo.observar();
  bool _guardando = false;
  String? _mensaje;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _agregar() async {
    final nombre = _nombre.text.trim();
    if (nombre.isEmpty) return;
    await _guardar(() async {
      final agregada = await _catalogo.agregar(nombre);
      if (mounted && agregada) _nombre.clear();
      return agregada ? null : 'Esa materia ya existe.';
    });
  }

  Future<void> _renombrar(String actual) async {
    var nombre = actual;
    final nuevo = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Editar materia'),
        content: TextFormField(
          initialValue: actual,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nombre de la materia'),
          onChanged: (valor) => nombre = valor,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, nombre),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (nuevo == null || !mounted) return;
    await _guardar(() async {
      final cambiado = await _catalogo.renombrar(actual, nuevo);
      return cambiado ? null : 'No se pudo renombrar. Revisa el catálogo.';
    });
  }

  Future<void> _eliminar(String materia) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar materia'),
        content: Text('¿Quieres retirar «$materia» del catálogo?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;
    await _guardar(() async {
      final eliminada = await _catalogo.eliminar(materia);
      return eliminada ? null : 'La materia ya se había retirado.';
    });
  }

  Future<void> _guardar(Future<String?> Function() operacion) async {
    if (_guardando) return;
    setState(() {
      _guardando = true;
      _mensaje = null;
    });
    String? mensaje;
    try {
      mensaje = await operacion();
    } on FormatException catch (error) {
      mensaje = error.message;
    } on FirebaseException catch (error) {
      mensaje = error.code == 'permission-denied'
          ? 'Firestore no autorizó el cambio. Revisa el UID del administrador y las reglas publicadas.'
          : 'No se pudo guardar la materia. Inténtalo de nuevo.';
    } finally {
      if (mounted) {
        setState(() {
          _guardando = false;
          _mensaje = mensaje;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Catálogo de materias')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        TextField(
          controller: _nombre,
          enabled: !_guardando,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _agregar(),
          decoration: const InputDecoration(labelText: 'Nombre de la materia'),
        ),
        const SizedBox(height: 12),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _nombre,
          builder: (context, valor, _) => FilledButton(
            onPressed: _guardando || valor.text.trim().isEmpty
                ? null
                : _agregar,
            child: Text(_guardando ? 'Guardando…' : 'Agregar materia'),
          ),
        ),
        if (_mensaje != null) Text(_mensaje!),
        const SizedBox(height: 24),
        StreamBuilder<List<String>>(
          stream: _materias,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const LinearProgressIndicator();
            }
            if (snapshot.hasError || !snapshot.hasData) {
              final error = snapshot.error;
              final mensaje = switch (error) {
                FirebaseException(code: 'permission-denied') =>
                  'Firestore rechazó el acceso al catálogo. Revisa las reglas publicadas.',
                TimeoutException() || FirebaseException(code: 'unavailable') =>
                  'Firestore no respondió. Verifica tu conexión e inténtalo de nuevo.',
                _ => 'No se pudo cargar el catálogo.',
              };
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(mensaje),
                  TextButton(
                    onPressed: () =>
                        setState(() => _materias = _catalogo.observar()),
                    child: const Text('Reintentar'),
                  ),
                ],
              );
            }
            final materias = snapshot.data!;
            if (materias.isEmpty) return const Text('Aún no hay materias.');
            return Column(
              children: [
                for (final materia in materias)
                  ListTile(
                    leading: const Icon(Icons.book_outlined),
                    title: Text(materia),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Editar $materia',
                          onPressed: _guardando
                              ? null
                              : () => _renombrar(materia),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                        IconButton(
                          tooltip: 'Eliminar $materia',
                          onPressed: _guardando
                              ? null
                              : () => _eliminar(materia),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    ),
  );
}
