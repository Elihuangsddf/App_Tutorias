import 'package:app_tutorias/models/modeloTutor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('acepta una calificación anterior guardada como texto', () {
    for (final dato in [4.5, '4.5', '4,5']) {
      expect(Tutor.fromMap({'calificacion': dato}).calificacion, 4.5);
    }
    expect(Tutor.fromMap({'calificacion': 4}).calificacion, 4);
    expect(Tutor.fromMap({}).calificacion, 0);
  });

  test('identifica el campo incompatible de la ficha', () {
    expect(
      () => Tutor.fromMap({'calificacion': 6}),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'mensaje',
          contains('calificación'),
        ),
      ),
    );
    expect(
      () => Tutor.fromMap({'foto': []}),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'mensaje',
          contains('foto'),
        ),
      ),
    );
  });
}
