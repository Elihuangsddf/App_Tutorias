// Importa dart:async para utilizar sus componentes y clases.
import 'dart:async';

// Importa package:flutter/foundation.dart para utilizar sus componentes y clases.
import 'package:flutter/foundation.dart';

// Importa modeloSolicitud.dart para utilizar sus componentes y clases.
import 'package:app_tutorias/models/modeloSolicitud.dart';
// Importa modeloUsuario.dart para utilizar sus componentes y clases.
import 'package:app_tutorias/models/modeloUsuario.dart';
// Importa repositorioSolicitudes.dart para utilizar sus componentes y clases.
import 'package:app_tutorias/repositories/repositorioSolicitudes.dart';
// Importa controladorSesion.dart para utilizar sus componentes y clases.
import 'package:app_tutorias/providers/controladorSesion.dart';

// Gestiona las solicitudes y comprueba qué cuenta puede modificarlas.
class SolicitudesProvider extends ChangeNotifier {
  // Crea el objeto o la llamada SolicitudesProvider.
  SolicitudesProvider(this._repositorio);

  // Guarda el repositorio de autenticación o solicitudes.
  final SolicitudesRepository _repositorio;

  // Guarda el usuario de la sesión.
  Usuario? _usuario;
  // Prepara solicitudes.
  List<Solicitud> _solicitudes = [];
  // Prepara el indicador de operación en curso.
  bool _cargando = false;
  // Guarda el mensaje de error que mostrará la pantalla.
  String? _error;

  // Permite consultar solicitudes sin modificarlo directamente.
  List<Solicitud> get solicitudes {
    // Devuelve List<Solicitud>.unmodifiable(_solicitudes) como resultado de la función.
    return List<Solicitud>.unmodifiable(_solicitudes);
    // Cierra el bloque de instrucciones o la definición.
  }

  // Permite consultar si se muestra la carga sin modificarlo directamente.
  bool get cargando {
    // Devuelve _cargando como resultado de la función.
    return _cargando;
    // Cierra el bloque de instrucciones o la definición.
  }

  // Permite consultar error sin modificarlo directamente.
  String? get error {
    // Devuelve _error como resultado de la función.
    return _error;
    // Cierra el bloque de instrucciones o la definición.
  }

  // Permite consultar el rol guardado en la cuenta sin modificarlo directamente.
  Rol? get rol {
    // Devuelve el rol de la cuenta; si no hay sesión devuelve null.
    return _usuario?.rol;
    // Cierra el bloque de instrucciones o la definición.
  }

  // Permite consultar el usuario autenticado sin modificarlo directamente.
  Usuario? get usuario {
    // Devuelve la cuenta que está autenticada actualmente.
    return _usuario;
    // Cierra el bloque de instrucciones o la definición.
  }

  // Limpia las solicitudes anteriores y carga las que corresponden a la cuenta actual.
  void actualizarSesion(SesionProvider sesion) {
    // Comprueba (_usuario?.id == sesion.usuario?.id && antes de ejecutar el bloque.
    if (_usuario?.id == sesion.usuario?.id &&
        // Completa la operación utilizando _usuario?.rol == sesion.usuario?.rol) {.
        _usuario?.rol == sesion.usuario?.rol) {
      // Usa el nombre recién guardado al crear solicitudes sin recargar el historial.
      _usuario = sesion.usuario;
      // Termina la función sin ejecutar las instrucciones siguientes.
      return;
      // Cierra el bloque de instrucciones o la definición.
    }

    // Actualiza el usuario de la sesión con el valor indicado.
    _usuario = sesion.usuario;
    // Actualiza solicitudes con el valor indicado.
    _solicitudes = [];
    // Actualiza el mensaje de error que mostrará la pantalla con el valor indicado.
    _error = null;
    // Actualiza el indicador de operación en curso con el valor indicado.
    _cargando = false;

    // Comprueba (_usuario != null && antes de ejecutar el bloque.
    if (_usuario != null &&
        // Define la función que se ejecuta con los argumentos indicados.
        (_usuario!.rol == Rol.alumno || _usuario!.rol == Rol.tutor)) {
      // Crea el objeto o la llamada unawaited.
      unawaited(cargar());
      // Ejecuta esta alternativa cuando la condición anterior no se cumplió.
    } else {
      // Avisa a las pantallas que el estado compartido cambió.
      notifyListeners();
      // Cierra el bloque de instrucciones o la definición.
    }
    // Cierra el bloque de instrucciones o la definición.
  }

