/// Tutor que aparece en el catálogo.
///
/// Los horarios se guardan como texto con el formato
/// `"Lunes 08:00 - 10:00"`. Mantener este formato permite filtrar por día
/// sin agregar una clase extra en la Etapa 1.
// Define la clase que reúne los datos de un tutor.
class Tutor {
  // Define cómo se crea Tutor y qué datos recibe.
  const Tutor({
    // Solicita el identificador.
    required this.id,
    // Solicita el nombre.
    required this.nombre,
    // Solicita las materias del tutor.
    required this.materias,
    // Solicita la calificación del tutor.
    required this.calificacion,
    // Solicita los horarios disponibles.
    required this.horariosDisponibles,
    // Solicita la descripción del tutor.
    required this.descripcion,
    // Solicita la ruta de la fotografía.
    required this.foto,
    // Cierra el bloque de Tutor y termina la instrucción.
  });

  // Declara el identificador sin permitir reasignarlo.
  final String id;
  // Declara el nombre sin permitir reasignarlo.
  final String nombre;
  // Declara las materias del tutor sin permitir reasignarlo.
  final List<String> materias;
  // Declara la calificación del tutor sin permitir reasignarlo.
  final double calificacion;
  // Declara los horarios disponibles sin permitir reasignarlo.
  final List<String> horariosDisponibles;
  // Declara la descripción del tutor sin permitir reasignarlo.
  final String descripcion;

  /// Ruta de asset local o URL de Firebase Storage con la foto del tutor.
  ///
  /// Vacío significa que la interfaz muestra las iniciales del nombre.
  // Declara la ruta de la fotografía sin permitir reasignarlo.
  final String foto;

  // Convierte los datos del objeto en un mapa de claves y valores.
  Map<String, dynamic> toMap() {
    // Devuelve el mapa que relaciona cada nombre de campo con su valor.
    return {
      // Relaciona esta clave del mapa con el valor de la derecha.
      'id': id,
      // Relaciona esta clave del mapa con el valor de la derecha.
      'nombre': nombre,
      // Relaciona esta clave del mapa con el valor de la derecha.
      'materias': materias,
      // Relaciona esta clave del mapa con el valor de la derecha.
      'calificacion': calificacion,
      // Relaciona esta clave del mapa con el valor de la derecha.
      'horariosDisponibles': horariosDisponibles,
      // Relaciona esta clave del mapa con el valor de la derecha.
      'descripcion': descripcion,
      // Relaciona esta clave del mapa con el valor de la derecha.
      'foto': foto,
      // Cierra el bloque de instrucciones y termina la instrucción.
    };
    // Cierra el bloque de toMap.
  }

  // Construye un objeto Tutor a partir de un mapa de datos.
  factory Tutor.fromMap(Map<String, dynamic> mapa) {
    // Devuelve Tutor( como resultado de esta función.
    return Tutor(
      // Establece el identificador al valor indicado. Si el dato es null, usa la alternativa situada después de ??. as comprueba o convierte la referencia al tipo indicado.
      id: mapa['id'] as String? ?? '',
      // Establece el nombre al valor indicado. Si el dato es null, usa la alternativa situada después de ??. as comprueba o convierte la referencia al tipo indicado.
      nombre: _leerTexto(mapa, 'nombre'),
      // Establece las materias del tutor al valor indicado.
      materias: _listaDeTextos(mapa['materias']),
      // Establece la calificación del tutor al valor indicado. Si el dato es null, usa la alternativa situada después de ??. as comprueba o convierte la referencia al tipo indicado.
      calificacion: _leerCalificacion(mapa['calificacion']),
      // Establece los horarios disponibles al valor indicado.
      horariosDisponibles: _listaDeTextos(mapa['horariosDisponibles']),
      // Establece la descripción del tutor al valor indicado. Si el dato es null, usa la alternativa situada después de ??. as comprueba o convierte la referencia al tipo indicado.
      descripcion: _leerTexto(mapa, 'descripcion'),
      // Establece la ruta de la fotografía al valor indicado. Si el dato es null, usa la alternativa situada después de ??. as comprueba o convierte la referencia al tipo indicado.
      foto: _leerTexto(mapa, 'foto'),
      // Cierra la configuración de Tutor y termina la instrucción.
    );
    // Cierra el bloque de fromMap.
  }

  static String _leerTexto(Map<String, dynamic> mapa, String campo) {
    final valor = mapa[campo];
    if (valor == null) return '';
    if (valor is String) return valor;
    throw FormatException(
      'En la ficha de Firestore, el campo «$campo» debe ser texto.',
    );
  }

  static double _leerCalificacion(Object? valor) {
    final numero = switch (valor) {
      null => 0.0,
      num valor => valor.toDouble(),
      String valor => double.tryParse(valor.trim().replaceAll(',', '.')),
      _ => null,
    };
    if (numero == null || !numero.isFinite || numero < 0 || numero > 5) {
      throw const FormatException(
        'En la ficha de Firestore, la calificación debe ser un número entre 0 y 5.',
      );
    }
    return numero;
  }

  static List<String> _listaDeTextos(Object? valor) {
    // Comprueba (valor is! List) return const [] para decidir si se ejecuta esta parte. El signo ! afirma que ese dato no es null en este punto.
    if (valor is! List) return const [];
    // Prepara textos sin permitir reasignarlo.
    final List<String> textos = [];
    // Recorre valor y utiliza elemento para cada elemento.
    for (final elemento in valor) {
      // Agrega un elemento a textos.
      textos.add(elemento.toString());
      // Cierra el bloque de for.
    }
    // Devuelve textos como resultado de esta función.
    return textos;
    // Cierra el bloque de _listaDeTextos.
  }

  // Cierra la clase Tutor.
}
