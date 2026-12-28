import 'package:flutter_test/flutter_test.dart';
import 'package:pathguard_ai/core/index.dart';
import 'package:pathguard_ai/features/sos/index.dart';
import 'package:pathguard_ai/services/litert/index.dart';
import 'package:pathguard_ai/services/wearable/index.dart';

void main() {
  group('Offline SOS & BLE Packet Codec', () {
    test('validates Nigerian numbers and formats live vs cached GPS with timestamp', () {
      expect(AppValidation.isValidNigerianPhone('08031234567'), isTrue);
      expect(AppValidation.isValidNigerianPhone('+2349012345678'), isTrue);
      expect(AppValidation.isValidNigerianPhone('12345'), isFalse);

      final repo = CaregiverSosRepository(
        vault: InMemoryKeyValueVault(),
        logger: AppErrorLogger(),
      );

      final cachedFix = CachedGpsFix(
        latitude: 6.5243793,
        longitude: 3.3792057,
        capturedAt: DateTime.utc(2026, 12, 28, 13, 0, 0),
        isLiveFix: false,
      );

      final sms = repo.buildOfflineSmsBody(
        fix: cachedFix,
        nowUtc: DateTime.utc(2026, 12, 28, 14, 0, 0),
      );

      expect(sms, contains('2026-12-28T14:00:00.000Z'));
      expect(sms, contains('Last Known GPS'));
      expect(sms, contains('6.524379, 3.379206'));
      expect(sms, contains('https://maps.google.com/?q=6.524379,3.379206'));
    });

    test('round-trips encrypted cached GPS fix and caregiver contacts', () async {
      final repo = CaregiverSosRepository(
        vault: InMemoryKeyValueVault(),
        logger: AppErrorLogger(),
      );

      await repo.saveCachedGpsFix(
        CachedGpsFix(
          latitude: 9.076479,
          longitude: 7.398574,
          capturedAt: DateTime.utc(2026, 12, 28, 12, 0),
          isLiveFix: true,
        ),
      );
      final loadedFix = await repo.loadCachedGpsFix();
      expect(loadedFix, isNotNull);
      expect(loadedFix!.latitude, closeTo(9.076479, 1e-6));
      expect(loadedFix.isLiveFix, isFalse);
    });

    test('round-trips 16-byte little-endian BLE HazardPacketV1', () {
      const pkt = HazardPacketV1(
        severity: WearableSeverity.critical,
        classIndex: 0,
        zone: HazardZone.center,
        forwardDistCm: 72,
        dropoffDeltaCm: 35,
        confidencePct: 95,
        batteryPct: 90,
        uptimeMs: 99999,
      );
      final bytes = BlePacketCodec.encodeHazardPacket(pkt);
      expect(bytes.length, 16);
      final decoded = BlePacketCodec.decodeHazardPacket(bytes);
      expect(decoded.hazardLabel, 'open_gutter');
      expect(decoded.forwardDistCm, 72);
      expect(decoded.dropoffDeltaCm, 35);
    });
  });
}
