// Formulario compartido para crear y modificar alumnos y tutores.
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:app_tutorias/models/modeloUsuario.dart';
import 'package:app_tutorias/models/modeloTutor.dart';
import 'package:app_tutorias/providers/controladorSesion.dart';
import 'package:app_tutorias/repositories/repositorioAutenticacion.dart';
import 'package:app_tutorias/core/widgets/camposPerfilTutor.dart';

// Devuelve true cuando se guardaron los cambios.
Future<bool?> abrirFormularioCuenta(BuildContext contexto, {Usuario? cuenta}) {
  return showDialog<bool>(
    context: contexto,
    builder: (_) => cuenta != null && cuenta.rol == Rol.tutor
        ? _CargarPerfilTutor(cuenta: cuenta)
        : FormularioCuenta(cuenta: cuenta),
  );
}

class _CargarPerfilTutor extends StatefulWidget {
  const _CargarPerfilTutor({required this.cuenta});

  final Usuario cuenta;

  @override
  State<_CargarPerfilTutor> createState() => _CargarPerfilTutorState();
}

class _CargarPerfilTutorState extends State<_CargarPerfilTutor> {
  late Future<Tutor?> _perfil;

  @override
  void initState() {
    super.initState();
    _perfil = _consultar();
  }

  Future<Tutor?> _consultar() => context
      .read<SesionProvider>()
      .cargarPerfilAdministracion(widget.cuenta.id)
      .timeout(const Duration(seconds: 10));

  @override
  Widget build(BuildContext context) => FutureBuilder<Tutor?>(
    future: _perfil,
    builder: (context, resultado) {
      if (resultado.connectionState != ConnectionState.done) {
        return const AlertDialog(
          title: Text('Cargando ficha del tutor'),
          content: LinearProgressIndicator(),
        );
      }
      if (!resultado.hasError) {
        return FormularioCuenta(cuenta: widget.cuenta, perfil: resultado.data);
      }
      final mensaje = switch (resultado.error) {
        FirebaseException(code: 'permission-denied') =>
          'Firestore rechazó la lectura de la ficha. Revisa que las reglas publicadas permitan a los administradores consultar tutores.',
        TimeoutException() || FirebaseException(code: 'unavailable') =>
          'Firestore no respondió. Verifica tu conexión e inténtalo de nuevo.',
        FormatException(:final message) => message.toString(),
        ErrorAutenticacion(:final mensaje) => mensaje,
        _ => 'Ocurrió un error al abrir la ficha del tutor.',
      };
      return AlertDialog(
        title: const Text('No se pudo abrir la ficha'),
        content: Text(mensaje),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
          FilledButton(
            onPressed: () => setState(() => _perfil = _consultar()),
            child: const Text('Reintentar'),
          ),
        ],
      );
    },
  );
}

class FormularioCuenta extends StatefulWidget {
  const FormularioCuenta({super.key, this.cuenta, this.perfil});
  final Usuario? cuenta;
  final Tutor? perfil;
  @override
  State<FormularioCuenta> createState() => _FormularioCuentaState();
}

class _FormularioCuentaState extends State<FormularioCuenta> {
  // Valida todos los campos antes de escribir en el repositorio.
  final claveFormulario = GlobalKey<FormState>();
  final nombre = TextEditingController();
  final correo = TextEditingController();
  final contrasena = TextEditingController();
  List<String> materias = [];
  List<String> horarios = [];
  final descripcion = TextEditingController();
  Rol rol = Rol.alumno;
  double puntuacion = 0;
  bool guardando = false;
  bool enviandoRestablecimiento = false;
  String? error;
  String? aviso;

  @override
  void initState() {
    super.initState();
    // Precarga los datos existentes conservando la contraseña privada.
    final cuenta = widget.cuenta;
    final perfil = widget.perfil;
    nombre.text = cuenta?.nombre ?? '';
    correo.text = cuenta?.correo ?? '';
    rol = cuenta?.rol ?? Rol.alumno;
    materias = perfil?.materias ?? [];
    horarios = perfil?.horariosDisponibles ?? [];
    descripcion.text = perfil?.descripcion ?? '';
    puntuacion = perfil?.calificacion ?? 0;
  }

  @override
  void dispose() {
    // Libera los controladores al cerrar el formulario.
    for (final controlador in [nombre, correo, contrasena, descripcion]) {
      controlador.dispose();
    }
    super.dispose();
  }

  // Limpia espacios y duplicados; borrar texto elimina una materia o un horario.
  Future<void> guardar() async {
    if (guardando || !claveFormulario.currentState!.validate()) {
      return;
    }
    setState(() {
      guardando = true;
      error = null;
    });
    try {
      // Usa identificadores diferentes a los del registro público.
      final id =
          widget.cuenta?.id ?? 'admin-${DateTime.now().microsecondsSinceEpoch}';
      final usuario = Usuario(
        id: id,
        nombre: nombre.text.trim(),
        correo: correo.text.trim(),
        rol: rol,
      );
      final perfil = rol == Rol.tutor
          ? Tutor(
              id: id,
              nombre: usuario.nombre,
              materias: materias,
              calificacion: puntuacion,
              horariosDisponibles: horarios,
              descripcion: descripcion.text.trim(),
              foto: widget.perfil?.foto ?? '',
            )
          : null;
      await context.read<SesionProvider>().guardarCuenta(
        usuario,
        contrasena.text,
        perfil,
        crear: widget.cuenta == null,
      );
      if (mounted) {
        Navigator.pop(context, true);
      }
    } on ErrorAutenticacion catch (fallo) {
      if (mounted) {
        setState(() {
          error = fallo.mensaje;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          error = 'No se pudo guardar la cuenta.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          guardando = false;
        });
      }
    }
  }

