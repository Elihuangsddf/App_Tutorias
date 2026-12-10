// Carga los controles del formulario y el proveedor de la sesión.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// Reutiliza la apariencia y el selector de fotos del perfil del tutor.
import '../../core/theme/temaAplicacion.dart';
import '../../core/utils/mostrarAvisos.dart';
import '../../core/widgets/avatarTutor.dart';
import '../../models/modeloUsuario.dart';
import '../../providers/controladorSesion.dart';
import '../../repositories/repositorioAutenticacion.dart';
import '../../repositories/repositorioFotos.dart';

/// Permite al alumno actualizar sus datos personales desde su cuenta.
class PantallaMiPerfilAlumno extends StatefulWidget {
  // Acepta un selector de fotos alternativo para las pruebas.
  const PantallaMiPerfilAlumno({super.key, this.repositorioFotos});

  final RepositorioFotos? repositorioFotos;

  @override
  State<PantallaMiPerfilAlumno> createState() => _EstadoMiPerfilAlumno();
}

class _EstadoMiPerfilAlumno extends State<PantallaMiPerfilAlumno> {
  // Conserva el resultado de la validación y el borrador del nombre.
  final _formulario = GlobalKey<FormState>();
  late final TextEditingController _nombre;
  // Vincula el formulario al alumno que abrió la pantalla.
  late final Usuario _alumno;
  late String _foto;
  // Bloquea acciones simultáneas sobre el mismo borrador.
  bool _guardando = false;
  bool _eligiendoFoto = false;

  @override
  void initState() {
    super.initState();
    // La ruta protegida garantiza que hay un alumno autenticado.
    _alumno = context.read<SesionProvider>().usuario!;
    _nombre = TextEditingController(text: _alumno.nombre);
    _foto = _alumno.foto;
  }

  @override
  void dispose() {
    // Libera el controlador al salir de la pantalla.
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _cambiarFoto() async {
    // Evita abrir dos selectores al tocar el botón varias veces.
    if (_eligiendoFoto || _guardando) return;
    // Usa el selector compartido, incluida la opción para quitar la foto.
    final repositorio =
        widget.repositorioFotos ?? RepositorioFotosDispositivo();
    setState(() => _eligiendoFoto = true);
    try {
      final foto = await repositorio.elegirFoto(context);
      // Un valor nulo indica que el alumno cerró el selector.
      if (mounted && foto != null) setState(() => _foto = foto);
    } on ErrorFoto catch (error) {
      if (mounted) mostrarAviso(context, error.mensaje, error: true);
    } catch (_) {
      if (mounted) {
        mostrarAviso(
          context,
          'No se pudo abrir el selector de fotos.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _eligiendoFoto = false);
    }
  }

  Future<void> _guardar() async {
    // Guarda una sola vez y solo cuando el nombre es válido.
    if (_guardando || _eligiendoFoto || !_formulario.currentState!.validate()) {
      return;
    }
    final sesion = context.read<SesionProvider>();
    setState(() => _guardando = true);
    try {
      // El controlador verifica que el identificador pertenece a la sesión.
      await sesion.actualizarPerfilAlumno(_alumno.id, _nombre.text, _foto);
      if (mounted) mostrarAviso(context, 'Perfil actualizado.', exito: true);
    } on ErrorAutenticacion catch (error) {
      if (mounted) mostrarAviso(context, error.mensaje, error: true);
    } catch (_) {
      if (mounted) {
        mostrarAviso(
          context,
          'No se pudo guardar tu perfil. Revisa tu conexión.',
          error: true,
        );
      }
    } finally {
      // Reactiva el formulario si el alumno todavía está en esta pantalla.
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext contexto) {
    // Mantiene el formulario legible en teléfonos y navegadores de escritorio.
    return Scaffold(
      appBar: AppBar(title: const Text('Mi perfil')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.anchoMaximoContenido,
          ),
          child: Form(
            key: _formulario,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                // Previsualiza la foto local antes de guardar.
                Center(
                  child: AvatarTutor(
                    nombre: _nombre.text,
                    foto: _foto,
                    tamano: 104,
                  ),
                ),
                Center(
                  child: TextButton.icon(
                    onPressed: _guardando || _eligiendoFoto
                        ? null
                        : _cambiarFoto,
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: const Text('Cambiar foto'),
                  ),
                ),
                const SizedBox(height: 20),
                // Edita el nombre que aparecerá en solicitudes nuevas.
                TextFormField(
                  controller: _nombre,
                  enabled: !_guardando,
                  maxLength: 100,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nombre completo',
                  ),
                  onChanged: (_) => setState(() {}),
                  validator: (valor) => (valor ?? '').trim().isEmpty
                      ? 'Escribe tu nombre completo.'
                      : null,
                ),
                // Muestra el correo de Firebase Authentication como dato de cuenta.
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Correo electrónico'),
                  subtitle: Text(_alumno.correo),
                  trailing: const Icon(Icons.lock_outline),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _guardando || _eligiendoFoto ? null : _guardar,
                  child: Text(_guardando ? 'Guardando…' : 'Guardar cambios'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
