import 'package:flutter/material.dart';
import 'package:pathguard_ai/core/constants/app_constants.dart';
import 'package:pathguard_ai/core/theme/app_theme.dart';
import 'package:pathguard_ai/core/widgets/accessible_action_button.dart';

class PermissionLockedCard extends StatelessWidget {
  const PermissionLockedCard({
    super.key,
    required this.title,
    required this.explanation,
    required this.primaryActionLabel,
    required this.onPrimaryAction,
    this.fallbackActionLabel,
    this.onFallbackAction,
  });

  final String title;
  final String explanation;
  final String primaryActionLabel;
  final VoidCallback onPrimaryAction;
  final String? fallbackActionLabel;
  final VoidCallback? onFallbackAction;

  @override
  Widget build(BuildContext context) {
    final semantics = context.semanticColors;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 32,
                  color: semantics.caution,
                  semanticLabel: 'Permission required',
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(title, style: textTheme.titleLarge)),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(explanation, style: textTheme.bodyLarge),
            const SizedBox(height: AppSpacing.lg),
            AccessibleActionButton(
              label: primaryActionLabel,
              semanticHint: 'Opens permission prompt or Android app settings',
              icon: Icons.settings_accessibility_rounded,
              backgroundColor: semantics.caution,
              foregroundColor: semantics.onCaution,
              onPressed: onPrimaryAction,
            ),
            if (fallbackActionLabel != null && onFallbackAction != null) ...[
              const SizedBox(height: AppSpacing.sm),
              AccessibleActionButton(
                label: fallbackActionLabel!,
                semanticHint: 'Continue using offline simulator fallback',
                icon: Icons.play_circle_outline_rounded,
                backgroundColor: semantics.active,
                foregroundColor: semantics.onActive,
                onPressed: onFallbackAction,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
