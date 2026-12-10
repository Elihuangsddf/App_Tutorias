// Carga los controles del formulario y el proveedor de la sesión.
import 'package:flutter/material.dart';
// Permite acceder al controlador de sesión desde el formulario.
import 'package:provider/provider.dart';

// Reutiliza la apariencia y el selector de fotos del perfil del tutor.
import '../../core/theme/temaAplicacion.dart';
// Importa los avisos de éxito y error del perfil.
import '../../core/utils/mostrarAvisos.dart';
// Reutiliza el avatar que muestra fotos o iniciales.
import '../../core/widgets/avatarTutor.dart';
// Importa el modelo de la cuenta del alumno.
import '../../models/modeloUsuario.dart';
// Importa el controlador que valida y guarda la edición.
import '../../providers/controladorSesion.dart';
// Importa el error de autenticación que puede mostrar el formulario.
import '../../repositories/repositorioAutenticacion.dart';
// Importa el selector de fotos y sus mensajes de error.
import '../../repositories/repositorioFotos.dart';

/// Permite al alumno actualizar sus datos personales desde su cuenta.
class PantallaMiPerfilAlumno extends StatefulWidget {
  // Acepta un selector de fotos alternativo para las pruebas.
  const PantallaMiPerfilAlumno({super.key, this.repositorioFotos});

  // Conserva el selector alternativo cuando se proporciona.
  final RepositorioFotos? repositorioFotos;

  @override
  // Crea el estado del formulario personal.
  State<PantallaMiPerfilAlumno> createState() => _EstadoMiPerfilAlumno();
}

// Administra el borrador del alumno mientras edita su perfil.
class _EstadoMiPerfilAlumno extends State<PantallaMiPerfilAlumno> {
  // Conserva el resultado de la validación y el borrador del nombre.
  final _formulario = GlobalKey<FormState>();
  // Controla el nombre escrito y precarga su valor anterior.
  late final TextEditingController _nombre;
  // Vincula el formulario al alumno que abrió la pantalla.
  late final Usuario _alumno;
  // Mantiene la foto que se previsualiza antes de guardar.
  late String _foto;
  // Bloquea acciones simultáneas sobre el mismo borrador.
  bool _guardando = false;
  // Registra si el selector de fotos está abierto.
  bool _eligiendoFoto = false;

  @override
  // Prepara el formulario la primera vez que se monta.
  void initState() {
    // Completa la inicialización de Flutter.
    super.initState();
    // La ruta protegida garantiza que hay un alumno autenticado.
    _alumno = context.read<SesionProvider>().usuario!;
    // Precarga el nombre que tiene guardado el alumno.
    _nombre = TextEditingController(text: _alumno.nombre);
    // Inicia la vista previa con la foto guardada.
    _foto = _alumno.foto;
  }

  @override
  // Libera el estado asociado a la edición al cerrar la pantalla.
  void dispose() {
    // Libera el controlador al salir de la pantalla.
    _nombre.dispose();
    // Completa la liberación del estado de Flutter.
    super.dispose();
  }

  // Abre el selector para cambiar o quitar la foto.
  Future<void> _cambiarFoto() async {
    // Evita abrir dos selectores al tocar el botón varias veces.
    if (_eligiendoFoto || _guardando) return;
    // Usa el selector compartido, incluida la opción para quitar la foto.
    final repositorio =
        // Usa el selector del dispositivo cuando no se inyectó otro.
        widget.repositorioFotos ?? RepositorioFotosDispositivo();
    // Deshabilita las acciones de guardado mientras el selector está abierto.
    setState(() => _eligiendoFoto = true);
    // Captura fallos del selector y garantiza que se reactive el botón.
    try {
      // Espera la foto elegida o una señal de cancelación.
      final foto = await repositorio.elegirFoto(context);
      // Un valor nulo indica que el alumno cerró el selector.
      if (mounted && foto != null) setState(() => _foto = foto);
    // Recibe el error específico que reconoce el repositorio de fotos.
    } on ErrorFoto catch (error) {
      // Muestra el mensaje del selector si el formulario sigue visible.
      if (mounted) mostrarAviso(context, error.mensaje, error: true);
    // Recupera el control ante errores inesperados del dispositivo.
    } catch (_) {
      // Evita mostrar avisos sobre una pantalla que ya se cerró.
      if (mounted) {
        // Presenta un aviso cuando la selección falla.
        mostrarAviso(
          // Vincula el aviso a la pantalla activa.
          context,
          // Explica qué operación no pudo completarse.
          'No se pudo abrir el selector de fotos.',
          // Aplica el aspecto visual de un error.
          error: true,
        );
      }
    // Ejecuta la limpieza tanto al elegir como al cancelar.
    } finally {
      // Restablece los controles cuando termina el selector.
      if (mounted) setState(() => _eligiendoFoto = false);
    }
  }

