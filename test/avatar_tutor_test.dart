import 'package:app_tutorias/core/widgets/avatarTutor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _envolver(Widget hijo) {
  return MaterialApp(home: Scaffold(body: Center(child: hijo)));
}

void main() {
  testWidgets('sin foto muestra las iniciales del tutor', (probador) async {
    await probador.pumpWidget(
      _envolver(const AvatarTutor(nombre: 'Ana Martínez', foto: '')),
    );

    expect(find.text('AM'), findsOneWidget);
  });

  testWidgets('una foto inválida vuelve a las iniciales', (probador) async {
    await probador.pumpWidget(
      _envolver(
        const AvatarTutor(
          nombre: 'Ana Martínez',
          foto: 'data:image/png;base64,AAAA',
        ),
      ),
    );
    // La decodificación falla de forma asíncrona y activa errorBuilder.
    await probador.pumpAndSettle();

    expect(find.text('AM'), findsOneWidget);
  });

  testWidgets('un asset inexistente vuelve a las iniciales', (probador) async {
    await probador.pumpWidget(
      _envolver(
        const AvatarTutor(
          nombre: 'Luis Hernández',
          foto: 'assets/images/tutores/no-existe.jpg',
        ),
      ),
    );
    await probador.pumpAndSettle();

    expect(find.text('LH'), findsOneWidget);
  });

  testWidgets('una foto incluida se muestra como imagen', (probador) async {
    await probador.pumpWidget(
      _envolver(
        const AvatarTutor(
          nombre: 'Ana Martínez',
          foto: 'assets/images/tutores/ana_martinez.jpg',
        ),
      ),
    );
    await probador.pump();

    expect(find.byType(Image), findsOneWidget);
  });
}
