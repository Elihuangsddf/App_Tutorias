// Importa los componentes visuales y estilos Material de Flutter.
import 'package:flutter/material.dart';

// Importa avatarTutor.dart para construir las miniaturas de la galería.
import 'package:app_tutorias/core/widgets/avatarTutor.dart';
// Importa temaAplicacion.dart para mantener el estilo visual de TutoPar.
import 'package:app_tutorias/core/theme/temaAplicacion.dart';

/// Fuente de la fotografía de perfil del tutor.
///
/// La pantalla "Mi perfil" solo conoce esta interfaz. En la Etapa 1 devuelve
/// una foto de la galería de demostración; cuando se conecte Firebase, la
/// implementación con Storage devolverá la URL de la imagen subida sin que la
/// pantalla tenga que cambiar.
abstract class RepositorioFotos {
  /// Abre el selector y devuelve la ruta o URL elegida, o `null` al cancelar.
  Future<String?> elegirFoto(BuildContext contexto);
}

/// Implementación de demostración con tres fotos incluidas en la app.
///
/// Evita depender de la cámara o de la galería del sistema durante la
/// presentación y funciona igual en Windows y en Edge.
class RepositorioFotosDemo implements RepositorioFotos {
  const RepositorioFotosDemo();

  /// Fotos incluidas en `assets/images/tutores/`.
  static const List<String> fotos = [
    'assets/images/tutores/ana_martinez.jpg',
    'assets/images/tutores/luis_hernandez.jpg',
    'assets/images/tutores/sofia_ramirez.jpg',
  ];

  @override
  Future<String?> elegirFoto(BuildContext contexto) {
    return showModalBottomSheet<String>(
      context: contexto,
      showDragHandle: true,
      builder: (contextoHoja) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Elige una foto',
                  style: AppTextStyles.tituloSeccion,
                ),
                const SizedBox(height: 6),
                Text(
                  'Galería de demostración. Cuando se conecte Firebase, este '
                  'selector subirá la imagen a Storage y guardará su URL.',
                  style: AppTextStyles.etiqueta,
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    for (var indice = 0; indice < fotos.length; indice++) ...[
                      if (indice > 0) const SizedBox(width: 12),
                      Expanded(
                        child: InkWell(
                          key: Key('foto-demo-$indice'),
                          borderRadius: BorderRadius.circular(999),
                          onTap: () {
                            Navigator.of(contextoHoja).pop(fotos[indice]);
                          },
                          child: Center(
                            child: AvatarTutor(
                              nombre: 'Foto ${indice + 1}',
                              foto: fotos[indice],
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
                    onPressed: () {
                      Navigator.of(contextoHoja).pop('');
                    },
                    icon: const Icon(Icons.person_outline_rounded, size: 20),
                    label: const Text('Quitar foto (usar iniciales)'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
