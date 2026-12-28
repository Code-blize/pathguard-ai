import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:pathguard_ai/core/constants/app_constants.dart';

enum HazardZone {
  left,
  center,
  right,
}

@immutable
class DetectedHazard {
  const DetectedHazard({
    required this.classIndex,
    required this.label,
    required this.confidence,
    required this.x1,
    required this.y1,
    required this.x2,
    required this.y2,
    required this.zone,
  });

  final int classIndex;
  final String label;
  final double confidence;
  final double x1;
  final double y1;
  final double x2;
  final double y2;
  final HazardZone zone;
}

@immutable
class NairaPrediction {
  const NairaPrediction({
    required this.classIndex,
    required this.label,
    required this.denominationNaira,
    required this.isRedesigned,
    required this.confidence,
    required this.isReliable,
    required this.inferenceMs,
  });

  final int classIndex;
  final String label;
  final int denominationNaira;
  final bool isRedesigned;
  final double confidence;
  final bool isReliable;
  final int inferenceMs;
}

/// Dual-format LiteRT output decoder matching MODEL_TO_APP_CONTRACT.md:
/// - Mode A: w8a32 + nms=False -> (1, max_det, 6) in input pixel coordinates (no NMS needed)
/// - Mode B: Static INT8 (quantize=8) -> (1, 4+C, anchors) normalized 0..1 (runs Dart NMS)
abstract final class YoloOutputDecoder {
  static List<DetectedHazard> decodeW8a32Output({
    required List<List<double>> detections,
    required int inputSize,
    List<String> labels = AppModelConstants.hazardLabels,
    double scoreThreshold = AppModelConstants.hazardScoreThreshold,
  }) {
    final results = <DetectedHazard>[];
    for (final row in detections) {
      if (row.length < 6) continue;
      final score = row[4];
      if (score < scoreThreshold) continue;
      final classIndex = row[5].round();
      if (classIndex < 0 || classIndex >= labels.length) continue;

      final x1 = row[0].clamp(0.0, inputSize.toDouble());
      final y1 = row[1].clamp(0.0, inputSize.toDouble());
      final x2 = row[2].clamp(0.0, inputSize.toDouble());
      final y2 = row[3].clamp(0.0, inputSize.toDouble());
      final centerNorm = ((x1 + x2) * 0.5) / inputSize;

      results.add(
        DetectedHazard(
          classIndex: classIndex,
          label: labels[classIndex],
          confidence: score,
          x1: x1,
          y1: y1,
          x2: x2,
          y2: y2,
          zone: _zoneFromCenterX(centerNorm),
        ),
      );
    }
    results.sort((a, b) => b.confidence.compareTo(a.confidence));
    return results;
  }

  /// Decodes raw `(4 + C, anchors)` matrix from static INT8 export (normalized 0..1)
  /// and applies class-aware Non-Maximum Suppression (NMS).
  static List<DetectedHazard> decodeStaticInt8Output({
    required List<List<double>> rawChannelsByAnchors,
    required int inputSize,
    List<String> labels = AppModelConstants.hazardLabels,
    double scoreThreshold = AppModelConstants.hazardScoreThreshold,
    double iouThreshold = AppModelConstants.nmsIouThreshold,
  }) {
    final expectedChannels = 4 + labels.length;
    if (rawChannelsByAnchors.length < expectedChannels) {
      throw FormatException(
        'Expected at least $expectedChannels channels, got ${rawChannelsByAnchors.length}.',
      );
    }
    final numAnchors = rawChannelsByAnchors.first.length;
    final candidates = <DetectedHazard>[];

    for (var a = 0; a < numAnchors; a++) {
      var bestClass = -1;
      var bestScore = scoreThreshold;
      for (var c = 0; c < labels.length; c++) {
        final score = rawChannelsByAnchors[4 + c][a];
        if (score >= bestScore) {
          bestScore = score;
          bestClass = c;
        }
      }
      if (bestClass < 0) continue;

      final cx = rawChannelsByAnchors[0][a] * inputSize;
      final cy = rawChannelsByAnchors[1][a] * inputSize;
      final w = rawChannelsByAnchors[2][a] * inputSize;
      final h = rawChannelsByAnchors[3][a] * inputSize;

      final x1 = (cx - w * 0.5).clamp(0.0, inputSize.toDouble());
      final y1 = (cy - h * 0.5).clamp(0.0, inputSize.toDouble());
      final x2 = (cx + w * 0.5).clamp(0.0, inputSize.toDouble());
      final y2 = (cy + h * 0.5).clamp(0.0, inputSize.toDouble());

      candidates.add(
        DetectedHazard(
          classIndex: bestClass,
          label: labels[bestClass],
          confidence: bestScore,
          x1: x1,
          y1: y1,
          x2: x2,
          y2: y2,
          zone: _zoneFromCenterX(cx / inputSize),
        ),
      );
    }

    return _applyClassAwareNms(candidates, iouThreshold: iouThreshold);
  }

