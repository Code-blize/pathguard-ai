import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:pathguard_ai/core/constants/app_constants.dart';
import 'package:pathguard_ai/core/theme/app_theme.dart';

class AccessibleActionButton extends StatelessWidget {
  const AccessibleActionButton({
    super.key,
    required this.label,
    required this.semanticHint,
    required this.onPressed,
    this.icon,
    this.backgroundColor,
    this.foregroundColor,
    this.isEnabled = true,
  });

  final String label;
  final String semanticHint;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final semantics = context.semanticColors;
    final bg = backgroundColor ?? scheme.primary;
    final fg = foregroundColor ?? scheme.onPrimary;
    final effectiveOnPressed = isEnabled ? onPressed : null;

    return Semantics(
      button: true,
      enabled: effectiveOnPressed != null,
      label: label,
      hint: semanticHint,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppSpacing.minTouchTarget,
          minWidth: AppSpacing.minTouchTarget,
        ),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: effectiveOnPressed == null
                ? null
                : () {
                    HapticFeedback.mediumImpact();
                    effectiveOnPressed();
                  },
            style: FilledButton.styleFrom(
              backgroundColor: bg,
              foregroundColor: fg,
              disabledBackgroundColor: scheme.surfaceContainerHighest,
              disabledForegroundColor: scheme.onSurfaceVariant,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.borderRadius),
                side: BorderSide(
                  color: semantics.cardBorder,
                  width: AppSpacing.borderWidth,
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 26, semanticLabel: ''),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: effectiveOnPressed == null
                              ? scheme.onSurfaceVariant
                              : fg,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ).animate().fadeIn(duration: 200.ms);
  }
}

/// Giant half-screen high-contrast mode button specified in Phase 0 UX Spec.
class HalfScreenModeButton extends StatelessWidget {
  const HalfScreenModeButton({
    super.key,
    required this.title,
    required this.subtitle,
    required this.semanticLabel,
    required this.semanticHint,
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onPressed,
  });

  final String title;
  final String subtitle;
  final String semanticLabel;
  final String semanticHint;
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final semantics = context.semanticColors;
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      label: semanticLabel,
      hint: semanticHint,
      child: Material(
        color: backgroundColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.borderRadius),
          side: BorderSide(
            color: semantics.cardBorder,
            width: AppSpacing.borderWidth + 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpacing.borderRadius),
          onTap: () {
            HapticFeedback.heavyImpact();
            onPressed();
          },
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(icon, size: 52, color: foregroundColor, semanticLabel: ''),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: textTheme.headlineMedium?.copyWith(
                    color: foregroundColor,
                    fontSize: 24,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyLarge?.copyWith(color: foregroundColor),
                ),
              ],
            ),
          ),
        ),
      ),
    ).animate().fadeIn(duration: 240.ms);
  }
}
