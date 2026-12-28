import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathguard_ai/services/litert/yolo_output_decoder.dart';

/// Isolated classifier contract for Naira Check.
/// Phase 2 swaps in LiteRtNairaClassifier using IsolateInterpreter + NCHW (1,3,224,224).
abstract class NairaClassifierService {
  Future<NairaPrediction> classify({String? forcedLabel});
}

class OfflineContractNairaClassifier implements NairaClassifierService {
  int _cycle = 0;

  static const List<List<double>> _sampleProbabilities = [
    // [200_old, 200_new, 500_old, 500_new, 1000_old, 1000_new, unclear_bg]
    [0.01, 0.01, 0.01, 0.01, 0.02, 0.93, 0.01], // ₦1,000 redesigned
    [0.01, 0.01, 0.91, 0.03, 0.01, 0.01, 0.02], // ₦500 old
    [0.02, 0.90, 0.02, 0.02, 0.01, 0.01, 0.02], // ₦200 redesigned
    [0.12, 0.10, 0.14, 0.11, 0.10, 0.08, 0.35], // unclear_background
    [0.01, 0.01, 0.02, 0.02, 0.92, 0.01, 0.01], // ₦1,000 old
  ];

  @override
  Future<NairaPrediction> classify({String? forcedLabel}) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (forcedLabel != null) {
      final probs = List<double>.filled(7, 0.01);
      final idx = switch (forcedLabel) {
        'naira_200_old' => 0,
        'naira_200_new' => 1,
        'naira_500_old' => 2,
        'naira_500_new' => 3,
        'naira_1000_old' => 4,
        'naira_1000_new' => 5,
        _ => 6,
      };
      probs[idx] = idx == 6 ? 0.52 : 0.94;
      return YoloOutputDecoder.decodeNairaProbabilities(
        scores: probs,
        inferenceMs: 32,
      );
    }

    final scores = _sampleProbabilities[_cycle % _sampleProbabilities.length];
    _cycle++;
    return YoloOutputDecoder.decodeNairaProbabilities(
      scores: scores,
      inferenceMs: 34,
    );
  }
}

final nairaClassifierServiceProvider = Provider<NairaClassifierService>(
  (ref) => OfflineContractNairaClassifier(),
);

class NairaCheckNotifier extends AsyncNotifier<NairaPrediction?> {
  @override
  Future<NairaPrediction?> build() async => null;

  Future<NairaPrediction> scan({String? forcedLabel}) async {
    state = const AsyncLoading();
    final prediction = await ref
        .read(nairaClassifierServiceProvider)
        .classify(forcedLabel: forcedLabel);
    state = AsyncData(prediction);
    return prediction;
  }
}

final nairaCheckProvider =
    AsyncNotifierProvider<NairaCheckNotifier, NairaPrediction?>(
  NairaCheckNotifier.new,
);
