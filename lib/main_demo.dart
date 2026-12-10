// Entrada alternativa para la demostración local.
//
// Ejecuta la aplicación con los repositorios en memoria, sin Firebase.
// Útil cuando se quiere mostrar el módulo de tutores completo (foto y
// edición de perfil) sin depender de la red ni de las reglas de Firestore.
//
// Uso: flutter run -d edge -t lib/main_demo.dart
import 'package:flutter/widgets.dart';

import 'main.dart' as aplicacion;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  aplicacion.iniciarDemostracion();
}