  /// Consulta el historial institucional sin modificar la bandeja personal.
  Future<List<Solicitud>> cargarHistorialAdministrativo(
    // Recibe la sesión que solicita el historial general.
    SesionProvider sesion,
  ) async {
    // Conserva la cuenta que autorizó iniciar la lectura.
    final administrador = sesion.usuario;
    // Valida el rol antes de iniciar una lectura de toda la colección.
    if (administrador?.rol != Rol.administrador) {
      // Rechaza la consulta antes de pedir datos al repositorio.
      throw StateError('Se requiere una sesión administrativa.');
    }
    // Recupera todos los estados registrados para administración.
    final historial = await _repositorio.listarHistorial();
    // Protege el resultado si la cuenta cambia mientras se consulta Firestore.
    if (!identical(administrador, sesion.usuario)) {
      // Descarta el historial si la sesión cambió durante la lectura.
      throw StateError('La sesión administrativa cambió durante la consulta.');
    }
    // Entrega los registros a la pantalla administrativa.
    return historial;
  }

  // Carga únicamente las solicitudes del alumno o tutor de la sesión.
  Future<void> cargar() async {
    // Prepara el usuario autenticado.
    final usuario = _usuario;
    // Comprueba (usuario == null || antes de ejecutar el bloque.
    if (usuario == null ||
        // Define la función que se ejecuta con los argumentos indicados.
        (usuario.rol != Rol.alumno && usuario.rol != Rol.tutor)) {
      // Actualiza solicitudes con el valor indicado.
      _solicitudes = [];
      // Avisa a las pantallas que el estado compartido cambió.
      notifyListeners();
      // Termina la función sin ejecutar las instrucciones siguientes.
      return;
      // Cierra el bloque de instrucciones o la definición.
    }

    // Actualiza el indicador de operación en curso con el valor indicado.
    _cargando = true;
    // Actualiza el mensaje de error que mostrará la pantalla con el valor indicado.
    _error = null;
    // Avisa a las pantallas que el estado compartido cambió.
    notifyListeners();

    // Intenta ejecutar la operación y permite controlar sus errores.
    try {
      // Guarda las solicitudes recibidas del repositorio.
      List<Solicitud> solicitudesCargadas;
      // Comprueba (usuario.rol == Rol.alumno) antes de ejecutar el bloque.
      if (usuario.rol == Rol.alumno) {
        // Actualiza las solicitudes recibidas del repositorio con el valor indicado.
        solicitudesCargadas = await _repositorio.listarPorAlumno(usuario.id);
        // Ejecuta esta alternativa cuando la condición anterior no se cumplió.
      } else {
        // Actualiza las solicitudes recibidas del repositorio con el valor indicado.
        solicitudesCargadas = await _repositorio.listarPorTutor(usuario.id);
        // Cierra el bloque de instrucciones o la definición.
      }
      // Descarta el resultado si la sesión cambió mientras se consultaban los datos.
      if (_usuario?.id != usuario.id) {
        // Termina la función sin ejecutar las instrucciones siguientes.
        return;
        // Cierra el bloque de instrucciones o la definición.
      }
      // Actualiza solicitudes con el valor indicado.
      _solicitudes = solicitudesCargadas;
      // Captura un fallo inesperado y prepara un mensaje controlado.
    } catch (_) {
      // Descarta el resultado si la sesión cambió mientras se consultaban los datos.
      if (_usuario?.id != usuario.id) {
        // Termina la función sin ejecutar las instrucciones siguientes.
        return;
        // Cierra el bloque de instrucciones o la definición.
      }
      // Actualiza el mensaje de error que mostrará la pantalla con el valor indicado.
      _error = 'No se pudieron cargar las solicitudes. Intenta de nuevo.';
      // Finaliza el estado de carga tanto si la operación funcionó como si falló.
    } finally {
      // Actualiza la carga únicamente si esta operación todavía pertenece a la sesión actual.
      if (_usuario?.id == usuario.id) {
        // Actualiza el indicador de operación en curso con el valor indicado.
        _cargando = false;
        // Avisa a las pantallas que el estado compartido cambió.
        notifyListeners();
        // Cierra el bloque de instrucciones o la definición.
      }
      // Cierra el bloque de instrucciones o la definición.
    }
    // Cierra el bloque de instrucciones o la definición.
  }

