import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathguard_ai/core/index.dart';
import 'package:pathguard_ai/features/onboarding/providers/consent_provider.dart';
import 'package:pathguard_ai/services/audio/index.dart';

class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final consentAsync = ref.watch(consentProvider);
    final lang = ref.watch(appLanguageProvider);
    final semantics = context.semanticColors;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('PathGuard AI — Safety & Consent'),
        actions: [
          IconButton(
            tooltip: 'Toggle high-contrast theme',
            iconSize: 28,
            constraints: const BoxConstraints(
              minWidth: AppSpacing.minTouchTarget,
              minHeight: AppSpacing.minTouchTarget,
            ),
            onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
            icon: const Icon(Icons.contrast_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Welcome to PathGuard AI',
                  style: textTheme.headlineMedium,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Offline street hazard alerts, old & new Naira denomination check, and offline GPS SOS for blind and low-vision Nigerians.',
                style: textTheme.bodyLarge,
              ),
              const SizedBox(height: AppSpacing.lg),
              _NoticeCard(
                icon: Icons.health_and_safety_rounded,
                accent: semantics.caution,
                title: 'Assistive Companion Only',
                body:
                    'PathGuard AI assists your white cane and personal judgment—it never replaces a white cane or sighted guide. Always test outdoor roads with a sighted spotter.',
              ).animate().fadeIn(duration: 220.ms),
              const SizedBox(height: AppSpacing.md),
              _NoticeCard(
                icon: Icons.lock_rounded,
                accent: semantics.clear,
                title: '100% Offline & Private',
                body:
                    'Camera frames are processed locally on-device with zero cloud uploads. Naira check identifies visible denomination/series, not laboratory counterfeit security features.',
              ).animate().fadeIn(delay: 80.ms, duration: 220.ms),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: AppLanguage.values.map((option) {
                  final selected = option == lang;
                  return ChoiceChip(
                    label: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      child: Text(
                        option.displayName,
                        style: textTheme.titleMedium?.copyWith(
                          color: selected
                              ? semantics.onActive
                              : Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    ),
                    selected: selected,
                    selectedColor: semantics.active,
                    onSelected: (_) {
                      ref.read(appLanguageProvider.notifier).select(option);
                      ref.read(audioCueServiceProvider).playAlert(
                            fallbackText:
                                NigerianLanguagePacks.of(option).clearPath,
                            language: option,
                            interrupt: true,
                          );
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.lg),
              AccessibleActionButton(
                label: 'Read Safety & Privacy Aloud',
                semanticHint: 'Speaks the offline privacy and safety notice',
                icon: Icons.volume_up_rounded,
                backgroundColor: semantics.active,
                foregroundColor: semantics.onActive,
                onPressed: () {
                  ref.read(audioCueServiceProvider).playAlert(
                        fallbackText:
                            'Welcome to PathGuard AI. PathGuard is an offline assistive companion '
                            'and does not replace a white cane or sighted guide. Tap I Understand and Agree to begin.',
                        language: lang,
                        interrupt: true,
                      );
                },
              ),
              const SizedBox(height: AppSpacing.md),
              consentAsync.when(
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: BouncingDotsLoader(label: 'Saving your consent'),
                  ),
                ),
                error: (err, _) => Text(
                  'Could not verify consent state.',
                  style: textTheme.bodyLarge?.copyWith(color: semantics.critical),
                ),
                data: (_) => AccessibleActionButton(
                  label: 'I Understand & Agree — Start PathGuard',
                  semanticHint:
                      'Accepts safety and privacy notice and opens PathGuard',
                  icon: Icons.check_circle_rounded,
                  backgroundColor: semantics.clear,
                  foregroundColor: semantics.onClear,
                  onPressed: () async {
                    await ref.read(consentProvider.notifier).acceptConsent();
                    await ref.read(audioCueServiceProvider).playAlert(
                          fallbackText: 'PathGuard AI is ready.',
                          language: lang,
                          interrupt: true,
                        );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 32, color: accent, semanticLabel: ''),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(body, style: textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
