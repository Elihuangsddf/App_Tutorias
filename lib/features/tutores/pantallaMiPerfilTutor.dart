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
// Importa catalogoMaterias.dart para validar contra las materias de la escuela.
import 'package:app_tutorias/repositories/catalogoMaterias.dart';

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
  String? _errorCarga;
  bool _guardando = false;
  bool _cargandoPerfil = true;

  @override
  void initState() {
    super.initState();
    // Parte de los datos de la cuenta mientras llega el perfil completo.
    final usuario = context.read<SesionProvider>().usuario;
    _perfil = Tutor(
      id: usuario?.id ?? '',
      nombre: usuario?.nombre ?? '',
      materias: const [],
      calificacion: 0,
      horariosDisponibles: const [],
      descripcion: '',
      foto: '',
    );
    _materias = TextEditingController();
    _horarios = TextEditingController();
    _descripcion = TextEditingController();
    _cargarPerfil();
  }

  /// Carga el perfil desde el repositorio local o desde Firestore.
  Future<void> _cargarPerfil() async {
    try {
      final perfil = await context.read<SesionProvider>().cargarPerfilTutor(
        _perfil.id,
      );
      if (!mounted) return;
      final cargado = perfil ?? _perfil;
      setState(() {
        _perfil = cargado;
        _foto = cargado.foto;
        _materias.text = cargado.materias.join(', ');
        _horarios.text = cargado.horariosDisponibles.join(', ');
        _descripcion.text = cargado.descripcion;
        _cargandoPerfil = false;
        _errorCarga = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cargandoPerfil = false;
        _errorCarga = 'No se pudo cargar tu perfil. Revisa tu conexión.';
      });
    }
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
    final repositorio =
        widget.repositorioFotos ?? RepositorioFotosDispositivo();
    try {
      final foto = await repositorio.elegirFoto(context);
      // Si se cancela, no se modifica nada.
      if (!mounted || foto == null) return;
      setState(() {
        _foto = foto;
      });
    } on ErrorFoto catch (error) {
      if (!mounted) return;
      mostrarAviso(context, error.mensaje, error: true);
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

    // El catálogo de la escuela es la fuente de verdad de las materias.
    // Validar aquí evita que Firestore rechace el guardado por permisos.
    final materiasValidadas = await _materiasDelCatalogo(materias);
    if (materiasValidadas == null || !mounted) return;

    final sesion = context.read<SesionProvider>();
    final tutores = context.read<TutoresProvider>();

    setState(() {
      _guardando = true;
    });

    final actualizado = Tutor(
      id: _perfil.id,
      nombre: _perfil.nombre,
      materias: materiasValidadas,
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

  /// Devuelve las materias escritas con el nombre exacto del catálogo.
  ///
  /// Si alguna no existe en el catálogo de la escuela, muestra el aviso y
  /// devuelve `null` para no enviar un guardado que Firestore rechazaría.
  Future<List<String>?> _materiasDelCatalogo(List<String> escritas) async {
    List<String> disponibles;
    try {
      disponibles = await context.read<CatalogoMaterias>().observar().first;
    } catch (_) {
      // Si el catálogo no responde, se deja que el repositorio valide.
      return escritas;
    }
    if (disponibles.isEmpty) return escritas;

    final porClave = {
      for (final materia in disponibles) _clave(materia): materia,
    };
    final invalidas = escritas
        .where((materia) => !porClave.containsKey(_clave(materia)))
        .toList();
    if (invalidas.isEmpty) {
      return [for (final materia in escritas) porClave[_clave(materia)]!];
    }

    if (!mounted) return null;
    setState(() {
      _errorMaterias = 'Elige una materia del catálogo.';
    });
    mostrarAviso(
      context,
      'No está en el catálogo: ${invalidas.join(', ')}. '
      'Disponibles: ${disponibles.join(', ')}.',
      error: true,
    );
    return null;
  }

  /// Compara nombres sin distinguir mayúsculas, acentos ni espacios extra.
  String _clave(String texto) {
    const acentos = {
      'á': 'a',
      'é': 'e',
      'í': 'i',
      'ó': 'o',
      'ú': 'u',
      'ü': 'u',
      'ñ': 'n',
    };
    var clave = texto.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    acentos.forEach((acento, letra) {
      clave = clave.replaceAll(acento, letra);
    });
    return clave;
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
          child: _contenido(),
        ),
      ),
    );
  }

  // Distingue la carga, el error y el formulario editable.
  Widget _contenido() {
    if (_cargandoPerfil) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorCarga != null) {
      return _errorPerfil();
    }
    return ListView(
      // Establece el espacio interior alrededor del contenido al valor indicado.
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      // Establece la lista de componentes visuales hijos al valor indicado.
      children: [
        // Muestra la foto o las iniciales del tutor.
        Center(
          child: AvatarTutor(nombre: _perfil.nombre, foto: _foto, tamano: 104),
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
          textoEjemplo: 'Matemáticas, Algebra Lineal',
          textoAyuda:
              'Usa las materias del catálogo de la escuela. '
              'Separa cada una con una coma.',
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
          'Los cambios se guardan en tu perfil y se reflejan en el catálogo '
          'y en el detalle del tutor.',
          textAlign: TextAlign.center,
          style: AppTextStyles.etiqueta,
        ),
      ],
    );
  }

  // Muestra el error de carga con una opción para reintentar.
  Widget _errorPerfil() {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.cloud_off_rounded,
            size: 48,
            color: AppColors.morado,
          ),
          const SizedBox(height: 16),
          Text(
            _errorCarga!,
            textAlign: TextAlign.center,
            style: AppTextStyles.cuerpo,
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            texto: 'Reintentar',
            icono: Icons.refresh_rounded,
            alPresionar: () {
              setState(() {
                _cargandoPerfil = true;
                _errorCarga = null;
              });
              _cargarPerfil();
            },
          ),
        ],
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
