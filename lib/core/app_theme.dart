import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Uygulamanın renkleri ve ortak bileşen stilleri.
abstract final class AppTheme {
  static const Color primary = Color(0xFF1668A8);
  static const Color accent = Color(0xFFFFB05C);
  static const Color background = Color(0xFFEFF7FD);

  /// Koyu lacivert: turuncu butonların yazısı ve bildirimler.
  static const Color navy = Color(0xFF0F3557);

  /// Gökyüzü. Üstünde beyaz yazı okunacak kadar koyudur.
  static const List<Color> sky = [Color(0xFF14598F), Color(0xFF2A78B5)];

  /// Ufka doğru ısınan gökyüzü: giriş ekranı ve grup kartları.
  static const List<Color> sunset = [
    Color(0xFF14598F),
    Color(0xFF4A9BD6),
    Color(0xFFC4E1F0),
    Color(0xFFFFD9A8),
  ];

  /// Telefonun üst ve alt çubukları saydam: uygulama ekranın tamamını kaplar.
  static const SystemUiOverlayStyle systemBars = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarContrastEnforced: false,
  );

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      primaryContainer: const Color(0xFFD3E8F8),
      tertiary: accent,
      surface: background,
    );
    final radius = BorderRadius.circular(16);
    final buttonShape = RoundedRectangleBorder(borderRadius: radius);

    OutlineInputBorder inputBorder(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: color, width: width),
        );

    final base = ThemeData(colorScheme: scheme);
    final buttonText = base.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w700,
    );
    return base.copyWith(
      scaffoldBackgroundColor: background,
      textTheme: base.textTheme.copyWith(
        headlineMedium: base.textTheme.headlineMedium?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        ),
        titleLarge: base.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        titleMedium: base.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        systemOverlayStyle: systemBars,
        titleSpacing: 4,
        titleTextStyle: base.textTheme.titleLarge?.copyWith(
          color: Colors.white,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white70,
        labelStyle: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        indicatorColor: accent,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 2,
        shadowColor: navy.withValues(alpha: 0.25),
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: inputBorder(scheme.outlineVariant),
        enabledBorder: inputBorder(scheme.outlineVariant),
        focusedBorder: inputBorder(primary, 2),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: buttonShape,
          side: BorderSide(color: scheme.outlineVariant),
          textStyle: buttonText,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: navy,
        extendedTextStyle: buttonText,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: navy,
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    );
  }
}