  // Crea una solicitud a nombre del alumno autenticado.
  Future<bool> crearSolicitud({
    // Recibe id tutor con tipo String.
    required String idTutor,
    // Recibe nombre tutor con tipo String.
    required String nombreTutor,
    // Recibe materia con tipo String.
    required String materia,
    // Recibe horario con tipo String.
    required String horario,
    // Recibe el mensaje de error con tipo String.
    required String mensaje,
    // Termina los parámetros y abre una función asíncrona.
  }) async {
    // Prepara el usuario autenticado.
    final usuario = _usuario;
    // Comprueba (usuario == null || usuario.rol != Rol.alumno) antes de ejecutar el bloque.
    if (usuario == null || usuario.rol != Rol.alumno) {
      // Actualiza el mensaje de error que mostrará la pantalla con el valor indicado.
      _error = 'Solo un alumno puede crear solicitudes.';
      // Avisa a las pantallas que el estado compartido cambió.
      notifyListeners();
      // Devuelve false para indicar el resultado de la operación.
      return false;
      // Cierra el bloque de instrucciones o la definición.
    }

    // Actualiza el indicador de operación en curso con el valor indicado.
    _cargando = true;
    // Actualiza el mensaje de error que mostrará la pantalla con el valor indicado.
    _error = null;
    // Avisa a las pantallas que el estado compartido cambió.
    notifyListeners();

    // Intenta ejecutar la operación y permite controlar sus errores.
    try {
      // Espera a que termine la operación indicada antes de continuar.
      await _repositorio.crear(
        // Crea el objeto o la llamada Solicitud.
        Solicitud(
          // Configura el identificador de la cuenta.
          id: '',
          // Configura id alumno.
          idAlumno: usuario.id,
          // Configura id tutor.
          idTutor: idTutor,
          // Configura nombre alumno.
          nombreAlumno: usuario.nombre,
          // Configura nombre tutor.
          nombreTutor: nombreTutor,
          // Configura materia.
          materia: materia,
          // Configura horario.
          horario: horario,
          // Configura el mensaje de error.
          mensaje: mensaje,
          // Configura estado.
          estado: EstadoSolicitud.pendiente,
          // Configura fecha.
          fecha: DateTime.now(),
          // Cierra los argumentos de la operación actual.
        ),
        // Cierra los argumentos de la operación actual.
      );
      // La solicitud ya quedó guardada. Si solo falla la actualización de la lista,
      // no se informa como error de envío para evitar que el alumno la duplique.
      try {
        final solicitudesCargadas = await _repositorio.listarPorAlumno(
          usuario.id,
        );
        if (_usuario?.id != usuario.id) {
          return false;
        }
        _solicitudes = solicitudesCargadas;
      } catch (_) {
        if (_usuario?.id != usuario.id) {
          return false;
        }
      }
      return true;
      // Captura un fallo inesperado y prepara un mensaje controlado.
    } catch (_) {
      // Descarta el resultado si la sesión cambió mientras se consultaban los datos.
      if (_usuario?.id != usuario.id) {
        // Devuelve false para indicar el resultado de la operación.
        return false;
        // Cierra el bloque de instrucciones o la definición.
      }
      // Actualiza el mensaje de error que mostrará la pantalla con el valor indicado.
      _error = 'No se pudo enviar la solicitud. Intenta de nuevo.';
      // Devuelve false para indicar el resultado de la operación.
      return false;
      // Finaliza el estado de carga tanto si la operación funcionó como si falló.
    } finally {
      // Actualiza la carga únicamente si esta operación todavía pertenece a la sesión actual.
      if (_usuario?.id == usuario.id) {
        // Actualiza el indicador de operación en curso con el valor indicado.
        _cargando = false;
        // Avisa a las pantallas que el estado compartido cambió.
        notifyListeners();
        // Cierra el bloque de instrucciones o la definición.
      }
      // Cierra el bloque de instrucciones o la definición.
    }
    // Cierra el bloque de instrucciones o la definición.
  }

