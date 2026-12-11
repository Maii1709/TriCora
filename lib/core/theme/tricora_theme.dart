
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class TriCoraTheme {
  // BRAND COLORS
  static const red = Color(0xFFBE0021);
  static const navy = Color(0xFF172033);
  static const muted = Color(0xFF788493);
  static const border = Color(0xFFE5E8ED);
  static const page = Color(0xFFF3F5F8);

  // ADDITIONAL COLORS
  static const white = Colors.white;
  static const lightRed = Color(0xFFFFF0F2);
  static const success = Color(0xFF16A36A);
  static const warning = Color(0xFFF0A12B);
  static const error = Color(0xFFD92D20);

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: red,
      brightness: Brightness.light,
    ).copyWith(
      primary: red,
      onPrimary: white,
      secondary: navy,
      surface: white,
      onSurface: navy,
      error: error,
    );

   return ThemeData(
  useMaterial3: true,
  colorScheme: scheme,
  scaffoldBackgroundColor: page,
  visualDensity: VisualDensity.standard,

      // APP BAR
      appBarTheme: AppBarTheme(
        backgroundColor: white,
        foregroundColor: navy,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: GoogleFonts.nunito(
          color: navy,
          fontSize: 19,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
        iconTheme: const IconThemeData(
          color: navy,
          size: 23,
        ),
      ),

      // TYPOGRAPHY
      textTheme: GoogleFonts.nunitoTextTheme(
        const TextTheme(
          headlineLarge: TextStyle(
            color: navy,
            fontSize: 28,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
          ),
          headlineMedium: TextStyle(
            color: navy,
            fontSize: 23,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
          headlineSmall: TextStyle(
            color: navy,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
          titleLarge: TextStyle(
            color: navy,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
          titleMedium: TextStyle(
            color: navy,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
          bodyLarge: TextStyle(
            color: navy,
            fontSize: 14,
            height: 1.5,
            fontWeight: FontWeight.w500,
          ),
          bodyMedium: TextStyle(
            color: muted,
            fontSize: 13,
            height: 1.5,
            fontWeight: FontWeight.w500,
          ),
          bodySmall: TextStyle(
            color: muted,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
          labelLarge: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),

      // INPUT FIELDS
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF8F9FB),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        hintStyle: GoogleFonts.nunito(
          color: muted,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        labelStyle: GoogleFonts.nunito(
          color: muted,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        prefixIconColor: muted,
        suffixIconColor: muted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: red,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: error,
            width: 1.5,
          ),
        ),
      ),

      // PRIMARY BUTTONS
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: red,
          foregroundColor: white,
          disabledBackgroundColor: const Color(0xFFE7AAB5),
          disabledForegroundColor: white,
          minimumSize: const Size.fromHeight(50),
          elevation: 0,
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 14,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.nunito(
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),

      // OUTLINED BUTTONS
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: red,
          minimumSize: const Size.fromHeight(48),
          side: const BorderSide(color: border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.nunito(
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),

      // TEXT BUTTONS
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: red,
          textStyle: GoogleFonts.nunito(
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),

      // CARDS
      cardTheme: CardThemeData(
        color: white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: border),
        ),
      ),

      // NAVIGATION BAR
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: white,
        indicatorColor: lightRed,
        elevation: 0,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(
              color: red,
              size: 23,
            );
          }

          return const IconThemeData(
            color: muted,
            size: 22,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          return GoogleFonts.nunito(
            color: states.contains(WidgetState.selected)
                ? red
                : muted,
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w800
                : FontWeight.w600,
          );
        }),
      ),

      // DIVIDERS
      dividerTheme: const DividerThemeData(
        color: border,
        thickness: 1,
        space: 24,
      ),

      // SNACKBARS
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: navy,
        contentTextStyle: GoogleFonts.nunito(
          color: white,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),

      // PROGRESS INDICATORS
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: red,
        linearTrackColor: lightRed,
      ),
    );
  }
}
