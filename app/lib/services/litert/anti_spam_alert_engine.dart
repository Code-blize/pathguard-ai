import 'package:flutter/foundation.dart';
import 'package:pathguard_ai/services/litert/yolo_output_decoder.dart';

enum AlertPriority {
  p2Medium(1),
  p1High(2),
  p0Critical(3);

  const AlertPriority(this.rank);
  final int rank;
}

@immutable
class AntiSpamAlertDecision {
  const AntiSpamAlertDecision({
    required this.hazardLabel,
    required this.zone,
    required this.priority,
    required this.confidence,
    required this.shouldInterrupt,
    required this.timestamp,
  });

  final String hazardLabel;
  final HazardZone zone;
  final AlertPriority priority;
  final double confidence;
  final bool shouldInterrupt;
  final DateTime timestamp;
}

/// Phase 3 Anti-Spam Alert Engine:
/// 1. Requires persistence across 2 consecutive frames (P0) or 3 frames (P1/P2).
/// 2. Enforces 2–4 second per-class cooldowns.
/// 3. Applies strict priority overrides: `open_gutter` & `head_level_obstacle`
///    preempt `vehicle`, `stairs_steps`, and `person`.
class AntiSpamAlertEngine {
  AntiSpamAlertEngine({DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final Map<String, int> _consecutiveCounts = <String, int>{};
  final Map<String, DateTime> _lastEmittedAt = <String, DateTime>{};
  AlertPriority? _activePriority;
  DateTime? _activePromptUntil;

  static AlertPriority priorityForLabel(String label) {
    return switch (label) {
      'open_gutter' || 'head_level_obstacle' => AlertPriority.p0Critical,
      'stairs_steps' || 'vehicle' => AlertPriority.p1High,
      _ => AlertPriority.p2Medium,
    };
  }

  static int requiredFramesFor(AlertPriority priority) =>
      priority == AlertPriority.p0Critical ? 2 : 3;

  static Duration cooldownFor(AlertPriority priority) {
    return switch (priority) {
      AlertPriority.p0Critical => const Duration(seconds: 2),
      AlertPriority.p1High => const Duration(seconds: 3),
      AlertPriority.p2Medium => const Duration(seconds: 4),
    };
  }

  /// Processes one frame of detections and returns at most ONE highest-priority
  /// alert that passes persistence, cooldown, and preemption gates.
  AntiSpamAlertDecision? processFrame(List<DetectedHazard> frameDetections) {
    final now = _clock();
    final presentLabels = <String, DetectedHazard>{};

    for (final det in frameDetections) {
      final existing = presentLabels[det.label];
      if (existing == null || det.confidence > existing.confidence) {
        presentLabels[det.label] = det;
      }
    }

    // Reset streak for labels absent in this frame.
    for (final tracked in _consecutiveCounts.keys.toList()) {
      if (!presentLabels.containsKey(tracked)) {
        _consecutiveCounts[tracked] = 0;
      }
    }

    // Increment streak for labels present in this frame and pick highest-priority eligible.
    DetectedHazard? winner;
    AlertPriority? winnerPriority;

    for (final entry in presentLabels.entries) {
      final label = entry.key;
      final det = entry.value;
      final nextCount = (_consecutiveCounts[label] ?? 0) + 1;
      _consecutiveCounts[label] = nextCount;

      final priority = priorityForLabel(label);
      if (nextCount < requiredFramesFor(priority)) continue;

      final lastSent = _lastEmittedAt[label];
      if (lastSent != null && now.difference(lastSent) < cooldownFor(priority)) {
        continue;
      }

      if (winner == null ||
          priority.rank > winnerPriority!.rank ||
          (priority.rank == winnerPriority.rank &&
              det.confidence > winner.confidence)) {
        winner = det;
        winnerPriority = priority;
      }
    }

    if (winner == null || winnerPriority == null) return null;

    // Enforce single active voice prompt cap unless higher priority preempts.
    final promptActive =
        _activePromptUntil != null && now.isBefore(_activePromptUntil!);
    final canPreempt =
        _activePriority != null && winnerPriority.rank > _activePriority!.rank;

    if (promptActive && !canPreempt) {
      return null;
    }

    _lastEmittedAt[winner.label] = now;
    _activePriority = winnerPriority;
    _activePromptUntil = now.add(const Duration(milliseconds: 1800));

    return AntiSpamAlertDecision(
      hazardLabel: winner.label,
      zone: winner.zone,
      priority: winnerPriority,
      confidence: winner.confidence,
      shouldInterrupt: winnerPriority == AlertPriority.p0Critical || canPreempt,
      timestamp: now,
    );
  }

  void reset() {
    _consecutiveCounts.clear();
    _lastEmittedAt.clear();
    _activePriority = null;
    _activePromptUntil = null;
  }
}
