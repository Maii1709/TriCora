
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'app/tricora_app.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase before starting the application.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const TriCoraApp());
}
