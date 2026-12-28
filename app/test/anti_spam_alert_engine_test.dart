import 'package:flutter_test/flutter_test.dart';
import 'package:pathguard_ai/services/litert/index.dart';

void main() {
  group('AntiSpamAlertEngine (Phase 3 Spec)', () {
    const vehicle = DetectedHazard(
      classIndex: 3,
      label: 'vehicle',
      confidence: 0.89,
      x1: 20,
      y1: 100,
      x2: 120,
      y2: 260,
      zone: HazardZone.left,
    );
    const gutter = DetectedHazard(
      classIndex: 0,
      label: 'open_gutter',
      confidence: 0.92,
      x1: 140,
      y1: 240,
      x2: 280,
      y2: 400,
      zone: HazardZone.center,
    );

    test('requires 3 consecutive frames for P1 vehicle and 2 frames for P0 open_gutter', () {
      var now = DateTime(2026, 12, 28, 14, 0, 0);
      final engine = AntiSpamAlertEngine(clock: () => now);

      // Single/double frame vehicle -> suppressed
      expect(engine.processFrame([vehicle]), isNull);
      expect(engine.processFrame([vehicle]), isNull);

      // 3rd consecutive frame -> fires P1 vehicle
      final vAlert = engine.processFrame([vehicle]);
      expect(vAlert, isNotNull);
      expect(vAlert!.hazardLabel, 'vehicle');
      expect(vAlert.priority, AlertPriority.p1High);

      // Immediately while vehicle audio is still active (500ms later),
      // 2 frames of open_gutter MUST preempt vehicle!
      now = now.add(const Duration(milliseconds: 500));
      expect(engine.processFrame([gutter]), isNull);
      final gAlert = engine.processFrame([gutter]);
      expect(gAlert, isNotNull);
      expect(gAlert!.hazardLabel, 'open_gutter');
      expect(gAlert.priority, AlertPriority.p0Critical);
      expect(gAlert.shouldInterrupt, isTrue);

      // Next frame within 2s P0 cooldown -> suppressed
      now = now.add(const Duration(milliseconds: 800));
      expect(engine.processFrame([gutter]), isNull);
    });
  });
}