  // Valida el borrador y actualiza la cuenta.
  Future<void> _guardar() async {
    // Guarda una sola vez y solo cuando el nombre es válido.
    if (_guardando || _eligiendoFoto || !_formulario.currentState!.validate()) {
      // Detiene un intento inválido o duplicado de guardar.
      return;
    }
    // Obtiene el controlador que validará la propiedad del perfil.
    final sesion = context.read<SesionProvider>();
    // Activa el estado de guardado para bloquear cambios concurrentes.
    setState(() => _guardando = true);
    // Captura el resultado de la escritura y libera el formulario al final.
    try {
      // El controlador verifica que el identificador pertenece a la sesión.
      await sesion.actualizarPerfilAlumno(_alumno.id, _nombre.text, _foto);
      // Confirma el guardado si la pantalla permanece abierta.
      if (mounted) mostrarAviso(context, 'Perfil actualizado.', exito: true);
    // Captura el rechazo de autenticación o de autorización de la cuenta.
    } on ErrorAutenticacion catch (error) {
      // Presenta el mensaje de validación que recibió el formulario.
      if (mounted) mostrarAviso(context, error.mensaje, error: true);
    // Recupera la edición ante errores que no traen mensaje de usuario.
    } catch (_) {
      // Comprueba que el formulario todavía puede mostrar el aviso.
      if (mounted) {
        // Indica que se puede repetir el intento de guardado.
        mostrarAviso(
          // Presenta el mensaje dentro de la pantalla actual.
          context,
          // Informa que falló el guardado y menciona la conexión.
          'No se pudo guardar tu perfil. Revisa tu conexión.',
          // Identifica el aviso como un error.
          error: true,
        );
      }
    // Restablece la edición aun si la operación falla.
    } finally {
      // Reactiva el formulario si el alumno todavía está en esta pantalla.
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  // Construye el formulario y su vista previa.
  Widget build(BuildContext contexto) {
    // Mantiene el formulario legible en teléfonos y navegadores de escritorio.
    return Scaffold(
      // Identifica la pantalla como el perfil personal.
      appBar: AppBar(title: const Text('Mi perfil')),
      // Centra el formulario dentro del área disponible.
      body: Center(
        // Limita el ancho del formulario en escritorio.
        child: ConstrainedBox(
          // Configura el límite de ancho del contenedor.
          constraints: const BoxConstraints(
            // Usa el mismo ancho máximo que otras pantallas de TutoPar.
            maxWidth: AppSpacing.anchoMaximoContenido,
          ),
          // Agrupa los campos para validarlos antes de guardar.
          child: Form(
            // Vincula el formulario con la operación de validación.
            key: _formulario,
            // Permite desplazar el formulario en pantallas pequeñas.
            child: ListView(
              // Mantiene separación uniforme respecto de los bordes.
              padding: const EdgeInsets.all(24),
              // Ordena el avatar, los datos de la cuenta y las acciones.
              children: [
                // Previsualiza la foto local antes de guardar.
                Center(
                  // Representa el borrador con una foto circular.
                  child: AvatarTutor(
                    // Usa el nombre escrito para calcular las iniciales.
                    nombre: _nombre.text,
                    // Entrega la foto que se eligió para la vista previa.
                    foto: _foto,
                    // Usa un avatar grande para revisar la foto antes de guardar.
                    tamano: 104,
                  ),
                ),
                // Centra la acción de fotografía debajo del avatar.
                Center(
                  // Crea el botón que abre el selector de foto.
                  child: TextButton.icon(
                    // Impide abrir el selector durante otra operación.
                    onPressed: _guardando || _eligiendoFoto
                        // Deshabilita temporalmente el botón.
                        ? null
                        // Abre el selector cuando el formulario está disponible.
                        : _cambiarFoto,
                    // Identifica el cambio de foto con un icono de cámara.
                    icon: const Icon(Icons.photo_camera_outlined),
                    // Explica la acción del botón de fotografía.
                    label: const Text('Cambiar foto'),
                  ),
                ),
                // Separa las acciones del avatar del campo del nombre.
                const SizedBox(height: 20),
                // Edita el nombre que aparecerá en solicitudes nuevas.
                TextFormField(
                  // Vincula el campo al controlador del borrador.
                  controller: _nombre,
                  // Bloquea el nombre mientras se guardan los cambios.
                  enabled: !_guardando,
                  // Aplica el límite de nombre que usa la aplicación.
                  maxLength: 100,
                  // Sugiere una mayúscula al inicio de cada palabra.
                  textCapitalization: TextCapitalization.words,
                  // Configura la etiqueta que identifica este campo.
                  decoration: const InputDecoration(
                    // Solicita el nombre completo del alumno.
                    labelText: 'Nombre completo',
                  ),
                  // Redibuja las iniciales al cambiar el nombre.
                  onChanged: (_) => setState(() {}),
                  // Comprueba si el nombre se quedó vacío después de quitar espacios.
                  validator: (valor) => (valor ?? '').trim().isEmpty
                      // Indica al alumno cómo corregir un nombre vacío.
                      ? 'Escribe tu nombre completo.'
                      // Confirma que el nombre puede guardarse cuando tiene contenido.
                      : null,
                ),
                // Muestra el correo de Firebase Authentication como dato de cuenta.
                ListTile(
                  // Alinea la información de la cuenta con el resto del formulario.
                  contentPadding: EdgeInsets.zero,
                  // Identifica la dirección de correo de la cuenta de acceso.
                  title: const Text('Correo electrónico'),
                  // Muestra el correo recuperado al iniciar sesión.
                  subtitle: Text(_alumno.correo),
                  // Señala que el correo es de solo lectura.
                  trailing: const Icon(Icons.lock_outline),
                ),
                // Separa los datos de la cuenta de la acción de guardar.
                const SizedBox(height: 16),
                // Presenta la acción principal del formulario.
                FilledButton(
                  // Permite guardar cuando el selector y el envío están inactivos.
                  onPressed: _guardando || _eligiendoFoto ? null : _guardar,
                  // Muestra el progreso o el texto de la acción disponible.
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
