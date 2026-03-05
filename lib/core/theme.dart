import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color background = Color(0xFF080B12);
  static const Color cyanNeon = Color(0xFF00F2FF);
  static const Color magentaNeon = Color(0xFFFF00E5);
  static const Color successGreen = Color(0xFF34C759);
  static const Color alertRed = Color(0xFFFF3B30);
  static const Color blueNeon = Color(0xFF007AFF);
  static const Color orangeNeon = Color(0xFFFF9500);

  static const Color surface = Color(0xFF131A26);
  static const Color surfaceLighter = Color(0xFF1E2838);

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      primaryColor: cyanNeon,
      colorScheme: const ColorScheme.dark(
        primary: cyanNeon,
        secondary: magentaNeon,
        surface: surface,
        onError: Colors.white,
        onPrimary: Colors.black,
        onSecondary: Colors.white,
      ),
      textTheme: GoogleFonts.rubikTextTheme(
        ThemeData.dark().textTheme,
      ).apply(bodyColor: Colors.white, displayColor: Colors.white),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: surface.withValues(alpha: 0.5),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
      ),
    );
  }
}

class GlassDecoration extends BoxDecoration {
  GlassDecoration({
    double blur = 15.0,
    double opacity = 0.1,
    Color color = Colors.white,
    BorderRadius? borderRadius,
    Color? borderColor,
  }) : super(
         color: color.withValues(alpha: opacity),
         borderRadius: borderRadius ?? BorderRadius.circular(20),
         border: Border.all(color: borderColor ?? color.withValues(alpha: 0.1)),
       );
}

Future<T?> showGlassDialog<T>({
  required BuildContext context,
  required String title,
  required Widget content,
  List<Widget>? actions,
}) {
  return showDialog<T>(
    context: context,
    builder: (context) => BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
      child: AlertDialog(
        backgroundColor: Colors.white.withValues(alpha: 0.05),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1),
        ),
        content: content,
        actions: actions,
      ),
    ),
  );
}