  // Solicita cambiar el estado a aceptada.
  Future<void> aceptar(String idSolicitud) {
    // Devuelve _cambiarEstado(idSolicitud, EstadoSolicitud.aceptada) como resultado de la función.
    return _cambiarEstado(idSolicitud, EstadoSolicitud.aceptada);
    // Cierra el bloque de instrucciones o la definición.
  }

  // Solicita cambiar el estado a rechazada.
  Future<void> rechazar(String idSolicitud) {
    // Devuelve _cambiarEstado(idSolicitud, EstadoSolicitud.rechazada) como resultado de la función.
    return _cambiarEstado(idSolicitud, EstadoSolicitud.rechazada);
    // Cierra el bloque de instrucciones o la definición.
  }

  // Permite que el alumno retire una solicitud que todavía está pendiente.
  Future<void> cancelar(String idSolicitud) {
    // Expone la acción de cancelación al panel.
    // Registra la solicitud como cancelada mediante el flujo común de cambios.
    return _cambiarEstado(
      idSolicitud,
      EstadoSolicitud.cancelada,
    ); // Reutiliza las validaciones comunes.
    // Cierra el bloque de cancelar.
  }

  // Comprueba que el tutor sea propietario antes de responder una solicitud.
  Future<void> _cambiarEstado(
    // Recibe id solicitud con tipo String.
    String idSolicitud,
    // Recibe estado con tipo EstadoSolicitud.
    EstadoSolicitud estado,
    // Termina los parámetros y abre una función asíncrona.
  ) async {
    // Prepara el usuario autenticado.
    final usuario = _usuario;
    // Detecta si el cambio solicitado es una cancelación del alumno.
    final esCancelacion =
        estado ==
        EstadoSolicitud
            .cancelada; // Distingue una cancelación de una respuesta del tutor.
    // Exige rol de alumno para cancelar y de tutor para responder.
    final rolRequerido = esCancelacion
        ? Rol.alumno
        : Rol.tutor; // Define qué rol puede realizar el cambio.
    // Comprueba que el usuario autenticado tenga el rol que puede ejecutar la acción.
    if (usuario == null || usuario.rol != rolRequerido) {
      // Actualiza el mensaje de error que mostrará la pantalla con el valor indicado.
      _error =
          esCancelacion // Elige un mensaje que corresponda al rol requerido.
          ? 'Solo un alumno puede cancelar una solicitud.' // Explica el requisito para cancelar.
          : 'Solo un tutor puede responder solicitudes.'; // Explica el requisito para responder.
      // Avisa a las pantallas que el estado compartido cambió.
      notifyListeners();
      // Termina la función sin ejecutar las instrucciones siguientes.
      return;
      // Cierra el bloque de instrucciones o la definición.
    }
    Solicitud?
    solicitudObjetivo; // Guarda la solicitud propia que se intenta modificar.
    // Recorre los elementos de la lista indicada para comprobar o preparar cada uno.
    for (final solicitud in _solicitudes) {
      // Comprueba la propiedad del alumno al cancelar o del tutor al responder.
      final idPropietario =
          esCancelacion // Determina quién es propietario según la acción.
          ? solicitud
                .idAlumno // El alumno propietario cancela su solicitud.
          : solicitud.idTutor; // El tutor propietario responde la solicitud.
      // Busca una solicitud propia con el identificador solicitado.
      if (solicitud.id == idSolicitud && idPropietario == usuario.id) {
        // Verifica identificador y propietario.
        // Guarda la solicitud encontrada para validar su estado.
        solicitudObjetivo = solicitud;
        // Termina este caso o recorrido y continúa después de él.
        break;
        // Cierra el bloque de instrucciones o la definición.
      }
      // Cierra el bloque de instrucciones o la definición.
    }
    if (solicitudObjetivo == null) {
      // Rechaza cambios sobre solicitudes ajenas o inexistentes.
      // Actualiza el mensaje de error que mostrará la pantalla con el valor indicado.
      _error =
          esCancelacion // Elige el mensaje de propiedad correspondiente.
          ? 'No puedes cancelar una solicitud de otro alumno.' // Informa que no pertenece al alumno actual.
          : 'No puedes modificar una solicitud de otro tutor.'; // Informa que no pertenece al tutor actual.
      // Avisa a las pantallas que el estado compartido cambió.
      notifyListeners();
      // Termina la función sin ejecutar las instrucciones siguientes.
      return;
      // Cierra el bloque de instrucciones o la definición.
    }

    // Impide cancelar solicitudes que ya fueron aceptadas o rechazadas.
    if (esCancelacion && // Aplica la validación solo al flujo de cancelación.
        solicitudObjetivo.estado != EstadoSolicitud.pendiente) {
      // Permite cancelar solo solicitudes pendientes.
      // Informa que únicamente se puede retirar una solicitud pendiente.
      _error = 'Solo puedes cancelar solicitudes pendientes.';
      // Avisa a las pantallas que cambió el mensaje de error.
      notifyListeners();
      // Termina sin modificar la solicitud.
      return;
    }
    // Actualiza el indicador de operación en curso con el valor indicado.
    _cargando = true;
    // Actualiza el mensaje de error que mostrará la pantalla con el valor indicado.
    _error = null;
    // Avisa a las pantallas que el estado compartido cambió.
    notifyListeners();

    // Intenta ejecutar la operación y permite controlar sus errores.
    try {
      // Espera a que termine la operación indicada antes de continuar.
      await _repositorio.cambiarEstado(idSolicitud, estado);
      // Descarta el resultado si la sesión cambió mientras se consultaban los datos.
      if (_usuario?.id != usuario.id) {
        // Termina la función sin ejecutar las instrucciones siguientes.
        return;
        // Cierra el bloque de instrucciones o la definición.
      }
      // Espera a que termine la operación indicada antes de continuar.
      await cargar();
      // Captura un fallo inesperado y prepara un mensaje controlado.
    } catch (_) {
      // Descarta el resultado si la sesión cambió mientras se consultaban los datos.
      if (_usuario?.id != usuario.id) {
        // Termina la función sin ejecutar las instrucciones siguientes.
        return;
        // Cierra el bloque de instrucciones o la definición.
      }
      // Actualiza el mensaje de error que mostrará la pantalla con el valor indicado.
      _error = 'No se pudo actualizar la solicitud. Intenta de nuevo.';
      // El estado pudo cambiar en otro dispositivo (por ejemplo, el tutor respondió
      // mientras el alumno cancelaba): se actualiza la lista para mostrar el estado real.
      await _actualizarListaSilenciosa(usuario);
      // Finaliza el estado de carga tanto si la operación funcionó como si falló.
    } finally {
      // Actualiza la carga únicamente si esta operación todavía pertenece a la sesión actual.
      if (_usuario?.id == usuario.id) {
        // Actualiza el indicador de operación en curso con el valor indicado.
        _cargando = false;
        // Avisa a las pantallas que el estado compartido cambió.
        notifyListeners();
        // Cierra el bloque de instrucciones o la definición.
      }
      // Cierra el bloque de instrucciones o la definición.
    }
    // Cierra el bloque de instrucciones o la definición.
  }

  // Vuelve a consultar las solicitudes sin tocar el mensaje de error ni el indicador de carga.
  Future<void> _actualizarListaSilenciosa(Usuario usuario) async {
    try {
      final solicitudesCargadas = usuario.rol == Rol.alumno
          ? await _repositorio.listarPorAlumno(usuario.id)
          : await _repositorio.listarPorTutor(usuario.id);
      if (_usuario?.id == usuario.id) {
        _solicitudes = solicitudesCargadas;
      }
    } catch (_) {
      // Si tampoco se puede consultar, se conserva la lista actual.
    }
  }

  // Cierra el bloque de instrucciones o la definición.
}
