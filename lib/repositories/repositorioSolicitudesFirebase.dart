// Importa Cloud Firestore para guardar y consultar las solicitudes.
import 'package:cloud_firestore/cloud_firestore.dart';

// Importa el modelo y el contrato de solicitudes.
import 'package:app_tutorias/models/modeloSolicitud.dart';
import 'package:app_tutorias/repositories/repositorioSolicitudes.dart';

/// Implementación de [SolicitudesRepository] sobre Cloud Firestore.
///
/// Cada solicitud es un documento de la colección `solicitudes`. La fecha se
/// guarda como texto ISO 8601 para que el modelo existente la pueda leer sin
/// cambiar y para evitar índices compuestos al ordenar en el cliente.
class FirestoreSolicitudesRepository implements SolicitudesRepository {
  FirestoreSolicitudesRepository(FirebaseFirestore db)
    : _coleccion = db.collection('solicitudes');

  final CollectionReference<Map<String, dynamic>> _coleccion;

  @override
  Future<Solicitud> crear(Solicitud solicitud) async {
    final referencia = _coleccion.doc();
    final nueva = Solicitud(
      id: referencia.id,
      idAlumno: solicitud.idAlumno,
      idTutor: solicitud.idTutor,
      nombreAlumno: solicitud.nombreAlumno,
      nombreTutor: solicitud.nombreTutor,
      materia: solicitud.materia,
      horario: solicitud.horario,
      mensaje: solicitud.mensaje,
      estado: solicitud.estado,
      fecha: solicitud.fecha,
    );
    await referencia.set(nueva.toMap());
    return nueva;
  }

  @override
  Future<List<Solicitud>> listarPorAlumno(String idAlumno) async {
    final datos = await _coleccion.where('idAlumno', isEqualTo: idAlumno).get();
    return _ordenar(datos);
  }

  @override
  Future<List<Solicitud>> listarPorTutor(String idTutor) async {
    final datos = await _coleccion.where('idTutor', isEqualTo: idTutor).get();
    return _ordenar(datos);
  }

  @override
  // Consulta las solicitudes registradas para el historial administrativo.
  Future<List<Solicitud>> listarHistorial() async {
    // Las reglas vigentes permiten esta consulta general al administrador.
    final datos = await _coleccion.get(const GetOptions(source: Source.server));
    // Reutiliza el orden cronológico y la normalización de los documentos.
    return _ordenar(datos);
  }

  @override
  Future<void> cambiarEstado(String idSolicitud, EstadoSolicitud estado) async {
    await _coleccion.doc(idSolicitud).update({'estado': estado.valor});
  }

  // La más reciente primero, igual que el repositorio en memoria.
  List<Solicitud> _ordenar(QuerySnapshot<Map<String, dynamic>> datos) {
    final solicitudes = datos.docs
        .map(
          (documento) =>
              Solicitud.fromMap({...documento.data(), 'id': documento.id}),
        )
        .toList();
    solicitudes.sort((primera, segunda) {
      return segunda.fecha.compareTo(primera.fecha);
    });
    return List<Solicitud>.unmodifiable(solicitudes);
  }
}
