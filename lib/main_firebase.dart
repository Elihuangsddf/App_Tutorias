import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'main.dart' as local;
import 'repositories/autenticacionFirebase.dart';
import 'repositories/repositorioSolicitudes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final options = DefaultFirebaseOptions.currentPlatform;
  if (options == null) {
    // Las plataformas sin configuración conservan la demostración local.
    local.main();
    return;
  }
  await Firebase.initializeApp(options: options);
  final firestore = FirebaseFirestore.instance;
  runApp(
    local.AppTutorias(
      repositorioAutenticacion: FirebaseAuthRepository(
        FirebaseAuth.instance,
        firestore,
      ),
      repositorioTutores: FirebaseTutoresRepository(firestore),
      repositorioSolicitudes: MockSolicitudesRepository(),
    ),
  );
}
