import 'package:flutter/material.dart';

/// Tema Livora: Material 3 flat, hijau #16a34a, Plus Jakarta Sans,
/// radius konsisten 8/12/16, tanpa elevasi (bayangan).
class LivoraTheme {
  LivoraTheme._();

  static const Color hijau = Color(0xFF16A34A);
  static const Color hijauTua = Color(0xFF15803D);
  static const Color hijauMuda = Color(0xFFF0FDF4);
  static const Color teks = Color(0xFF0F172A);
  static const Color teksSekunder = Color(0xFF64748B);
  static const Color teksPucat = Color(0xFF94A3B8);
  static const Color garis = Color(0xFFE2E8F0);
  static const Color latar = Color(0xFFF8FAFC);
  static const Color permukaan = Colors.white;
  static const Color bahaya = Color(0xFFDC2626);
  static const Color peringatan = Color(0xFFD97706);
  static const Color info = Color(0xFF2563EB);

  static const double radiusKecil = 8;
  static const double radiusSedang = 12;
  static const double radiusBesar = 16;

  static const String fontFamily = 'PlusJakartaSans';

  static ThemeData get light {
    final skema = ColorScheme.fromSeed(
      seedColor: hijau,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      colorScheme: skema,
      scaffoldBackgroundColor: latar,
      splashFactory: InkSplash.splashFactory,
      appBarTheme: const AppBarTheme(
        backgroundColor: permukaan,
        foregroundColor: teks,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: teks,
        ),
        shape: Border(bottom: BorderSide(color: garis)),
      ),
      cardTheme: CardThemeData(
        color: permukaan,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusBesar),
          side: const BorderSide(color: garis),
        ),
      ),
      dividerTheme: const DividerThemeData(color: garis, thickness: 1, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: hijau,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(64, 46),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusSedang),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: hijauTua,
          elevation: 0,
          minimumSize: const Size(64, 46),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          side: const BorderSide(color: hijau),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusSedang),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: hijauTua,
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: permukaan,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSedang),
          borderSide: const BorderSide(color: garis),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSedang),
          borderSide: const BorderSide(color: garis),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSedang),
          borderSide: const BorderSide(color: hijau, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSedang),
          borderSide: const BorderSide(color: bahaya),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSedang),
          borderSide: const BorderSide(color: bahaya, width: 1.5),
        ),
        labelStyle: const TextStyle(
          fontFamily: fontFamily,
          fontSize: 14,
          color: teksSekunder,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: permukaan,
        indicatorColor: hijauMuda,
        elevation: 0,
        height: 64,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final terpilih = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontFamily,
            fontSize: 11.5,
            fontWeight: terpilih ? FontWeight.w700 : FontWeight.w500,
            color: terpilih ? hijauTua : teksSekunder,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final terpilih = states.contains(WidgetState.selected);
          return IconThemeData(
            color: terpilih ? hijauTua : teksSekunder,
          );
        }),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: permukaan,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusBesar),
          side: const BorderSide(color: garis),
        ),
        titleTextStyle: const TextStyle(
          fontFamily: fontFamily,
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: teks,
        ),
        contentTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 14,
          height: 1.5,
          color: teksSekunder,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: teks,
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          fontSize: 13.5,
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSedang),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return hijau;
          return null;
        }),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusKecil),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: hijau),
      radioTheme: RadioThemeData(fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return hijau;
        return teksPucat;
      })),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: permukaan,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radiusBesar)),
        ),
      ),
    );
  }
}
