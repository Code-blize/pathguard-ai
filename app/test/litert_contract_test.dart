import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pathguard_ai/services/litert/index.dart';

void main() {
  group('LiteRT NCHW Preprocessor & Brightness Check', () {
    test('packs RGB pixels strictly in NCHW (1, 3, H, W) float32 [0.0, 1.0]', () {
      // 2x1 RGB image: pixel 0 = (255, 0, 127), pixel 1 = (0, 255, 255)
      final rgb = Uint8List.fromList([255, 0, 127, 0, 255, 255]);
      final tensor = NchwPreprocessor.rgbBytesToNchwFloat32(
        rgbBytes: rgb,
        srcWidth: 2,
        srcHeight: 1,
        dstWidth: 2,
        dstHeight: 1,
      );

      expect(tensor.length, 6);
      // R plane: [1.0, 0.0]
      expect(tensor[0], closeTo(1.0, 1e-5));
      expect(tensor[1], closeTo(0.0, 1e-5));
      // G plane: [0.0, 1.0]
      expect(tensor[2], closeTo(0.0, 1e-5));
      expect(tensor[3], closeTo(1.0, 1e-5));
      // B plane: [127/255, 1.0]
      expect(tensor[4], closeTo(127 / 255.0, 1e-5));
      expect(tensor[5], closeTo(1.0, 1e-5));
    });

    test('flags dim lighting when average luma is below threshold', () {
      final darkY = Uint8List.fromList(List<int>.filled(128, 30));
      final brightY = Uint8List.fromList(List<int>.filled(128, 140));

      expect(
        NchwPreprocessor.isDimLighting(
          NchwPreprocessor.computeAverageBrightness(darkY),
        ),
        isTrue,
      );
      expect(
        NchwPreprocessor.isDimLighting(
          NchwPreprocessor.computeAverageBrightness(brightY),
        ),
        isFalse,
      );
    });
  });

  group('YoloOutputDecoder (w8a32 + static INT8 NMS + Naira)', () {
    test('decodes w8a32 (1, max_det, 6) output in input pixels without NMS', () {
      final detections = YoloOutputDecoder.decodeW8a32Output(
        detections: [
          [100.0, 200.0, 260.0, 390.0, 0.88, 0.0], // open_gutter center
          [10.0, 10.0, 40.0, 40.0, 0.20, 4.0], // below threshold
        ],
        inputSize: 416,
      );

      expect(detections, hasLength(1));
      expect(detections.first.label, 'open_gutter');
      expect(detections.first.zone, HazardZone.center);
    });

    test('decodes static INT8 (4+C, anchors) and suppresses overlapping boxes via NMS', () {
      // 9 channels (4 box + 5 classes), 2 overlapping anchors for open_gutter (class 0)
      final raw = <List<double>>[
        [0.50, 0.51], // cx
        [0.60, 0.60], // cy
        [0.30, 0.30], // w
        [0.30, 0.30], // h
        [0.92, 0.85], // class 0: open_gutter
        [0.01, 0.01], // class 1
        [0.01, 0.01], // class 2
        [0.01, 0.01], // class 3
        [0.01, 0.01], // class 4
      ];

      final kept = YoloOutputDecoder.decodeStaticInt8Output(
        rawChannelsByAnchors: raw,
        inputSize: 416,
      );

      expect(kept, hasLength(1));
      expect(kept.first.label, 'open_gutter');
      expect(kept.first.confidence, closeTo(0.92, 1e-6));
    });

    test('identifies redesigned ₦1,000 and rejects unclear_background honestly', () {
      final valid = YoloOutputDecoder.decodeNairaProbabilities(
        scores: [0.01, 0.01, 0.01, 0.01, 0.02, 0.93, 0.01],
        inferenceMs: 31,
      );
      expect(valid.isReliable, isTrue);
      expect(valid.denominationNaira, 1000);
      expect(valid.isRedesigned, isTrue);

      final rejected = YoloOutputDecoder.decodeNairaProbabilities(
        scores: [0.05, 0.05, 0.05, 0.05, 0.05, 0.05, 0.70],
        inferenceMs: 29,
      );
      expect(rejected.isReliable, isFalse);
      expect(rejected.denominationNaira, 0);
    });
  });
}
