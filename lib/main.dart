import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const BoutiqPlus());
}

class BoutiqPlus extends StatelessWidget {
  const BoutiqPlus({super.key});

  ColorScheme _lightScheme() => ColorScheme.fromSeed(
        seedColor: const Color(0xFF6750A4),
      );

  ColorScheme _darkScheme() => ColorScheme.fromSeed(
        seedColor: const Color(0xFF6750A4),
        brightness: Brightness.dark,
      );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SamaYeuf',
      themeMode: ThemeMode.system,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: _lightScheme(),
        scaffoldBackgroundColor: Colors.transparent,
        cardTheme: CardThemeData(
          color: Colors.white.withOpacity(0.9),
          elevation: 1.5,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        snackBarTheme: const SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: _darkScheme(),
        scaffoldBackgroundColor: Colors.transparent,
      ),
      home: const HomeScreen(),
    );
  }
}
