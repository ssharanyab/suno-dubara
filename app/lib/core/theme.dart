import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// SunoDobara glass design: soft colour mesh behind frosted, translucent panels,
/// rounded pill controls and a living voice orb. Text stays dark and large on light
/// glass (white on the dark listening screen) so older users can read it.
abstract final class AppColors {
  // Backdrop and glass
  static const background = Color(0xFFF4F1EC);
  static const card = Color(0xFFFFFFFF); // glass is this at low opacity
  static const raised = Color(0x1F10201F); // ink at 12%
  static const ink = Color(0xFF10201F);
  static const secondary = Color(0xFF41524F);
  static const muted = Color(0xFF55625F);
  static const border = Color(0xBFFFFFFF); // glass edge highlight
  static const hairline = Color(0x1A10201F);

  // Accent: teal (fills use the deeper shade for white-text contrast)
  static const teal = Color(0xFF00736C);
  static const tealBright = Color(0xFF00A39A);
  static const tealSoft = Color(0x2900A39A);
  static const tealInk = Color(0xFF0B4F4B);

  // Meaning
  static const amber = Color(0xFF8A5600); // to confirm
  static const amberSoft = Color(0x38FFB020);
  static const danger = Color(0xFFB5482A); // overdue, medicine notice
  static const dangerSoft = Color(0x24E26D4A);
  static const speaking = Color(0xFF2A4DB8);
  static const speakingSoft = Color(0x293E6BFF);

  // Mesh blobs
  static const mint = Color(0xFF7FE0D3);
  static const peach = Color(0xFFFFC9A8);
  static const periwinkle = Color(0xFFB9CCFF);
  static const lilac = Color(0xFFE0CCFF);
  static const butter = Color(0xFFFFD9A0);

  // Older names kept so every screen reads the same tokens.
  static const orangeSoft = raised;
  static const orange = secondary;
  static const purpleSoft = raised;
  static const purple = secondary;
  static const speakingDeep = Color(0xFF0E2A2A);
}

/// Spacing on a 4px grid.
abstract final class Space {
  static const xs = 4.0, s = 8.0, m = 12.0, l = 16.0, xl = 24.0, xxl = 32.0, xxxl = 48.0;
}

/// Soft, rounded shapes everywhere: pills for controls, 28 for panels.
abstract final class Radii {
  static const tag = 999.0, control = 999.0, card = 28.0, bubble = 22.0;
}

abstract final class Motion {
  static const curve = Cubic(0.22, 1, 0.36, 1);
  static const quick = Duration(milliseconds: 180);
  static const enter = Duration(milliseconds: 380);
}

/// Set false in tests, which have no network to fetch Figtree.
bool useWebFonts = true;

TextTheme _textTheme() {
  const ink = AppColors.ink;
  const base = TextTheme(
    displaySmall: TextStyle(fontSize: 32, height: 1.12, fontWeight: FontWeight.w700, color: ink, letterSpacing: -0.6),
    headlineSmall: TextStyle(fontSize: 24, height: 1.2, fontWeight: FontWeight.w700, color: ink, letterSpacing: -0.3),
    titleLarge: TextStyle(fontSize: 21, height: 1.25, fontWeight: FontWeight.w600, color: ink),
    titleMedium: TextStyle(fontSize: 18, height: 1.3, fontWeight: FontWeight.w600, color: ink),
    bodyLarge: TextStyle(fontSize: 18, height: 1.45, color: ink),
    bodyMedium: TextStyle(fontSize: 16, height: 1.45, color: ink),
    bodySmall: TextStyle(fontSize: 15, height: 1.4, color: AppColors.secondary),
    labelLarge: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
  );
  return useWebFonts ? GoogleFonts.figtreeTextTheme(base) : base;
}

ThemeData buildTheme() {
  const ink = AppColors.ink;
  const pill = StadiumBorder();
  return ThemeData(
    useMaterial3: true,
    // Every route is transparent so the mesh backdrop shows through as glass.
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: Colors.transparent,
    fontFamily: useWebFonts ? GoogleFonts.figtree().fontFamily : null,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.tealBright,
      primary: AppColors.teal,
      onPrimary: Colors.white,
      surface: AppColors.background,
      onSurface: ink,
      error: AppColors.danger,
    ),
    textTheme: _textTheme(),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.teal,
        foregroundColor: Colors.white,
        minimumSize: const Size(64, 56),
        padding: const EdgeInsets.symmetric(horizontal: Space.xl, vertical: Space.m),
        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        shape: pill,
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ink,
        backgroundColor: Colors.white.withValues(alpha: 0.55),
        minimumSize: const Size(56, 54),
        padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.m),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        side: const BorderSide(color: AppColors.border),
        shape: pill,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.teal,
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        shape: pill,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(minimumSize: const Size(48, 48))),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white.withValues(alpha: 0.55),
      side: const BorderSide(color: AppColors.border),
      shape: pill,
      labelStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: ink),
      padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: Space.s),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.6),
      contentPadding: const EdgeInsets.symmetric(horizontal: Space.xl, vertical: Space.l),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.bubble), borderSide: const BorderSide(color: AppColors.border)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Radii.bubble),
          borderSide: const BorderSide(color: AppColors.tealBright, width: 2)),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(Radii.bubble)),
    ),
    switchTheme: SwitchThemeData(trackOutlineColor: WidgetStateProperty.all(Colors.transparent)),
    dividerTheme: const DividerThemeData(color: AppColors.hairline, thickness: 1, space: Space.xl),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.bubble)),
      contentTextStyle: const TextStyle(fontSize: 16, color: Colors.white),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: const Color(0xFFF8F7F4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.card)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Color(0xF2F8F7F4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card))),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
    }),
  );
}

