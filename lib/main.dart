import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const BoutiqPlus());
}

class BoutiqPlus extends StatelessWidget {
  const BoutiqPlus({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BoutiQ+',
      home: const HomeScreen(),
    );
  }
}
