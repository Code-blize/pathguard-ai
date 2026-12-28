import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pathguard_ai/core/index.dart';
import 'package:pathguard_ai/features/hazards/providers/hazard_navigation_controller.dart';
import 'package:pathguard_ai/services/audio/index.dart';
import 'package:pathguard_ai/services/wearable/index.dart';

/// Phase 0/1 Two-Mode Giant High-Contrast Home Hub:
/// - Upper half-screen: Hazard Navigation Mode
/// - Lower half-screen: Naira Note Check Mode
/// - Dedicated bottom bar: Emergency Caregiver SOS (3s cancel countdown)
class NavigationHubScreen extends ConsumerWidget {
  const NavigationHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hazardState = ref.watch(hazardNavigationControllerProvider);
    final lang = ref.watch(appLanguageProvider);
    final semantics = context.semanticColors;

    ref.listen<AsyncValue<ButtonEventPacketV1>>(
      wearableButtonStreamProvider,
      (_, next) {
        next.whenData((event) {
          switch (event.eventType) {
            case WearableButtonEventType.shortPressNaira:
              context.push('/naira');
            case WearableButtonEventType.doublePressRepeat:
              ref.read(hazardNavigationControllerProvider.notifier).repeatLast();
            case WearableButtonEventType.longPressSos:
              context.push('/sos');
            case WearableButtonEventType.triplePressMute:
              ref.read(hazardNavigationControllerProvider.notifier).toggleMute();
          }
        });
      },
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('PathGuard AI'),
        actions: [
          IconButton(
            tooltip: hazardState.isMuted ? 'Unmute voice alerts' : 'Mute voice alerts',
            iconSize: 28,
            constraints: const BoxConstraints(
              minWidth: AppSpacing.minTouchTarget,
              minHeight: AppSpacing.minTouchTarget,
            ),
            onPressed: () => ref
                .read(hazardNavigationControllerProvider.notifier)
                .toggleMute(),
            icon: Icon(
              hazardState.isMuted
                  ? Icons.volume_off_rounded
                  : Icons.volume_up_rounded,
            ),
          ),
          IconButton(
            tooltip: 'Settings and language (${lang.displayName})',
            iconSize: 28,
            constraints: const BoxConstraints(
              minWidth: AppSpacing.minTouchTarget,
              minHeight: AppSpacing.minTouchTarget,
            ),
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Giant Upper Half-Screen Mode 1: Hazard Navigation
              Expanded(
                child: HalfScreenModeButton(
                  title: 'HAZARD NAVIGATION',
                  subtitle: 'Open gutters, head obstacles, steps & vehicles (Offline)',
                  semanticLabel: 'Hazard Navigation Mode',
                  semanticHint:
                      'Opens offline street hazard camera and audio alerts',
                  icon: Icons.directions_walk_rounded,
                  backgroundColor: semantics.active,
                  foregroundColor: semantics.onActive,
                  onPressed: () {
                    ref.read(audioCueServiceProvider).playAlert(
                          fallbackText: 'Opening Hazard Navigation.',
                          language: lang,
                          interrupt: true,
                        );
                    context.push('/hazards');
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Giant Lower Half-Screen Mode 2: Naira Check
              Expanded(
                child: HalfScreenModeButton(
                  title: 'NAIRA NOTE CHECK',
                  subtitle: 'Verify old & redesigned ₦200, ₦500, ₦1,000 offline',
                  semanticLabel: 'Naira Note Check Mode',
                  semanticHint: 'Opens offline old and redesigned Naira verifier',
                  icon: Icons.payments_rounded,
                  backgroundColor: semantics.clear,
                  foregroundColor: semantics.onClear,
                  onPressed: () {
                    ref.read(audioCueServiceProvider).playAlert(
                          fallbackText: 'Opening Naira Note Check.',
                          language: lang,
                          interrupt: true,
                        );
                    context.push('/naira');
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Dedicated Bottom Emergency SOS Trigger
              AccessibleActionButton(
                label: 'EMERGENCY CAREGIVER SOS (3s CANCEL)',
                semanticHint:
                    'Opens offline GPS SMS emergency SOS with 3-second cancel countdown',
                icon: Icons.sos_rounded,
                backgroundColor: semantics.critical,
                foregroundColor: semantics.onCritical,
                onPressed: () => context.push('/sos'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
