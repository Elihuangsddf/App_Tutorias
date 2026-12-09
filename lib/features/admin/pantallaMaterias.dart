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
    if (_guardando) return;
    setState(() {
      _guardando = true;
      _mensaje = null;
    });
    String? mensaje;
    try {
      final agregada = await _catalogo.agregar(_nombre.text);
      if (!mounted) return;
      if (agregada) {
        _nombre.clear();
      } else {
        mensaje = 'Esa materia ya existe.';
      }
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
        FilledButton(
          onPressed: _guardando ? null : _agregar,
          child: Text(_guardando ? 'Guardando…' : 'Agregar materia'),
        ),
        if (_mensaje != null) Text(_mensaje!),
        const SizedBox(height: 24),
        StreamBuilder<List<String>>(
          stream: _materias,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return TextButton(
                onPressed: () =>
                    setState(() => _materias = _catalogo.observar()),
                child: const Text('No se pudo cargar el catálogo. Reintentar'),
              );
            }
            if (!snapshot.hasData) return const LinearProgressIndicator();
            final materias = snapshot.data!;
            if (materias.isEmpty) return const Text('Aún no hay materias.');
            return Column(
              children: [
                for (final materia in materias)
                  ListTile(
                    leading: const Icon(Icons.book_outlined),
                    title: Text(materia),
                  ),
              ],
            );
          },
        ),
      ],
    ),
  );
}
