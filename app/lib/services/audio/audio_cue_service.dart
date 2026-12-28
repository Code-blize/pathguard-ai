import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:pathguard_ai/core/logging/app_error_logger.dart';
import 'package:pathguard_ai/services/audio/language_pack.dart';

enum CueUrgency {
  info,
  nairaScanned,
  caution,
  critical,
  sos,
}

/// Offline-first voice & haptic engine:
/// 1. Attempts bundled 1–2s MP3/OGG clip via just_audio (capped to 1 active prompt).
/// 2. Falls back cleanly to offline FlutterTts if clip asset is not yet bundled.
/// 3. Triggers distinct urgency haptic pulses on every alert.
class AudioCueService {
  AudioCueService({
    required this.logger,
    bool enablePlatformAudio = true,
  })  : _enablePlatformAudio = enablePlatformAudio,
        _player = enablePlatformAudio ? AudioPlayer() : null,
        _tts = enablePlatformAudio ? FlutterTts() : null;

  final AppErrorLogger logger;
  final bool _enablePlatformAudio;
  final AudioPlayer? _player;
  final FlutterTts? _tts;

  bool _muted = false;
  String? _lastSpokenMessage;
  String? _lastClipKey;

  bool get isMuted => _muted;
  String? get lastSpokenMessage => _lastSpokenMessage;

  void setMuted(bool value) => _muted = value;

  Future<void> playAlert({
    required String fallbackText,
    required AppLanguage language,
    String? clipKey,
    CueUrgency urgency = CueUrgency.info,
    bool interrupt = false,
  }) async {
    _lastSpokenMessage = fallbackText;
    _lastClipKey = clipKey;
    await _triggerHaptics(urgency);

    if (_muted || !_enablePlatformAudio) return;

    // Cap to ONE active voice prompt at a time.
    if (interrupt ||
        urgency == CueUrgency.critical ||
        urgency == CueUrgency.sos) {
      await _stopActivePlayback();
    }

    if (clipKey != null && _player != null) {
      final assetPath = 'assets/audio/${language.assetFolder}/$clipKey.mp3';
      try {
        await _player.stop();
        await _player.setAsset(assetPath);
        await _player.play();
        return;
      } catch (_) {
        // Bundled clip not present yet for this language/key -> fall through to offline TTS.
      }
    }

    if (_tts != null) {
      try {
        await _tts.stop();
        await _tts.setLanguage(language.ttsLocale);
        await _tts.setSpeechRate(urgency == CueUrgency.critical ? 0.56 : 0.48);
        await _tts.speak(fallbackText);
      } on MissingPluginException catch (e) {
        logger.recordInfo('AudioCueService', 'Platform TTS unavailable: $e');
      } catch (e, st) {
        logger.recordError('AudioCueService.speak', e, st);
      }
    }
  }

  Future<void> repeatLast({required AppLanguage language}) async {
    final pack = NigerianLanguagePacks.of(language);
    await playAlert(
      fallbackText: _lastSpokenMessage ?? pack.noLastCue,
      clipKey: _lastClipKey,
      language: language,
      urgency: CueUrgency.info,
      interrupt: true,
    );
  }

  Future<void> _stopActivePlayback() async {
    try {
      await _player?.stop();
      await _tts?.stop();
    } catch (e, st) {
      logger.recordError('AudioCueService.stop', e, st);
    }
  }

  Future<void> _triggerHaptics(CueUrgency urgency) async {
    try {
      switch (urgency) {
        case CueUrgency.critical:
          // Rapid double/triple heavy impact = immediate danger
          await HapticFeedback.heavyImpact();
          await Future<void>.delayed(const Duration(milliseconds: 85));
          await HapticFeedback.heavyImpact();
          await Future<void>.delayed(const Duration(milliseconds: 85));
          await HapticFeedback.heavyImpact();
        case CueUrgency.caution:
          // Single medium pulse = caution
          await HapticFeedback.mediumImpact();
        case CueUrgency.nairaScanned:
          // Soft chime / selection click = Naira scanned
          await HapticFeedback.lightImpact();
        case CueUrgency.sos:
          await HapticFeedback.vibrate();
          await Future<void>.delayed(const Duration(milliseconds: 160));
          await HapticFeedback.heavyImpact();
        case CueUrgency.info:
          await HapticFeedback.selectionClick();
      }
    } catch (e, st) {
      logger.recordError('AudioCueService.haptic', e, st);
    }
  }

  Future<void> dispose() async {
    try {
      await _player?.dispose();
      await _tts?.stop();
    } catch (e, st) {
      logger.recordError('AudioCueService.dispose', e, st);
    }
  }
}

final audioCueServiceProvider = Provider<AudioCueService>((ref) {
  final service = AudioCueService(logger: ref.watch(appErrorLoggerProvider));
  ref.onDispose(service.dispose);
  return service;
});
