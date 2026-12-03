// Importa los componentes visuales y estilos Material de Flutter.
import 'package:flutter/material.dart';
// Importa Provider para leer y actualizar el estado compartido.
import 'package:provider/provider.dart';

// Importa temaAplicacion.dart para mantener el sistema de diseño.
import 'package:app_tutorias/core/theme/temaAplicacion.dart';
// Importa mostrarAvisos.dart para confirmar o reportar el guardado.
import 'package:app_tutorias/core/utils/mostrarAvisos.dart';
// Importa botonesAplicacion.dart para los botones del sistema de diseño.
import 'package:app_tutorias/core/widgets/botonesAplicacion.dart';
// Importa campoTexto.dart para los campos con etiqueta y ayuda.
import 'package:app_tutorias/core/widgets/campoTexto.dart';
// Importa avatarTutor.dart para mostrar la foto o las iniciales.
import 'package:app_tutorias/core/widgets/avatarTutor.dart';
// Importa modeloTutor.dart para construir el perfil actualizado.
import 'package:app_tutorias/models/modeloTutor.dart';
// Importa controladorSesion.dart para validar y guardar el perfil propio.
import 'package:app_tutorias/providers/controladorSesion.dart';
// Importa controladorTutores.dart para refrescar el catálogo al guardar.
import 'package:app_tutorias/providers/controladorTutores.dart';
// Importa repositorioFotos.dart para elegir la fotografía del perfil.
import 'package:app_tutorias/repositories/repositorioFotos.dart';
// Importa repositorioAutenticacion.dart para reconocer los errores de permisos.
import 'package:app_tutorias/repositories/repositorioAutenticacion.dart';

/// Pantalla "Mi perfil" del tutor.
///
/// Permite cambiar la foto, las materias, los horarios y la descripción.
/// El nombre y la calificación son de solo lectura porque los administra la
/// cuenta y las evaluaciones de los alumnos.
class PantallaMiPerfilTutor extends StatefulWidget {
  const PantallaMiPerfilTutor({super.key, this.repositorioFotos});

  /// Fuente de fotos; las pruebas pueden inyectar una implementación falsa.
  final RepositorioFotos? repositorioFotos;

  @override
  State<PantallaMiPerfilTutor> createState() => _PantallaMiPerfilTutorState();
}

class _PantallaMiPerfilTutorState extends State<PantallaMiPerfilTutor> {
  late final TextEditingController _materias;
  late final TextEditingController _horarios;
  late final TextEditingController _descripcion;

