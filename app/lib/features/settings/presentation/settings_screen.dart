import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathguard_ai/core/index.dart';
import 'package:pathguard_ai/features/onboarding/index.dart';
import 'package:pathguard_ai/services/audio/index.dart';
import 'package:pathguard_ai/services/wearable/index.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(appLanguageProvider);
    final themeMode = ref.watch(themeModeProvider);
    final wearableMode = ref.watch(wearableModeProvider);
    final semantics = context.semanticColors;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Accessibility & Settings')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text('Nigerian Voice Language', style: textTheme.titleLarge),
              ),
              const SizedBox(height: AppSpacing.sm),
              ...AppLanguage.values.map((option) {
                final active = option == lang;
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: AccessibleActionButton(
                    label: active
                        ? '${option.displayName} (Active)'
                        : option.displayName,
                    semanticHint: 'Switches audio cues to ${option.displayName}',
                    icon: active
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_unchecked_rounded,
                    backgroundColor: active
                        ? semantics.active
                        : Theme.of(context).colorScheme.surfaceContainerHighest,
                    foregroundColor: active
                        ? semantics.onActive
                        : Theme.of(context).colorScheme.onSurface,
                    onPressed: () {
                      ref.read(appLanguageProvider.notifier).select(option);
                      ref.read(audioCueServiceProvider).playAlert(
                            fallbackText:
                                NigerianLanguagePacks.of(option).clearPath,
                            language: option,
                            interrupt: true,
                          );
                    },
                  ),
                );
              }),
              const SizedBox(height: AppSpacing.lg),
              Semantics(
                header: true,
                child: Text('Hardware Mode', style: textTheme.titleLarge),
              ),
              const SizedBox(height: AppSpacing.sm),
              ...WearableMode.values.map((m) {
                final active = m == wearableMode;
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: AccessibleActionButton(
                    label: active ? '${m.label} (Active)' : m.label,
                    semanticHint: 'Selects ${m.label}',
                    icon: m == WearableMode.standalone
                        ? Icons.smartphone_rounded
                        : Icons.bluetooth_rounded,
                    backgroundColor: active
                        ? semantics.clear
                        : Theme.of(context).colorScheme.surfaceContainerHighest,
                    foregroundColor: active
                        ? semantics.onClear
                        : Theme.of(context).colorScheme.onSurface,
                    onPressed: () =>
                        ref.read(wearableModeProvider.notifier).setMode(m),
                  ),
                );
              }),
              const SizedBox(height: AppSpacing.lg),
              AccessibleActionButton(
                label: themeMode == ThemeMode.dark
                    ? 'Switch to High-Contrast Light Mode'
                    : 'Switch to High-Contrast Dark Mode',
                semanticHint: 'Toggles WCAG AAA light and dark themes',
                icon: Icons.contrast_rounded,
                backgroundColor: semantics.active,
                foregroundColor: semantics.onActive,
                onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
              ),
              const SizedBox(height: AppSpacing.md),
              AccessibleActionButton(
                label: 'Review Safety & Consent Notice',
                semanticHint: 'Reopens Responsible AI onboarding screen',
                icon: Icons.privacy_tip_rounded,
                backgroundColor: semantics.caution,
                foregroundColor: semantics.onCaution,
                onPressed: () =>
                    ref.read(consentProvider.notifier).revokeConsent(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
