// main.dart – Flutter app entry point for TempConv.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/conversion_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TempConvApp());
}

class TempConvApp extends StatelessWidget {
  const TempConvApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TempConv – gRPC Temperature Converter',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF7C3AED),
          secondary: Color(0xFF60A5FA),
          surface: Color(0xFF0d1117),
        ),
        textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
        scaffoldBackgroundColor: const Color(0xFF0d1117),
      ),
      home: const ConversionScreen(),
    );
  }
}
