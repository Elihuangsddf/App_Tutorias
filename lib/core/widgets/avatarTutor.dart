// Permite decodificar las imágenes guardadas como data URI.
import 'dart:convert';

// Importa los componentes visuales y estilos Material de Flutter.
import 'package:flutter/material.dart';

// Importa temaAplicacion.dart para usar los colores de TutoPar.
import 'package:app_tutorias/core/theme/temaAplicacion.dart';
// Importa avatarIniciales.dart para reutilizar el respaldo sin fotografía.
import 'package:app_tutorias/core/widgets/avatarIniciales.dart';

/// Avatar circular de un tutor.
///
/// Muestra [foto] cuando está disponible y vuelve a las iniciales de [nombre]
/// si no hay foto, si la imagen no carga o si la URL es inválida.
///
/// Acepta las tres fuentes que usará el proyecto:
/// - una ruta de asset local (fotos de demostración),
/// - una URL `http(s)` (foto subida a Firebase Storage en la Etapa 2),
/// - un `data:image/...;base64` (imagen elegida desde el dispositivo).
class AvatarTutor extends StatelessWidget {
  const AvatarTutor({
    super.key,
    required this.nombre,
    this.foto = '',
    this.tamano = 56,
    this.colorFondo,
    this.colorTexto,
  });

  /// Nombre completo del tutor; se usa para calcular las iniciales.
  final String nombre;

  /// Ruta de asset, URL de red o data URI de la fotografía.
  final String foto;

  /// Diámetro del avatar en píxeles lógicos.
  final double tamano;

  /// Colores opcionales para el respaldo con iniciales.
  final Color? colorFondo;
  final Color? colorTexto;

  @override
  Widget build(BuildContext context) {
    // El respaldo se construye una vez y se reutiliza en todas las salidas.
    final respaldo = InitialsAvatar(
      nombre: nombre,
      tamano: tamano,
      colorFondo: colorFondo ?? AppColors.moradoTinte,
      colorTexto: colorTexto ?? AppColors.morado,
    );
    final fuente = foto.trim();
    if (fuente.isEmpty) return respaldo;

    return ClipOval(
      child: SizedBox(
        width: tamano,
        height: tamano,
        child: _imagen(fuente, respaldo),
      ),
    );
  }

  // Elige el widget de imagen adecuado y siempre ofrece un respaldo.
  Widget _imagen(String fuente, Widget respaldo) {
    if (fuente.startsWith('data:image')) {
      try {
        // Separa la cabecera "data:image/png;base64," del contenido.
        final contenido = fuente.substring(fuente.indexOf(',') + 1);
        return Image.memory(
          base64Decode(contenido),
          width: tamano,
          height: tamano,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => respaldo,
        );
      } catch (_) {
        return respaldo;
      }
    }

    if (fuente.startsWith('http://') || fuente.startsWith('https://')) {
      return Image.network(
        fuente,
        width: tamano,
        height: tamano,
        fit: BoxFit.cover,
        loadingBuilder: (contexto, hijo, progreso) {
          // Mientras descarga se muestran las iniciales, sin saltos de tamaño.
          return progreso == null ? hijo : respaldo;
        },
        errorBuilder: (_, _, _) => respaldo,
      );
    }

    return Image.asset(
      fuente,
      width: tamano,
      height: tamano,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => respaldo,
    );
  }
}
