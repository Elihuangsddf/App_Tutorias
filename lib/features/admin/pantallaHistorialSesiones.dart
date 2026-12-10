// Carga los componentes Material y los proveedores de la aplicación.
import 'package:flutter/material.dart';
// Permite consultar los controladores que provee la aplicación.
import 'package:provider/provider.dart';

// Comparte el formato y el modelo de las solicitudes que ya guarda TutoPar.
import '../../core/theme/temaAplicacion.dart';
// Importa el formato de fechas que usa TutoPar.
import '../../core/utils/formatoTextos.dart';
// Importa las solicitudes y sus estados.
import '../../models/modeloSolicitud.dart';
// Importa la sesión que autoriza la consulta.
import '../../providers/controladorSesion.dart';
// Importa el controlador que recupera las solicitudes.
import '../../providers/controladorSolicitudes.dart';

/// Muestra las sesiones solicitadas y el último estado registrado para cada una.
class PantallaHistorialSesiones extends StatefulWidget {
  // Acepta la clave de la pantalla de historial.
  const PantallaHistorialSesiones({super.key});

  @override
  // Crea el estado que conserva la consulta y el filtro.
  State<PantallaHistorialSesiones> createState() => _EstadoHistorialSesiones();
}

// Gestiona la carga y los controles del historial.
class _EstadoHistorialSesiones extends State<PantallaHistorialSesiones> {
  // Conserva una consulta por carga para no repetir lecturas al cambiar de filtro.
  late Future<List<Solicitud>> _historial;
  // El valor nulo permite consultar todos los estados.
  EstadoSolicitud? _filtro;

  @override
  // Inicia la carga una vez al montar la pantalla.
  void initState() {
    // Completa la inicialización de Flutter.
    super.initState();
    // Conserva la primera consulta para el constructor asíncrono.
    _historial = _consultarHistorial();
  }

  // Centraliza la lectura inicial y las actualizaciones manuales.
  Future<List<Solicitud>> _consultarHistorial() {
    // Obtiene la sesión que autoriza la consulta general.
    final sesion = context.read<SesionProvider>();
    // Lee el controlador de solicitudes del árbol de widgets.
    final solicitudes = context.read<SolicitudesProvider>();
    // Devuelve el historial tras comprobar el rol de la sesión.
    return solicitudes.cargarHistorialAdministrativo(sesion);
  }

  // Permite repetir la consulta desde el botón o desde el error.
  void _actualizar() {
    // Reemplaza la operación observada para volver a cargar.
    setState(() => _historial = _consultarHistorial());
  }

