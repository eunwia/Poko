import 'package:material_ui/material_ui.dart';

import 'screens/order_list_screen.dart';

void main() {
  runApp(const PokoApp());
}

class PokoColors {
  static const mintPrimary = Color(0xFF16B97A);
  static const mintSoft = Color(0xFFDDF6EB);
  static const mintLight = Color(0xFFEEFAF4);
  static const coralAccent = Color(0xFFFF7A45);
  static const coralSoft = Color(0xFFFFEFE8);
  static const background = Color(0xFFF7FAF8);
  static const surface = Color(0xFFFFFFFF);
  static const textPrimary = Color(0xFF1D262D);
  static const textSecondary = Color(0xFF7B8790);
  static const inputFill = Color(0xFFF2F6F4);
}

class PokoApp extends StatelessWidget {
  const PokoApp({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: PokoColors.mintPrimary,
      primary: PokoColors.mintPrimary,
      secondary: PokoColors.coralAccent,
      surface: PokoColors.surface,
    );

    return MaterialApp(
      title: 'Poko',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: PokoColors.background,
        appBarTheme: const AppBarTheme(
          backgroundColor: PokoColors.background,
          foregroundColor: PokoColors.textPrimary,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            color: PokoColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: PokoColors.inputFill,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(
              color: PokoColors.mintPrimary,
              width: 1.5,
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Colors.redAccent),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: PokoColors.mintPrimary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: PokoColors.textPrimary,
            side: BorderSide(color: Colors.grey.shade300),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        cardTheme: CardThemeData(
          color: PokoColors.surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
      home: const OrderListScreen(),
    );
  }
}
