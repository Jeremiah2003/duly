import 'package:material_ui/material_ui.dart';

/// Monochrome design tokens for Duly.
///
/// Hierarchy comes purely from contrast, typography weight, spacing,
/// and 1px hairline rules rather than chromatic accents.
@immutable
class DulyPalette extends ThemeExtension<DulyPalette> {
  const DulyPalette({
    required this.background,
    required this.surface,
    required this.surfaceSubtle,
    required this.ink,
    required this.inkSecondary,
    required this.inkMuted,
    required this.hairline,
    required this.accentBg,
    required this.accentFg,
  });

  final Color background;
  final Color surface;
  final Color surfaceSubtle;
  final Color ink;
  final Color inkSecondary;
  final Color inkMuted;
  final Color hairline;
  final Color accentBg;
  final Color accentFg;

  static const light = DulyPalette(
    background: Color(0xFFF7F7F5),
    surface: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFEEEEEA),
    ink: Color(0xFF111111),
    inkSecondary: Color(0xFF555552),
    inkMuted: Color(0xFF8C8C87),
    hairline: Color(0xFFE3E3DE),
    accentBg: Color(0xFF111111),
    accentFg: Color(0xFFF7F7F5),
  );

  static const dark = DulyPalette(
    background: Color(0xFF0C0C0C),
    surface: Color(0xFF151515),
    surfaceSubtle: Color(0xFF1F1F1F),
    ink: Color(0xFFF5F5F2),
    inkSecondary: Color(0xFFA8A8A2),
    inkMuted: Color(0xFF6B6B66),
    hairline: Color(0xFF262624),
    accentBg: Color(0xFFF5F5F2),
    accentFg: Color(0xFF0C0C0C),
  );

  @override
  DulyPalette copyWith({
    Color? background,
    Color? surface,
    Color? surfaceSubtle,
    Color? ink,
    Color? inkSecondary,
    Color? inkMuted,
    Color? hairline,
    Color? accentBg,
    Color? accentFg,
  }) {
    return DulyPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      ink: ink ?? this.ink,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      inkMuted: inkMuted ?? this.inkMuted,
      hairline: hairline ?? this.hairline,
      accentBg: accentBg ?? this.accentBg,
      accentFg: accentFg ?? this.accentFg,
    );
  }

  @override
  DulyPalette lerp(ThemeExtension<DulyPalette>? other, double t) {
    if (other is! DulyPalette) return this;
    return DulyPalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      accentBg: Color.lerp(accentBg, other.accentBg, t)!,
      accentFg: Color.lerp(accentFg, other.accentFg, t)!,
    );
  }
}

extension DulyThemeContext on BuildContext {
  DulyPalette get palette =>
      Theme.of(this).extension<DulyPalette>() ?? DulyPalette.light;
}

class DulyTheme {
  static ThemeData light() => _build(DulyPalette.light, Brightness.light);
  static ThemeData dark() => _build(DulyPalette.dark, Brightness.dark);

  static ThemeData _build(DulyPalette p, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: p.accentBg,
      onPrimary: p.accentFg,
      secondary: p.inkSecondary,
      onSecondary: p.surface,
      error: p.ink,
      onError: p.surface,
      surface: p.surface,
      onSurface: p.ink,
      outline: p.hairline,
      surfaceContainerHighest: p.surfaceSubtle,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: p.background,
      splashFactory: InkRipple.splashFactory,
      dividerTheme: DividerThemeData(
        color: p.hairline,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.background,
        foregroundColor: p.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        showDragHandle: false,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.accentBg,
        contentTextStyle: TextStyle(
          color: p.accentFg,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: p.accentFg,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.accentFg;
          return p.inkMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.accentBg;
          return p.surfaceSubtle;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.transparent;
          return p.hairline;
        }),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        headerBackgroundColor: p.accentBg,
        headerForegroundColor: p.accentFg,
        dayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.accentFg;
          if (states.contains(WidgetState.disabled)) return p.inkMuted;
          return p.ink;
        }),
        dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.accentBg;
          return Colors.transparent;
        }),
        todayBorder: BorderSide(color: p.ink, width: 1.2),
        todayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.accentFg;
          return p.ink;
        }),
        cancelButtonStyle: TextButton.styleFrom(foregroundColor: p.inkSecondary),
        confirmButtonStyle: TextButton.styleFrom(
          foregroundColor: p.ink,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: p.surface,
        dialBackgroundColor: p.surfaceSubtle,
        dialHandColor: p.accentBg,
        dialTextColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.accentFg;
          return p.ink;
        }),
        hourMinuteColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.accentBg;
          return p.surfaceSubtle;
        }),
        hourMinuteTextColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.accentFg;
          return p.ink;
        }),
        dayPeriodColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.accentBg;
          return p.surfaceSubtle;
        }),
        dayPeriodTextColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.accentFg;
          return p.inkSecondary;
        }),
        cancelButtonStyle: TextButton.styleFrom(foregroundColor: p.inkSecondary),
        confirmButtonStyle: TextButton.styleFrom(
          foregroundColor: p.ink,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
        entryModeIconColor: p.inkSecondary,
      ),
      textTheme: TextTheme(
        headlineLarge: TextStyle(
          fontSize: 34,
          fontWeight: FontWeight.w700,
          letterSpacing: -1.1,
          height: 1.05,
          color: p.ink,
        ),
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.4,
          color: p.ink,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          letterSpacing: -0.15,
          height: 1.35,
          color: p.ink,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          height: 1.4,
          color: p.inkSecondary,
        ),
        labelMedium: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
          color: isDark ? p.inkSecondary : p.inkSecondary,
        ),
        labelSmall: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
          color: p.inkMuted,
        ),
      ),
      extensions: [p],
    );
  }
}