  @override
  // Construye el panel con los estados de carga, error y resultados.
  Widget build(BuildContext contexto) {
    // Devuelve la estructura principal del historial.
    return Scaffold(
      // Ubica el título y los controles de consulta en la barra superior.
      appBar: AppBar(
        // Identifica la pantalla de tutorías registradas.
        title: const Text('Historial de sesiones'),
        // Agrupa los comandos disponibles para administración.
        actions: [
          // Crea el botón que repite la consulta.
          IconButton(
            // Ejecuta una lectura nueva al pulsarlo.
            onPressed: _actualizar,
            // Explica la acción al pasar el cursor o usar accesibilidad.
            tooltip: 'Actualizar historial',
            // Representa la recarga con una flecha circular.
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      // Observa el resultado de la lectura asíncrona.
      body: FutureBuilder<List<Solicitud>>(
        // Enlaza el constructor con la consulta activa.
        future: _historial,
        // Recibe el estado y los datos de la consulta.
        builder: (contexto, resultado) {
          // Muestra el progreso mientras se recuperan los registros.
          if (resultado.connectionState != ConnectionState.done) {
            // Centra el indicador hasta que termine la lectura.
            return const Center(child: CircularProgressIndicator());
          }
          // Conserva una vía de recuperación cuando falla la consulta.
          if (resultado.hasError) {
            // Centra el aviso de error y la opción de recuperación.
            return Center(
              // Organiza el aviso y el botón de forma vertical.
              child: Column(
                // Reduce la altura del aviso a la de su contenido.
                mainAxisSize: MainAxisSize.min,
                // Agrupa el texto de error con la acción disponible.
                children: [
                  // Explica que falló la consulta del historial.
                  const Text('No se pudo cargar el historial de sesiones.'),
                  // Ofrece repetir la operación desde la misma pantalla.
                  TextButton(
                    // Vuelve a consultar con el filtro actual.
                    onPressed: _actualizar,
                    // Identifica el botón de recuperación.
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            );
          }
          // Entrega la lista recibida a la vista de resultados.
          return _construirHistorial(resultado.data!);
        },
      ),
    );
  }

  // Construye los filtros y los registros que coinciden.
  Widget _construirHistorial(List<Solicitud> historial) {
    // Filtra en memoria para conservar el orden entregado por el repositorio.
    final visibles = _filtro == null
        // Conserva todos los registros cuando el filtro está vacío.
        ? historial
        // Selecciona solo los registros con el estado elegido.
        : historial.where((sesion) => sesion.estado == _filtro).toList();

    // Centra la lista en el ancho de la pantalla.
    return Center(
      // Limita el ancho de lectura en pantallas grandes.
      child: ConstrainedBox(
        // Configura el límite de ancho para el contenido.
        constraints: const BoxConstraints(
          // Reutiliza el máximo de ancho de las demás pantallas.
          maxWidth: AppSpacing.anchoMaximoContenido,
        ),
        // Construye únicamente las tarjetas visibles al desplazarse.
        child: ListView.builder(
          // Separa la lista de los bordes de la pantalla.
          padding: const EdgeInsets.all(20),
          // Reserva una fila para filtros y otra por cada registro.
          itemCount: visibles.length + 1,
          // Construye el encabezado o el registro correspondiente al índice.
          itemBuilder: (contexto, indice) {
            // Mantiene los filtros dentro del área desplazable.
            if (indice == 0) {
              // Agrupa los filtros y el resumen de resultados.
              return Column(
                // Alinea el resumen con el comienzo de los filtros.
                crossAxisAlignment: CrossAxisAlignment.start,
                // Organiza los controles y el contador.
                children: [
                  // Distribuye los filtros en nuevas filas según el espacio.
                  Wrap(
                    // Deja espacio horizontal entre filtros.
                    spacing: 8,
                    // Separa las filas cuando los filtros se envuelven.
                    runSpacing: 8,
                    // Agrupa la opción general y las de cada estado.
                    children: [
                      // Incluye la opción que retira el filtro activo.
                      _construirFiltro(null),
                      // Recorre los estados que puede tener una solicitud.
                      for (final estado in EstadoSolicitud.values)
                        // Crea un filtro para el estado correspondiente.
                        _construirFiltro(estado),
                    ],
                  ),
                  // Separa los filtros del resumen que les corresponde.
                  const SizedBox(height: 12),
                  // Muestra el contador o el aviso de lista vacía.
                  Text(
                    // Comprueba si el filtro dejó registros visibles.
                    visibles.isEmpty
                        // Informa cuando no hay coincidencias.
                        ? 'No hay sesiones para este filtro.'
                        // Indica cuántos registros coinciden.
                        : 'Registros: ${visibles.length}',
                  ),
                  // Separa el resumen de la primera tarjeta.
                  const SizedBox(height: 12),
                ],
              );
            }
            // Descuenta la posición reservada al encabezado.
            final sesion = visibles[indice - 1];
            // Muestra el estado real y distingue horario y fecha de registro.
            return Card(
              // Organiza el título y el detalle dentro de la tarjeta.
              child: ListTile(
                // Muestra la materia y el último estado registrado.
                title: Text('${sesion.materia} · ${sesion.estado.etiqueta}'),
                // Presenta los datos del registro en líneas separadas.
                subtitle: Text(
                  // Identifica al alumno que solicitó la tutoría.
                  'Alumno: ${sesion.nombreAlumno}\n'
                  // Identifica al tutor asignado a la solicitud.
                  'Tutor: ${sesion.nombreTutor}\n'
                  // Muestra el horario registrado en la solicitud.
                  'Horario solicitado: ${sesion.horario}\n'
                  // Convierte la fecha de registro a la zona local para mostrarla.
                  'Solicitud registrada: ${Formato.fechaCorta(sesion.fecha.toLocal())}',
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // Construye un selector para un estado o para todos.
  Widget _construirFiltro(EstadoSolicitud? estado) {
    // Usa un botón de opción que refleja la selección actual.
    return ChoiceChip(
      // Usa la etiqueta del estado o el texto de la opción general.
      label: Text(estado?.etiqueta ?? 'Todas'),
      // Marca el selector que coincide con el filtro activo.
      selected: _filtro == estado,
      // Actualiza la lista visible al elegir este estado.
      onSelected: (_) => setState(() => _filtro = estado),
    );
  }
}
