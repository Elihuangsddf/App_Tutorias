import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> seleccionarPerfilTutor(WidgetTester probador) async {
  final materia = find.widgetWithText(FilterChip, 'Matemáticas');
  await probador.ensureVisible(materia);
  await probador.tap(materia);
  await probador.pumpAndSettle();

  final agregarHorario = find.text('Agregar horario');
  await probador.ensureVisible(agregarHorario);
  await probador.tap(agregarHorario);
  await probador.pumpAndSettle();
  for (final confirmar in ['Elegir día', 'Confirmar hora', 'Confirmar hora']) {
    await probador.tap(find.text(confirmar));
    await probador.pumpAndSettle();
  }
}
