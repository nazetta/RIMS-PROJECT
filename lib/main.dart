import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'screens/login_screen.dart';

void main() {
  // TODO (Team): Wrap RimsApp() with ProviderScope() when wiring up Riverpod
  runApp(const RimsApp());
}

class RimsApp extends StatelessWidget {
  const RimsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RIMS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const LoginScreen(),
    );
  }
}
