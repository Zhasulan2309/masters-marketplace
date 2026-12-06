import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Токены дизайн-системы. Цвета, радиусы, отступы и тайминги живут здесь,
/// а экраны берут их из темы, а не пишут значения руками.

/// Радиусы и отступы (сетка 4/8).
class Radii {
  static const sm = 10.0;
  static const md = 14.0;
  static const lg = 20.0;
  static const xl = 28.0;
}

class Gaps {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
}

/// Тайминги и кривые: входящее замедляется (ease-out), уходящее быстрее входящего.
class Motion {
  static const fast = Duration(milliseconds: 150);
  static const normal = Duration(milliseconds: 280);
  static const slow = Duration(milliseconds: 450);
  static const enter = Curves.easeOutCubic;
  static const emphasized = Cubic(0.2, 0.0, 0.0, 1.0);
  static const overshoot = Curves.easeOutBack;
}

/// Уважаем системную настройку «убрать анимацию».
bool reduceMotion(BuildContext context) => MediaQuery.of(context).disableAnimations;

/// Дополнительные семантические цвета, которых нет в ColorScheme.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.accent,
    required this.accentText,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.danger,
    required this.dangerSoft,
    required this.info,
    required this.infoSoft,
    required this.muted,
    required this.border,
    required this.surfaceAlt,
    required this.heroStart,
    required this.heroEnd,
  });

  final Color accent;
  final Color accentText; // оранжевый для текста, тёмнее акцента ради контраста
  final Color success, successSoft, warning, warningSoft, danger, dangerSoft, info, infoSoft;
  final Color muted, border, surfaceAlt;
  final Color heroStart, heroEnd;

  static const light = AppPalette(
    accent: Color(0xFFF97316),
    accentText: Color(0xFFC2410C),
    success: Color(0xFF15803D),
    successSoft: Color(0xFFDCFCE7),
    warning: Color(0xFFB45309),
    warningSoft: Color(0xFFFEF3C7),
    danger: Color(0xFFB91C1C),
    dangerSoft: Color(0xFFFEE2E2),
    info: Color(0xFF1D4ED8),
    infoSoft: Color(0xFFDBEAFE),
    muted: Color(0xFF64748B),
    border: Color(0xFFE2E8F0),
    surfaceAlt: Color(0xFFF1F5F9),
    heroStart: Color(0xFF2563EB),
    heroEnd: Color(0xFF1E3A8A),
  );

  static const dark = AppPalette(
    accent: Color(0xFFFB923C),
    accentText: Color(0xFFFDBA74),
    success: Color(0xFF4ADE80),
    successSoft: Color(0xFF14532D),
    warning: Color(0xFFFBBF24),
    warningSoft: Color(0xFF451A03),
    danger: Color(0xFFF87171),
    dangerSoft: Color(0xFF450A0A),
    info: Color(0xFF93C5FD),
    infoSoft: Color(0xFF172554),
    muted: Color(0xFF9AA7BD),
    border: Color(0xFF26324A),
    surfaceAlt: Color(0xFF1B2740),
    heroStart: Color(0xFF1E40AF),
    heroEnd: Color(0xFF0B1B4D),
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) => t < 0.5 ? this : (other as AppPalette? ?? this);
}

extension ThemeX on BuildContext {
  AppPalette get palette => Theme.of(this).extension<AppPalette>()!;
  ColorScheme get scheme => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final p = dark ? AppPalette.dark : AppPalette.light;

  final scheme = dark
      ? ColorScheme.dark(
          primary: const Color(0xFF7BA2FF),
          onPrimary: const Color(0xFF06122E),
          primaryContainer: const Color(0xFF1E3A8A),
          onPrimaryContainer: const Color(0xFFDCE6FF),
          secondary: p.accent,
          onSecondary: const Color(0xFF1C0A00),
          surface: const Color(0xFF131C2E),
          onSurface: const Color(0xFFE5EAF3),
          onSurfaceVariant: p.muted,
          outline: p.border,
          outlineVariant: p.border,
          error: p.danger,
          surfaceContainerHighest: p.surfaceAlt,
        )
      : ColorScheme.light(
          primary: const Color(0xFF1D4ED8),
          onPrimary: Colors.white,
          primaryContainer: const Color(0xFFDBE7FF),
          onPrimaryContainer: const Color(0xFF12337F),
          secondary: p.accent,
          onSecondary: const Color(0xFF1C0A00),
          surface: Colors.white,
          onSurface: const Color(0xFF0F172A),
          onSurfaceVariant: p.muted,
          outline: p.border,
          outlineVariant: p.border,
          error: p.danger,
          surfaceContainerHighest: p.surfaceAlt,
        );

  final background = dark ? const Color(0xFF0B1220) : const Color(0xFFF5F7FB);
  final base = ThemeData(brightness: brightness, useMaterial3: true);
  final textTheme = GoogleFonts.interTextTheme(base.textTheme).apply(
    bodyColor: scheme.onSurface,
    displayColor: scheme.onSurface,
  );

  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.md),
        borderSide: BorderSide(color: c, width: w),
      );

  return base.copyWith(
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    textTheme: textTheme.copyWith(
      headlineMedium: textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
      titleLarge: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.2),
      titleMedium: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      labelLarge: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
    ),
    extensions: [p],
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.fuchsia: FadeForwardsPageTransitionsBuilder(),
    }),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: textTheme.titleLarge,
      foregroundColor: scheme.onSurface,
    ),
    cardTheme: CardThemeData(
      color: scheme.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.lg),
        side: BorderSide(color: p.border),
      ),
    ),
    dividerTheme: DividerThemeData(color: p.border, space: 1, thickness: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? p.surfaceAlt : Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: border(p.border),
      enabledBorder: border(p.border),
      focusedBorder: border(scheme.primary, 2),
      errorBorder: border(p.danger),
      focusedErrorBorder: border(p.danger, 2),
      labelStyle: TextStyle(color: p.muted),
      floatingLabelStyle: TextStyle(color: scheme.primary, fontWeight: FontWeight.w600),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.md)),
        textStyle: textTheme.labelLarge?.copyWith(fontSize: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        side: BorderSide(color: p.border, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.md)),
        textStyle: textTheme.labelLarge,
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: scheme.surface,
      selectedColor: scheme.primaryContainer,
      side: BorderSide(color: p.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(40)),
      labelStyle: textTheme.labelLarge,
      showCheckmark: false,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 70,
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: scheme.primaryContainer,
      indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => textTheme.labelSmall!.copyWith(
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: s.contains(WidgetState.selected) ? scheme.primary : p.muted,
          )),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
            size: 26,
            color: s.contains(WidgetState.selected) ? scheme.primary : p.muted,
          )),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? p.surfaceAlt : const Color(0xFF0F172A),
      contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.md)),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      elevation: 3,
      extendedTextStyle: textTheme.labelLarge,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.lg)),
    ),
    tabBarTheme: TabBarThemeData(
      dividerColor: Colors.transparent,
      indicatorSize: TabBarIndicatorSize.tab,
      labelColor: scheme.onPrimary,
      unselectedLabelColor: p.muted,
      labelStyle: textTheme.labelLarge,
      unselectedLabelStyle: textTheme.labelLarge,
      indicator: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(Radii.md)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.lg)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl))),
    ),
  );
}