  // Reutiliza el formato y las validaciones básicas de cada campo.
  Widget campo(
    String etiqueta,
    TextEditingController controlador, {
    bool obligatorio = true,
    bool secreto = false,
    bool editable = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controlador,
        enabled: !guardando,
        readOnly: !editable,
        obscureText: secreto,
        decoration: InputDecoration(labelText: etiqueta),
        validator: (valor) => obligatorio && (valor ?? '').trim().isEmpty
            ? 'Completa este campo.'
            : null,
      ),
    );
  }

  Future<void> enviarRestablecimiento() async {
    setState(() {
      enviandoRestablecimiento = true;
      aviso = null;
      error = null;
    });
    try {
      await context.read<SesionProvider>().enviarRestablecimientoAdministracion(
        correo.text,
      );
      if (mounted) {
        setState(() => aviso = 'Solicitud de restablecimiento enviada.');
      }
    } on ErrorAutenticacion catch (fallo) {
      if (mounted) setState(() => error = fallo.mensaje);
    } finally {
      if (mounted) setState(() => enviandoRestablecimiento = false);
    }
  }

  @override
  Widget build(BuildContext contexto) {
    final editandoFirebase =
        widget.cuenta != null &&
        contexto.read<SesionProvider>().gestionCuentaFirebase;
    return AlertDialog(
      title: Text(widget.cuenta == null ? 'Crear cuenta' : 'Modificar cuenta'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Form(
            key: claveFormulario,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                campo('Nombre completo', nombre),
                campo(
                  'Correo electrónico',
                  correo,
                  editable: !editandoFirebase,
                ),
                if (editandoFirebase)
                  TextButton(
                    onPressed: guardando || enviandoRestablecimiento
                        ? null
                        : enviarRestablecimiento,
                    child: const Text('Enviar enlace para cambiar contraseña'),
                  )
                else
                  campo(
                    widget.cuenta == null
                        ? 'Contraseña (mínimo 8 caracteres)'
                        : 'Nueva contraseña (vacío conserva la actual)',
                    contrasena,
                    obligatorio: widget.cuenta == null,
                    secreto: true,
                  ),
                // El rol se elige al crear; editar conserva la relación con las solicitudes.
                DropdownButtonFormField<Rol>(
                  initialValue: rol,
                  decoration: const InputDecoration(labelText: 'Rol'),
                  items: [
                    for (final opcion in [Rol.alumno, Rol.tutor])
                      DropdownMenuItem(
                        value: opcion,
                        child: Text(opcion.etiqueta),
                      ),
                  ],
                  onChanged: guardando || widget.cuenta != null
                      ? null
                      : (valor) => setState(() {
                          rol = valor!;
                        }),
                ),
                if (rol == Rol.tutor) ...[
                  if (widget.cuenta != null && widget.perfil == null)
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Text(
                        'Esta cuenta aún no tiene ficha de tutor. Completa las materias y los horarios para crearla.',
                      ),
                    ),
                  const SizedBox(height: 16),
                  CamposPerfilTutor(
                    materias: materias,
                    horarios: horarios,
                    onMaterias: (valores) => setState(() => materias = valores),
                    onHorarios: (valores) => setState(() => horarios = valores),
                    habilitado: !guardando,
                    conservarMateriasAnteriores: widget.cuenta != null,
                  ),
                  campo('Descripción', descripcion, obligatorio: false),
                  Text('Puntuación: ${puntuacion.toStringAsFixed(1)} de 5'),
                  // Una puntuación decimal se representa mediante estrellas completas y medias.
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var indice = 1; indice <= 5; indice++)
                        Icon(
                          indice <= puntuacion
                              ? Icons.star
                              : indice - 0.5 <= puntuacion
                              ? Icons.star_half
                              : Icons.star_border,
                          color: Colors.amber,
                        ),
                    ],
                  ),
                  Slider(
                    value: puntuacion,
                    min: 0,
                    max: 5,
                    divisions: 50,
                    label: puntuacion.toStringAsFixed(1),
                    onChanged: guardando
                        ? null
                        : (valor) => setState(() {
                            puntuacion = valor;
                          }),
                  ),
                ],
                if (error != null)
                  Text(error!, style: const TextStyle(color: Colors.red)),
                if (aviso != null) Text(aviso!),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: guardando ? null : () => Navigator.pop(contexto, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: guardando ? null : guardar,
          child: Text(guardando ? 'Guardando...' : 'Guardar'),
        ),
      ],
    );
  }
}
