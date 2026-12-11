
import 'package:flutter/material.dart';

import '../core/theme/tricora_theme.dart';
import '../features/auth/presentation/welcome_page.dart';

class TriCoraApp extends StatelessWidget {
  const TriCoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TriCora',
      debugShowCheckedModeBanner: false,
      theme: TriCoraTheme.light,
      home: const WelcomePage(),
    );
  }
}