  /// Decodes 7-class Naira classifier probabilities (or raw logits) with explicit
  /// `unclear_background` rejection and < 0.75 confidence abstention.
  static NairaPrediction decodeNairaProbabilities({
    required List<double> scores,
    required int inferenceMs,
    List<String> labels = AppModelConstants.nairaLabels,
    double confidenceThreshold = AppModelConstants.minNairaConfidence,
  }) {
    if (scores.isEmpty) {
      return NairaPrediction(
        classIndex: labels.length - 1,
        label: 'unclear_background',
        denominationNaira: 0,
        isRedesigned: false,
        confidence: 0.0,
        isReliable: false,
        inferenceMs: inferenceMs,
      );
    }

    final probs = _ensureProbabilities(scores);
    var bestIdx = 0;
    var bestProb = probs[0];
    for (var i = 1; i < probs.length && i < labels.length; i++) {
      if (probs[i] > bestProb) {
        bestProb = probs[i];
        bestIdx = i;
      }
    }

    final label = labels[bestIdx];
    final (naira, isNew) = _parseNairaLabel(label);
    final reliable = label != 'unclear_background' &&
        naira > 0 &&
        bestProb >= confidenceThreshold;

    return NairaPrediction(
      classIndex: bestIdx,
      label: label,
      denominationNaira: reliable ? naira : 0,
      isRedesigned: isNew,
      confidence: bestProb,
      isReliable: reliable,
      inferenceMs: inferenceMs,
    );
  }

  static List<double> _ensureProbabilities(List<double> values) {
    final sum = values.fold<double>(0.0, (a, b) => a + b);
    final allInRange = values.every((v) => v >= 0.0 && v <= 1.0);
    if (allInRange && (sum - 1.0).abs() < 0.05) {
      return values;
    }
    final maxVal = values.reduce(math.max);
    final exps = values.map((v) => math.exp(v - maxVal)).toList(growable: false);
    final expSum = exps.fold<double>(0.0, (a, b) => a + b);
    return exps.map((e) => e / expSum).toList(growable: false);
  }

  static (int, bool) _parseNairaLabel(String label) {
    return switch (label) {
      'naira_200_old' => (200, false),
      'naira_200_new' => (200, true),
      'naira_500_old' => (500, false),
      'naira_500_new' => (500, true),
      'naira_1000_old' => (1000, false),
      'naira_1000_new' => (1000, true),
      _ => (0, false),
    };
  }

  static List<DetectedHazard> _applyClassAwareNms(
    List<DetectedHazard> candidates, {
    required double iouThreshold,
  }) {
    candidates.sort((a, b) => b.confidence.compareTo(a.confidence));
    final kept = <DetectedHazard>[];

    for (final candidate in candidates) {
      var suppressed = false;
      for (final existing in kept) {
        if (existing.classIndex == candidate.classIndex &&
            _iou(existing, candidate) >= iouThreshold) {
          suppressed = true;
          break;
        }
      }
      if (!suppressed) kept.add(candidate);
    }
    return kept;
  }

  static double _iou(DetectedHazard a, DetectedHazard b) {
    final interX1 = math.max(a.x1, b.x1);
    final interY1 = math.max(a.y1, b.y1);
    final interX2 = math.min(a.x2, b.x2);
    final interY2 = math.min(a.y2, b.y2);

    final interW = math.max(0.0, interX2 - interX1);
    final interH = math.max(0.0, interY2 - interY1);
    final interArea = interW * interH;
    if (interArea <= 0.0) return 0.0;

    final areaA = math.max(0.0, a.x2 - a.x1) * math.max(0.0, a.y2 - a.y1);
    final areaB = math.max(0.0, b.x2 - b.x1) * math.max(0.0, b.y2 - b.y1);
    final union = areaA + areaB - interArea;
    return union <= 0.0 ? 0.0 : interArea / union;
  }

  static HazardZone _zoneFromCenterX(double normX) {
    if (normX < 0.33) return HazardZone.left;
    if (normX > 0.67) return HazardZone.right;
    return HazardZone.center;
  }
}
