// Carga los componentes Material y los proveedores de la aplicación.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// Comparte el formato y el modelo de las solicitudes que ya guarda TutoPar.
import '../../core/theme/temaAplicacion.dart';
import '../../core/utils/formatoTextos.dart';
import '../../models/modeloSolicitud.dart';
import '../../providers/controladorSesion.dart';
import '../../providers/controladorSolicitudes.dart';

/// Muestra las sesiones solicitadas y el último estado registrado para cada una.
class PantallaHistorialSesiones extends StatefulWidget {
  const PantallaHistorialSesiones({super.key});

  @override
  State<PantallaHistorialSesiones> createState() => _EstadoHistorialSesiones();
}

class _EstadoHistorialSesiones extends State<PantallaHistorialSesiones> {
  // Conserva una consulta por carga para no repetir lecturas al cambiar de filtro.
  late Future<List<Solicitud>> _historial;
  // El valor nulo permite consultar todos los estados.
  EstadoSolicitud? _filtro;

  @override
  void initState() {
    super.initState();
    _historial = _consultarHistorial();
  }

  Future<List<Solicitud>> _consultarHistorial() {
    final sesion = context.read<SesionProvider>();
    final solicitudes = context.read<SolicitudesProvider>();
    return solicitudes.cargarHistorialAdministrativo(sesion);
  }

  void _actualizar() {
    setState(() => _historial = _consultarHistorial());
  }

  @override
  Widget build(BuildContext contexto) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial de sesiones'),
        actions: [
          IconButton(
            onPressed: _actualizar,
            tooltip: 'Actualizar historial',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: FutureBuilder<List<Solicitud>>(
        future: _historial,
        builder: (contexto, resultado) {
          // Muestra el progreso mientras se recuperan los registros.
          if (resultado.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          // Conserva una vía de recuperación cuando falla la consulta.
          if (resultado.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('No se pudo cargar el historial de sesiones.'),
                  TextButton(
                    onPressed: _actualizar,
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            );
          }
          return _construirHistorial(resultado.data!);
        },
      ),
    );
  }

  Widget _construirHistorial(List<Solicitud> historial) {
    // Filtra en memoria para conservar el orden entregado por el repositorio.
    final visibles = _filtro == null
        ? historial
        : historial.where((sesion) => sesion.estado == _filtro).toList();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: AppSpacing.anchoMaximoContenido,
        ),
        // Construye únicamente las tarjetas visibles al desplazarse.
        child: ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: visibles.length + 1,
          itemBuilder: (contexto, indice) {
            // Mantiene los filtros dentro del área desplazable.
            if (indice == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _construirFiltro(null),
                      for (final estado in EstadoSolicitud.values)
                        _construirFiltro(estado),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    visibles.isEmpty
                        ? 'No hay sesiones para este filtro.'
                        : 'Registros: ${visibles.length}',
                  ),
                  const SizedBox(height: 12),
                ],
              );
            }
            final sesion = visibles[indice - 1];
            // Muestra el estado real y distingue horario y fecha de registro.
            return Card(
              child: ListTile(
                title: Text('${sesion.materia} · ${sesion.estado.etiqueta}'),
                subtitle: Text(
                  'Alumno: ${sesion.nombreAlumno}\n'
                  'Tutor: ${sesion.nombreTutor}\n'
                  'Horario solicitado: ${sesion.horario}\n'
                  'Solicitud registrada: ${Formato.fechaCorta(sesion.fecha.toLocal())}',
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _construirFiltro(EstadoSolicitud? estado) {
    return ChoiceChip(
      label: Text(estado?.etiqueta ?? 'Todas'),
      selected: _filtro == estado,
      onSelected: (_) => setState(() => _filtro = estado),
    );
  }
}
