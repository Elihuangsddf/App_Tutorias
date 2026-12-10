import 'dart:convert';
import 'dart:typed_data';

import 'package:app_tutorias/repositories/repositorioFotos.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('codifica una foto JPEG como data URI reutilizable', () {
    final bytes = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2, 3, 4]);
    final foto = codificarFotoComoDataUri(bytes);

    expect(foto, startsWith('data:image/jpeg;base64,'));
    expect(base64Decode(foto.split(',').last), bytes);
  });

  test('detecta una imagen PNG aunque no llegue el tipo MIME', () {
    final bytes = Uint8List.fromList([
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
      1,
    ]);
    final foto = codificarFotoComoDataUri(bytes);

    expect(foto, startsWith('data:image/png;base64,'));
  });

  test('respeta el tipo MIME del selector cuando es una imagen', () {
    final bytes = Uint8List.fromList([1, 2, 3]);
    final foto = codificarFotoComoDataUri(bytes, tipoMime: 'image/webp');

    expect(foto, startsWith('data:image/webp;base64,'));
  });
}
