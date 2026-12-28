import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathguard_ai/core/constants/app_constants.dart';

/// Strict semantic status colors (WCAG AAA high contrast, zero glassmorphism):
/// Green = Clear / Verified | Blue = Active Scanning | Amber = Caution | Red = Critical / SOS
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.clear,
    required this.onClear,
    required this.active,
    required this.onActive,
    required this.caution,
    required this.onCaution,
    required this.critical,
    required this.onCritical,
    required this.cardBorder,
  });

  final Color clear;
  final Color onClear;
  final Color active;
  final Color onActive;
  final Color caution;
  final Color onCaution;
  final Color critical;
  final Color onCritical;
  final Color cardBorder;

  static const AppSemanticColors light = AppSemanticColors(
    clear: Color(0xFF0A6B2E),
    onClear: Color(0xFFFFFFFF),
    active: Color(0xFF0B4DB8),
    onActive: Color(0xFFFFFFFF),
    caution: Color(0xFF9A5B00),
    onCaution: Color(0xFFFFFFFF),
    critical: Color(0xFFB71C1C),
    onCritical: Color(0xFFFFFFFF),
    cardBorder: Color(0xFF1A1C1E),
  );

  static const AppSemanticColors dark = AppSemanticColors(
    clear: Color(0xFF2EE070),
    onClear: Color(0xFF041F0D),
    active: Color(0xFF66B2FF),
    onActive: Color(0xFF031736),
    caution: Color(0xFFFFC145),
    onCaution: Color(0xFF261600),
    critical: Color(0xFFFF5C5C),
    onCritical: Color(0xFF2B0000),
    cardBorder: Color(0xFFE2E6EA),
  );

  @override
  AppSemanticColors copyWith({
    Color? clear,
    Color? onClear,
    Color? active,
    Color? onActive,
    Color? caution,
    Color? onCaution,
    Color? critical,
    Color? onCritical,
    Color? cardBorder,
  }) {
    return AppSemanticColors(
      clear: clear ?? this.clear,
      onClear: onClear ?? this.onClear,
      active: active ?? this.active,
      onActive: onActive ?? this.onActive,
      caution: caution ?? this.caution,
      onCaution: onCaution ?? this.onCaution,
      critical: critical ?? this.critical,
      onCritical: onCritical ?? this.onCritical,
      cardBorder: cardBorder ?? this.cardBorder,
    );
  }

  @override
  AppSemanticColors lerp(ThemeExtension<AppSemanticColors>? other, double t) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      clear: Color.lerp(clear, other.clear, t)!,
      onClear: Color.lerp(onClear, other.onClear, t)!,
      active: Color.lerp(active, other.active, t)!,
      onActive: Color.lerp(onActive, other.onActive, t)!,
      caution: Color.lerp(caution, other.caution, t)!,
      onCaution: Color.lerp(onCaution, other.onCaution, t)!,
      critical: Color.lerp(critical, other.critical, t)!,
      onCritical: Color.lerp(onCritical, other.onCritical, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
    );
  }
}

extension AppSemanticColorsContext on BuildContext {
  AppSemanticColors get semanticColors =>
      Theme.of(this).extension<AppSemanticColors>() ?? AppSemanticColors.dark;
}

abstract final class AppTheme {
  static ThemeData buildLight() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: Color(0xFF0B4DB8),
      onPrimary: Color(0xFFFFFFFF),
      secondary: Color(0xFF0A6B2E),
      onSecondary: Color(0xFFFFFFFF),
      error: Color(0xFFB71C1C),
      onError: Color(0xFFFFFFFF),
      surface: Color(0xFFFFFFFF),
      onSurface: Color(0xFF0D1117),
      surfaceContainerHighest: Color(0xFFECEFF4),
      onSurfaceVariant: Color(0xFF21262D),
      outline: Color(0xFF1A1C1E),
    );
    return _base(scheme, AppSemanticColors.light);
  }

  static ThemeData buildDark() {
    const scheme = ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xFF66B2FF),
      onPrimary: Color(0xFF031736),
      secondary: Color(0xFF2EE070),
      onSecondary: Color(0xFF041F0D),
      error: Color(0xFFFF5C5C),
      onError: Color(0xFF2B0000),
      surface: Color(0xFF0A0D12),
      onSurface: Color(0xFFFFFFFF),
      surfaceContainerHighest: Color(0xFF161C26),
      onSurfaceVariant: Color(0xFFE2E6EA),
      outline: Color(0xFFE2E6EA),
    );
    return _base(scheme, AppSemanticColors.dark);
  }

  static ThemeData _base(ColorScheme scheme, AppSemanticColors semantics) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      extensions: [semantics],
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 22,
          fontWeight: FontWeight.w800,
        ),
      ),
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          color: scheme.onSurface,
          fontSize: 28,
          fontWeight: FontWeight.w800,
          height: 1.2,
        ),
        titleLarge: TextStyle(
          color: scheme.onSurface,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: TextStyle(
          color: scheme.onSurface,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        bodyLarge: TextStyle(
          color: scheme.onSurface,
          fontSize: 17,
          fontWeight: FontWeight.w500,
          height: 1.4,
        ),
        bodyMedium: TextStyle(
          color: scheme.onSurfaceVariant,
          fontSize: 15,
          fontWeight: FontWeight.w500,
          height: 1.4,
        ),
        labelLarge: TextStyle(
          color: scheme.onPrimary,
          fontSize: 17,
          fontWeight: FontWeight.w800,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerHighest,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.borderRadius),
          side: BorderSide(
            color: semantics.cardBorder,
            width: AppSpacing.borderWidth,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest,
        contentPadding: const EdgeInsets.all(AppSpacing.md),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.borderRadius),
          borderSide: BorderSide(
            color: semantics.cardBorder,
            width: AppSpacing.borderWidth,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.borderRadius),
          borderSide: BorderSide(
            color: semantics.cardBorder,
            width: AppSpacing.borderWidth,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.borderRadius),
          borderSide: BorderSide(
            color: scheme.primary,
            width: AppSpacing.borderWidth + 1,
          ),
        ),
      ),
    );
  }
}

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ThemeMode.dark;

  void toggle() {
    state = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);
