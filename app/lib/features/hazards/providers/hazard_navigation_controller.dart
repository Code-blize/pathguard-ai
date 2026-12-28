import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathguard_ai/services/audio/index.dart';
import 'package:pathguard_ai/services/litert/index.dart';
import 'package:pathguard_ai/services/wearable/index.dart';

class ActiveHazardState {
  const ActiveHazardState({
    required this.priority,
    required this.headline,
    required this.detail,
    this.isMuted = false,
    this.isClear = true,
  });

  final AlertPriority priority;
  final String headline;
  final String detail;
  final bool isMuted;
  final bool isClear;

  ActiveHazardState copyWith({
    AlertPriority? priority,
    String? headline,
    String? detail,
    bool? isMuted,
    bool? isClear,
  }) {
    return ActiveHazardState(
      priority: priority ?? this.priority,
      headline: headline ?? this.headline,
      detail: detail ?? this.detail,
      isMuted: isMuted ?? this.isMuted,
      isClear: isClear ?? this.isClear,
    );
  }
}

final antiSpamAlertEngineProvider = Provider<AntiSpamAlertEngine>(
  (ref) => AntiSpamAlertEngine(),
);

class HazardNavigationController extends Notifier<ActiveHazardState> {
  StreamSubscription<HazardPacketV1>? _wearableSub;

  @override
  ActiveHazardState build() {
    final wearable = ref.watch(wearableServiceProvider);
    _wearableSub?.cancel();
    _wearableSub = wearable.hazardStream.listen(_handleWearablePacket);
    ref.onDispose(() => _wearableSub?.cancel());

    final lang = ref.read(appLanguageProvider);
    return ActiveHazardState(
      priority: AlertPriority.p2Medium,
      headline: NigerianLanguagePacks.of(lang).clearPath,
      detail: '100% offline • 5-class hazard protection active',
      isMuted: ref.read(audioCueServiceProvider).isMuted,
      isClear: true,
    );
  }

  /// Processes a frame of LiteRT detections through the 2–3 frame persistence
  /// & 2–4s per-class cooldown AntiSpamAlertEngine.
  void processLiteRtFrame(List<DetectedHazard> detections) {
    final engine = ref.read(antiSpamAlertEngineProvider);
    final decision = engine.processFrame(detections);
    if (decision == null) return;

    final lang = ref.read(appLanguageProvider);
    final pack = NigerianLanguagePacks.of(lang);
    final isCritical = decision.priority == AlertPriority.p0Critical;
    final spoken = pack.buildHazardCue(
      hazardLabel: decision.hazardLabel,
      zone: decision.zone,
      isCritical: isCritical,
    );

    state = state.copyWith(
      priority: decision.priority,
      headline: spoken,
      detail:
          'LiteRT (${decision.hazardLabel}) • ${(decision.confidence * 100).round()}% confidence',
      isClear: false,
    );

    ref.read(audioCueServiceProvider).playAlert(
          fallbackText: spoken,
          clipKey: decision.hazardLabel,
          language: lang,
          urgency: isCritical ? CueUrgency.critical : CueUrgency.caution,
          interrupt: decision.shouldInterrupt,
        );
  }

  void _handleWearablePacket(HazardPacketV1 packet) {
    if (packet.severity == WearableSeverity.clear) {
      resetClear();
      return;
    }
    final lang = ref.read(appLanguageProvider);
    final pack = NigerianLanguagePacks.of(lang);
    final priority = AntiSpamAlertEngine.priorityForLabel(packet.hazardLabel);
    final isCritical = packet.severity == WearableSeverity.critical ||
        priority == AlertPriority.p0Critical;

    final spoken = pack.buildHazardCue(
      hazardLabel: packet.hazardLabel,
      zone: packet.zone,
      isCritical: isCritical,
      distanceCm: packet.forwardDistCm,
    );

    state = state.copyWith(
      priority: priority,
      headline: spoken,
      detail:
          'Wearable BLE • ${packet.forwardDistCm} cm • ${packet.confidencePct}% confidence',
      isClear: false,
    );

    ref.read(audioCueServiceProvider).playAlert(
          fallbackText: spoken,
          clipKey: packet.hazardLabel,
          language: lang,
          urgency: isCritical ? CueUrgency.critical : CueUrgency.caution,
          interrupt: isCritical,
        );
  }

  Future<void> repeatLast() async {
    final lang = ref.read(appLanguageProvider);
    await ref.read(audioCueServiceProvider).repeatLast(language: lang);
  }

  void toggleMute() {
    final audio = ref.read(audioCueServiceProvider);
    final next = !state.isMuted;
    audio.setMuted(next);
    state = state.copyWith(isMuted: next);
  }

  void resetClear() {
    ref.read(antiSpamAlertEngineProvider).reset();
    final lang = ref.read(appLanguageProvider);
    state = state.copyWith(
      priority: AlertPriority.p2Medium,
      headline: NigerianLanguagePacks.of(lang).clearPath,
      detail: 'Path clear • Listening offline',
      isClear: true,
    );
  }
}

final hazardNavigationControllerProvider =
    NotifierProvider<HazardNavigationController, ActiveHazardState>(
  HazardNavigationController.new,
);
