import 'package:flutter/material.dart';

/// Colours taken from the SunoDobara design screenshots.
abstract final class AppColors {
  static const background = Color(0xFFF6F6F1);
  static const ink = Color(0xFF13262F);
  static const muted = Color(0xFF4A5A62);
  static const teal = Color(0xFF00706A);
  static const tealSoft = Color(0xFFDDEFEA);
  static const card = Colors.white;
  static const border = Color(0xFFE3E8E4);
  static const orangeSoft = Color(0xFFFDE6CC);
  static const orange = Color(0xFF8A4B00);
  static const purpleSoft = Color(0xFFE9E7F7);
  static const purple = Color(0xFF3D3A78);
  static const danger = Color(0xFFA42828);
  static const dangerSoft = Color(0xFFFBE9E9);
  static const amberSoft = Color(0xFFFFF4D6);
  static const amber = Color(0xFF7A5300);
}

ThemeData buildTheme() {
  const ink = AppColors.ink;
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.teal,
      primary: AppColors.teal,
      onPrimary: Colors.white,
      surface: AppColors.background,
      onSurface: ink,
      error: AppColors.danger,
    ),
    textTheme: const TextTheme(
      displaySmall: TextStyle(
          fontSize: 30, height: 1.15, fontWeight: FontWeight.w800, color: ink),
      headlineSmall: TextStyle(
          fontSize: 26, height: 1.2, fontWeight: FontWeight.w800, color: ink),
      titleLarge:
          TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: ink),
      titleMedium: TextStyle(
          fontSize: 18, height: 1.3, fontWeight: FontWeight.w700, color: ink),
      bodyLarge: TextStyle(fontSize: 18, height: 1.45, color: ink),
      bodyMedium: TextStyle(fontSize: 16, height: 1.4, color: ink),
      bodySmall: TextStyle(fontSize: 15, height: 1.35, color: AppColors.muted),
      labelLarge: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.teal,
        foregroundColor: Colors.white,
        minimumSize: const Size(64, 60),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        textStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.teal,
        minimumSize: const Size(56, 56),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        side: const BorderSide(color: AppColors.teal, width: 1.6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.teal,
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      ),
    ),
    chipTheme: const ChipThemeData(
      labelStyle: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: ink),
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.all(16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      contentTextStyle: TextStyle(fontSize: 16, color: Colors.white),
    ),
  );
}

/// White rounded card used across the app (matches the screenshots).
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.onTap, this.padding});

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: padding ?? const EdgeInsets.all(20),
          child: child,
        ),
      ),
    );
  }
}

/// Round tinted icon badge (calendar / chat icons on Home).
class IconBadge extends StatelessWidget {
  const IconBadge(
      {super.key,
      required this.icon,
      required this.background,
      required this.color,
      this.size = 52});

  final IconData icon;
  final Color background;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: background, shape: BoxShape.circle),
        child: Icon(icon, color: color, size: size * 0.5),
      );
}

/// Small outlined label such as "Remembered" or "Incomplete".
class StatusPill extends StatelessWidget {
  const StatusPill(this.label,
      {super.key,
      this.color = AppColors.muted,
      this.background = const Color(0xFFF4F5F2)});

  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.45)),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.w600, color: color)),
      );
}
