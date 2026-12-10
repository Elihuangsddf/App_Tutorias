// Permite codificar la fotografía elegida como un data URI.
import 'dart:convert';
// Permite leer la imagen seleccionada como bytes.
import 'dart:typed_data';

// Importa los componentes visuales y estilos Material de Flutter.
import 'package:flutter/material.dart';
// Importa el selector de imágenes de la galería o la cámara.
import 'package:image_picker/image_picker.dart';

// Importa avatarTutor.dart para construir las miniaturas de la galería.
import 'package:app_tutorias/core/widgets/avatarTutor.dart';
// Importa temaAplicacion.dart para mantener el estilo visual de TutoPar.
import 'package:app_tutorias/core/theme/temaAplicacion.dart';

/// Fuente de la fotografía de perfil del tutor.
///
/// La pantalla "Mi perfil" solo conoce esta interfaz, de modo que las pruebas
/// pueden inyectar una implementación falsa sin abrir la galería real.
abstract class RepositorioFotos {
  /// Abre el selector y devuelve la ruta, URL o data URI elegida.
  ///
  /// Devuelve `null` cuando se cancela y `''` cuando se quiere volver a las
  /// iniciales.
  Future<String?> elegirFoto(BuildContext contexto);
}

/// Error controlado del selector de fotos.
///
/// Permite mostrar un mensaje claro cuando la imagen no cumple el tamaño o
/// cuando la plataforma no puede abrir la cámara.
class ErrorFoto implements Exception {
  const ErrorFoto(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

/// Implementación con la galería y la cámara del dispositivo.
///
/// La imagen se reduce a 640 px y se comprime antes de guardarse. El resultado
/// es un `data:image/...;base64` que cabe en el documento de Firestore y que
/// `AvatarTutor` ya sabe mostrar. Así la foto propia funciona aunque el
/// proyecto no tenga Firebase Storage habilitado.
class RepositorioFotosDispositivo implements RepositorioFotos {
  RepositorioFotosDispositivo({ImagePicker? selector})
    : _selector = selector ?? ImagePicker();

  final ImagePicker _selector;

  /// Fotografías incluidas en la app para la demostración sin cámara.
  static const List<String> fotosDemo = [
    'assets/images/tutores/ana_martinez.jpg',
    'assets/images/tutores/luis_hernandez.jpg',
    'assets/images/tutores/sofia_ramirez.jpg',
  ];

  /// Límite del archivo original que se acepta del dispositivo.
  static const int _limiteOriginal = 5 * 1024 * 1024;

  /// Límite de la imagen comprimida para que quepa en Firestore.
  static const int _limiteComprimida = 500 * 1024;

  @override
  Future<String?> elegirFoto(BuildContext contexto) async {
    final opcion = await showModalBottomSheet<String>(
      context: contexto,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (contextoHoja) => _hojaOpciones(contextoHoja),
    );
    if (opcion == null) return null;

    if (opcion == 'galeria' || opcion == 'camara') {
      return _elegirDelDispositivo(
        opcion == 'galeria' ? ImageSource.gallery : ImageSource.camera,
      );
    }
    return opcion;
  }

  Widget _hojaOpciones(BuildContext contextoHoja) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Elige una foto', style: AppTextStyles.tituloSeccion),
            const SizedBox(height: 6),
            Text(
              'Usa una foto de tu galería o de la cámara. Se guarda comprimida '
              'en tu perfil para que se vea en el catálogo y en el detalle.',
              style: AppTextStyles.etiqueta,
            ),
            const SizedBox(height: 12),
            ListTile(
              key: const Key('elegir-galeria'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Elegir de la galería'),
              onTap: () => Navigator.of(contextoHoja).pop('galeria'),
            ),
            ListTile(
              key: const Key('tomar-foto'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Tomar una foto'),
              onTap: () => Navigator.of(contextoHoja).pop('camara'),
            ),
            const Divider(height: 24),
            Text('Fotos de demostración', style: AppTextStyles.etiqueta),
            const SizedBox(height: 12),
            Row(
              children: [
                for (var indice = 0; indice < fotosDemo.length; indice++) ...[
                  if (indice > 0) const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      key: Key('foto-demo-$indice'),
                      borderRadius: BorderRadius.circular(999),
                      onTap: () {
                        Navigator.of(contextoHoja).pop(fotosDemo[indice]);
                      },
                      child: Center(
                        child: AvatarTutor(
                          nombre: 'Foto ${indice + 1}',
                          foto: fotosDemo[indice],
                          tamano: 72,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            Center(
              child: TextButton.icon(
                key: const Key('quitar-foto'),
                onPressed: () => Navigator.of(contextoHoja).pop(''),
                icon: const Icon(Icons.person_outline_rounded, size: 20),
                label: const Text('Quitar foto (usar iniciales)'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<String?> _elegirDelDispositivo(ImageSource fuente) async {
    final XFile? archivo;
    try {
      archivo = await _selector.pickImage(
        source: fuente,
        maxWidth: 640,
        maxHeight: 640,
        imageQuality: 70,
        requestFullMetadata: false,
      );
    } catch (_) {
      throw const ErrorFoto(
        'No se pudo abrir la cámara o la galería. Revisa los permisos.',
      );
    }
    if (archivo == null) return null;

    final bytes = await archivo.readAsBytes();
    if (bytes.isEmpty) {
      throw const ErrorFoto('La imagen elegida está vacía. Intenta con otra.');
    }
    if (bytes.length > _limiteOriginal) {
      throw const ErrorFoto('La foto supera los 5 MB. Elige una más ligera.');
    }
    if (bytes.length > _limiteComprimida) {
      throw const ErrorFoto(
        'La foto sigue siendo muy pesada. Elige una con menos resolución.',
      );
    }
    return codificarFotoComoDataUri(bytes, tipoMime: archivo.mimeType);
  }
}

/// Convierte los bytes de una imagen en un data URI listo para Firestore.
///
/// Es una función aparte para poder probarla sin abrir la galería del sistema.
String codificarFotoComoDataUri(Uint8List bytes, {String? tipoMime}) {
  final tipo = tipoMime?.startsWith('image/') == true
      ? tipoMime!
      : _detectarTipoImagen(bytes);
  return 'data:$tipo;base64,${base64Encode(bytes)}';
}

/// Reconoce el tipo real de la imagen por su firma binaria.
String _detectarTipoImagen(Uint8List bytes) {
  if (bytes.length >= 3 &&
      bytes[0] == 0xFF &&
      bytes[1] == 0xD8 &&
      bytes[2] == 0xFF) {
    return 'image/jpeg';
  }
  if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47) {
    return 'image/png';
  }
  if (bytes.length >= 12 &&
      bytes[0] == 0x52 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x46) {
    return 'image/webp';
  }
  if (bytes.length >= 6 &&
      bytes[0] == 0x47 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46) {
    return 'image/gif';
  }
  return 'image/jpeg';
}