/// The soft colour mesh behind every screen. [dark] is the listening scene.
class MeshBackground extends StatelessWidget {
  const MeshBackground({super.key, required this.child, this.dark = false});

  final Widget child;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    Widget blob(Color c, double size, {double? top, double? left, double? right, double? bottom, double o = 0.85}) =>
        Positioned(
          top: top,
          left: left,
          right: right,
          bottom: bottom,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [c.withValues(alpha: o), c.withValues(alpha: 0)]),
            ),
          ),
        );
    return Stack(fit: StackFit.expand, children: [
      ColoredBox(color: dark ? AppColors.speakingDeep : AppColors.background),
      if (dark) ...[
        blob(AppColors.tealBright, 520, top: 120, left: -60, o: 0.55),
        blob(const Color(0xFF7AA7FF), 360, top: 360, right: -120, o: 0.45),
        blob(const Color(0xFFFF9B7A), 320, bottom: -40, left: -100, o: 0.35),
      ] else ...[
        blob(AppColors.mint, 460, top: -140, left: -150),
        blob(AppColors.peach, 420, top: 160, right: -200),
        blob(AppColors.periwinkle, 440, bottom: -120, left: -120),
        blob(AppColors.lilac, 300, bottom: 140, right: -120, o: 0.6),
      ],
      child,
    ]);
  }
}

/// Frosted glass panel: translucent white, blur, bright edge, soft depth.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
    this.color,
    this.borderColor,
    this.radius = Radii.card,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final Color? color;
  final Color? borderColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: borderColor ?? AppColors.border),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: const [BoxShadow(color: Color(0x1410201F), blurRadius: 30, offset: Offset(0, 10))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Material(
            color: color ?? Colors.white.withValues(alpha: 0.55),
            shape: shape,
            child: InkWell(
              onTap: onTap,
              customBorder: shape,
              child: Padding(padding: padding ?? const EdgeInsets.all(Space.l), child: child),
            ),
          ),
        ),
      ),
    );
  }
}

/// Rounded icon tile; tinted softly.
class IconBadge extends StatelessWidget {
  const IconBadge(
      {super.key,
      required this.icon,
      this.background = const Color(0x52FFFFFF),
      this.color = AppColors.secondary,
      this.size = 44});

  final IconData icon;
  final Color background;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(size * 0.36)),
        child: Icon(icon, color: color, size: size * 0.5),
      );
}

/// Small rounded tag, such as "Today", "To confirm" or "Incomplete".
class StatusPill extends StatelessWidget {
  const StatusPill(this.label,
      {super.key, this.color = AppColors.secondary, this.background = const Color(0x1F10201F)});

  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: Space.m, vertical: 6),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(99)),
        child: Text(label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: color)),
      );
}

/// A chat bubble: the app (left, glass) or the user (right, teal tint).
class Bubble extends StatelessWidget {
  const Bubble({super.key, required this.child, this.fromUser = false, this.strong = false});

  final Widget child;
  final bool fromUser;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    const r = Radius.circular(Radii.bubble);
    const tail = Radius.circular(6);
    final radius = fromUser
        ? const BorderRadius.only(topLeft: r, topRight: r, bottomLeft: r, bottomRight: tail)
        : const BorderRadius.only(topLeft: r, topRight: r, bottomRight: r, bottomLeft: tail);
    final bg = fromUser
        ? (strong ? AppColors.teal : AppColors.tealSoft)
        : Colors.white.withValues(alpha: 0.62);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.m),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: radius,
            border: fromUser ? null : Border.all(color: AppColors.border),
          ),
          child: DefaultTextStyle.merge(
            style: TextStyle(
                fontSize: 17,
                height: 1.4,
                color: fromUser ? (strong ? Colors.white : AppColors.tealInk) : AppColors.ink),
            child: child,
          ),
        ),
      ),
    );
  }
}
