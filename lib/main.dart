import 'package:flutter/material.dart';

import 'screens/boot_screen.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const AcordiaApp());
}

class AcordiaApp extends StatelessWidget {
  const AcordiaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppTheme.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: const BootScreen(),
    );
  }
}