  late Tutor _perfil;
  String _foto = '';
  String? _errorMaterias;
  String? _errorHorarios;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    // Recupera el perfil completo que ya usa el catálogo.
    final sesion = context.read<SesionProvider>();
    final usuario = sesion.usuario;
    final perfil = sesion.perfilTutor(usuario?.id ?? '');
    _perfil =
        perfil ??
        Tutor(
          id: usuario?.id ?? '',
          nombre: usuario?.nombre ?? '',
          materias: const [],
          calificacion: 0,
          horariosDisponibles: const [],
          descripcion: '',
          foto: '',
        );
    _foto = _perfil.foto;
    _materias = TextEditingController(text: _perfil.materias.join(', '));
    _horarios = TextEditingController(
      text: _perfil.horariosDisponibles.join(', '),
    );
    _descripcion = TextEditingController(text: _perfil.descripcion);
  }

  @override
  void dispose() {
    _materias.dispose();
    _horarios.dispose();
    _descripcion.dispose();
    super.dispose();
  }

  /// Abre el selector de fotos y actualiza la vista previa.
  Future<void> _cambiarFoto() async {
    final repositorio = widget.repositorioFotos ?? const RepositorioFotosDemo();
    try {
      final foto = await repositorio.elegirFoto(context);
      // Si se cancela, no se modifica nada.
      if (!mounted || foto == null) return;
      setState(() {
        _foto = foto;
      });
    } catch (_) {
      if (!mounted) return;
      mostrarAviso(
        context,
        'No se pudo abrir el selector de fotos.',
        error: true,
      );
    }
  }

  /// Valida y guarda los cambios en el perfil de la sesión.
  Future<void> _guardar() async {
    if (_guardando) return;

    final materias = _separarPorComas(_materias.text);
    final horarios = _separarPorComas(_horarios.text);

    setState(() {
      _errorMaterias = materias.isEmpty ? 'Indica al menos una materia.' : null;
      _errorHorarios = horarios.isEmpty ? 'Indica al menos un horario.' : null;
    });
    if (materias.isEmpty || horarios.isEmpty) return;

    final sesion = context.read<SesionProvider>();
    final tutores = context.read<TutoresProvider>();

    setState(() {
      _guardando = true;
    });

    final actualizado = Tutor(
      id: _perfil.id,
      nombre: _perfil.nombre,
      materias: materias,
      calificacion: _perfil.calificacion,
      horariosDisponibles: horarios,
      descripcion: _descripcion.text.trim(),
      foto: _foto,
    );

    try {
      await sesion.actualizarPerfilTutor(actualizado);
      // Refresca el catálogo para que la foto y los datos se vean al volver.
      await tutores.cargarTutores();
      if (!mounted) return;
      setState(() {
        _perfil = actualizado;
      });
      mostrarAviso(context, 'Perfil actualizado.', exito: true);
    } on ErrorAutenticacion catch (error) {
      if (!mounted) return;
      mostrarAviso(context, error.mensaje, error: true);
    } catch (_) {
      if (!mounted) return;
      mostrarAviso(
        context,
        'No se pudo guardar el perfil. Intenta de nuevo.',
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _guardando = false;
        });
      }
    }
  }

  /// Divide textos como "Álgebra, Física" en una lista sin vacíos ni repetidos.
  List<String> _separarPorComas(String texto) {
    final vistos = <String>{};
    final lista = <String>[];
    for (final parte in texto.split(',')) {
      final valor = parte.trim();
      if (valor.isNotEmpty && vistos.add(valor.toLowerCase())) {
        lista.add(valor);
      }
    }
    return lista;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi perfil'),
        leading: IconButton(
          tooltip: 'Volver',
          icon: const Icon(Icons.chevron_left_rounded, size: 30),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      // Centra el formulario y evita campos demasiado anchos en escritorio.
      body: Center(
        // Establece el ancho máximo de lectura al valor indicado.
        child: ConstrainedBox(
          // Limita el ancho sin afectar los teléfonos.
          constraints: const BoxConstraints(
            // Establece el ancho máximo al valor indicado.
            maxWidth: AppSpacing.anchoMaximoContenido,
            // Cierra la configuración de BoxConstraints.
          ),
          // Establece el formulario desplazable al valor indicado.
          child: ListView(
            // Establece el espacio interior alrededor del contenido al valor indicado.
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
            // Establece la lista de componentes visuales hijos al valor indicado.
            children: [
              // Muestra la foto o las iniciales del tutor.
              Center(
                child: AvatarTutor(
                  nombre: _perfil.nombre,
                  foto: _foto,
                  tamano: 104,
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  _perfil.nombre,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.tituloPantalla,
                ),
              ),
              const SizedBox(height: 6),
              Center(child: _calificacion()),
              const SizedBox(height: 4),
              Center(
                child: TextButton.icon(
                  onPressed: _guardando ? null : _cambiarFoto,
                  icon: const Icon(Icons.photo_camera_outlined, size: 20),
                  label: const Text('Cambiar foto'),
                ),
              ),
              const SizedBox(height: 20),
              AppTextField(
                etiqueta: 'Materias',
                controlador: _materias,
                textoEjemplo: 'Matemáticas, Física',
                textoAyuda: 'Separa cada materia con una coma.',
                errorTexto: _errorMaterias,
                habilitado: !_guardando,
              ),
              const SizedBox(height: 18),
              AppTextField(
                etiqueta: 'Horarios',
                controlador: _horarios,
                textoEjemplo: 'Lunes 08:00 - 10:00, Jueves 16:00 - 18:00',
                textoAyuda:
                    'Escribe día, hora de inicio y fin. Separa cada horario '
                    'con una coma.',
                errorTexto: _errorHorarios,
                habilitado: !_guardando,
              ),
              const SizedBox(height: 18),
              AppTextField(
                etiqueta: 'Descripción',
                controlador: _descripcion,
                textoEjemplo: 'Cuéntales a los alumnos cómo puedes ayudarles.',
                lineasMinimas: 4,
                lineasMaximas: 6,
                habilitado: !_guardando,
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                texto: 'Guardar cambios',
                icono: Icons.save_outlined,
                cargando: _guardando,
                alPresionar: _guardando ? null : _guardar,
              ),
              const SizedBox(height: 14),
              Text(
                'Los cambios se guardan en esta sesión. La conexión con '
                'Firebase llega en la siguiente fase del proyecto.',
                textAlign: TextAlign.center,
                style: AppTextStyles.etiqueta,
              ),
            ],
          ),
          // Cierra la configuración de ConstrainedBox.
        ),
        // Cierra la configuración de Center.
      ),
    );
  }

  // Calificación de solo lectura, con el mismo formato que el detalle.
  Widget _calificacion() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_rounded, size: 20, color: AppColors.ambar),
        const SizedBox(width: 6),
        Text(
          _perfil.calificacion == 0
              ? 'Sin reseñas'
              : '${_perfil.calificacion.toStringAsFixed(1)} de 5',
          style: const TextStyle(
            fontFamily: AppTextStyles.inter,
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: AppColors.moradoOscuro,
          ),
        ),
        const SizedBox(width: 10),
        Text('· solo lectura', style: AppTextStyles.etiqueta),
      ],
    );
  }
}
