import 'dart:typed_data';

import 'package:pathguard_ai/core/constants/app_constants.dart';

/// Exact LiteRT input preprocessor matching MODEL_TO_APP_CONTRACT.md:
/// - Layout: NCHW (1, 3, height, width) — channel-first (R plane, G plane, B plane)
/// - Color: RGB
/// - Dtype & Range: float32 normalized [0.0, 1.0]
/// Never uses legacy NHWC layout.
abstract final class NchwPreprocessor {
  /// Converts tightly packed RGB bytes (srcWidth x srcHeight x 3) into a
  /// resized NCHW Float32List of length `3 * dstHeight * dstWidth`.
  static Float32List rgbBytesToNchwFloat32({
    required Uint8List rgbBytes,
    required int srcWidth,
    required int srcHeight,
    required int dstWidth,
    required int dstHeight,
  }) {
    final planeSize = dstWidth * dstHeight;
    final out = Float32List(3 * planeSize);
    final xRatio = srcWidth / dstWidth;
    final yRatio = srcHeight / dstHeight;

    for (var dy = 0; dy < dstHeight; dy++) {
      final sy = (dy * yRatio).floor().clamp(0, srcHeight - 1);
      final rowOffset = dy * dstWidth;
      for (var dx = 0; dx < dstWidth; dx++) {
        final sx = (dx * xRatio).floor().clamp(0, srcWidth - 1);
        final srcIdx = (sy * srcWidth + sx) * 3;
        final dstIdx = rowOffset + dx;

        out[dstIdx] = rgbBytes[srcIdx] / 255.0; // R plane
        out[planeSize + dstIdx] = rgbBytes[srcIdx + 1] / 255.0; // G plane
        out[2 * planeSize + dstIdx] = rgbBytes[srcIdx + 2] / 255.0; // B plane
      }
    }
    return out;
  }

  /// Converts Android CameraImage YUV420 planes directly into NCHW Float32List
  /// (1, 3, dstHeight, dstWidth) in RGB [0.0, 1.0] without intermediate allocations.
  static Float32List yuv420ToNchwFloat32({
    required Uint8List yPlane,
    required Uint8List uPlane,
    required Uint8List vPlane,
    required int srcWidth,
    required int srcHeight,
    required int yRowStride,
    required int uvRowStride,
    required int uvPixelStride,
    required int dstWidth,
    required int dstHeight,
  }) {
    final planeSize = dstWidth * dstHeight;
    final out = Float32List(3 * planeSize);
    final xRatio = srcWidth / dstWidth;
    final yRatio = srcHeight / dstHeight;

    for (var dy = 0; dy < dstHeight; dy++) {
      final sy = (dy * yRatio).floor().clamp(0, srcHeight - 1);
      final dstRow = dy * dstWidth;
      final yRow = sy * yRowStride;
      final uvRow = (sy >> 1) * uvRowStride;

      for (var dx = 0; dx < dstWidth; dx++) {
        final sx = (dx * xRatio).floor().clamp(0, srcWidth - 1);
        final yVal = yPlane[yRow + sx];
        final uvIdx = uvRow + (sx >> 1) * uvPixelStride;
        final uVal = uPlane[uvIdx] - 128;
        final vVal = vPlane[uvIdx] - 128;

        final r = (yVal + 1.402 * vVal).clamp(0.0, 255.0);
        final g = (yVal - 0.344136 * uVal - 0.714136 * vVal).clamp(0.0, 255.0);
        final b = (yVal + 1.772 * uVal).clamp(0.0, 255.0);

        final dstIdx = dstRow + dx;
        out[dstIdx] = r / 255.0;
        out[planeSize + dstIdx] = g / 255.0;
        out[2 * planeSize + dstIdx] = b / 255.0;
      }
    }
    return out;
  }

  /// Computes average frame brightness (0..255) from the Y (luma) plane
  /// using a strided sample so it runs in < 0.2 ms on mid-range Android devices.
  static double computeAverageBrightness(Uint8List yPlane, {int stride = 16}) {
    if (yPlane.isEmpty) return 0.0;
    var sum = 0;
    var count = 0;
    for (var i = 0; i < yPlane.length; i += stride) {
      sum += yPlane[i];
      count++;
    }
    return count == 0 ? 0.0 : sum / count;
  }

  static bool isDimLighting(double avgBrightness) =>
      avgBrightness < AppModelConstants.dimLightLumaThreshold;
}
