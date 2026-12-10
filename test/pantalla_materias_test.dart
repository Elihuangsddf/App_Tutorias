import 'dart:async';

import 'package:app_tutorias/features/admin/pantallaMaterias.dart';
import 'package:app_tutorias/repositories/catalogoMaterias.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _CatalogoPrueba extends CatalogoMateriasLocal {
  final primera = StreamController<List<String>>();
  final segunda = StreamController<List<String>>();
  final nombresGuardados = <String>[];
  var lecturas = 0;

  @override
  Stream<List<String>> observar() =>
      lecturas++ == 0 ? primera.stream : segunda.stream;

  @override
  Future<bool> agregar(String nombre) async {
    nombresGuardados.add(nombre);
    segunda.add([nombre]);
    return true;
  }
}

void main() {
  testWidgets('distingue espera, conexión, catálogo vacío y alta', (
    tester,
  ) async {
    final catalogo = _CatalogoPrueba();
    addTearDown(() {
      unawaited(catalogo.primera.close());
      unawaited(catalogo.segunda.close());
      catalogo.dispose();
    });
    await tester.pumpWidget(
      Provider<CatalogoMaterias>.value(
        value: catalogo,
        child: const MaterialApp(home: PantallaMaterias()),
      ),
    );
    final agregar = find.widgetWithText(FilledButton, 'Agregar materia');
    expect(tester.widget<FilledButton>(agregar).onPressed, isNull);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    catalogo.primera.addError(TimeoutException('Lectura sin respuesta'));
    await tester.pump();
    expect(find.textContaining('Firestore no respondió'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNothing);

    await tester.tap(find.text('Reintentar'));
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.textContaining('Firestore no respondió'), findsNothing);

    catalogo.segunda.add([]);
    await tester.pump();
    expect(find.text('Aún no hay materias.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '  Física  ');
    await tester.pump();
    await tester.tap(agregar);
    await tester.pumpAndSettle();

    expect(catalogo.nombresGuardados, ['Física']);
    expect(find.text('Física'), findsOneWidget);
    expect(tester.widget<FilledButton>(agregar).onPressed, isNull);
  });
}
