import 'package:material_ui/material_ui.dart';

import 'screens/home_page.dart';

void main() {
  runApp(const DimsumDelightApp());
}

class DimsumDelightApp extends StatelessWidget {
  const DimsumDelightApp({super.key});

  @override
  Widget build(BuildContext context) {
    const brandRed = Color(0xFFB8332A);
    return MaterialApp(
      title: 'Dimsum Delight',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: brandRed,
          primary: brandRed,
          surface: const Color(0xFFFFFCF7),
        ),
        scaffoldBackgroundColor: const Color(0xFFFFFCF7),
        fontFamily: 'Roboto',
        textTheme: const TextTheme(
          headlineLarge: TextStyle(
            fontSize: 48,
            height: 1.12,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.5,
          ),
          headlineMedium: TextStyle(
            fontSize: 34,
            height: 1.2,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
          ),
          titleLarge: TextStyle(fontWeight: FontWeight.w700),
          bodyLarge: TextStyle(height: 1.65),
        ),
      ),
      home: const HomePage(),
    );
  }
}
