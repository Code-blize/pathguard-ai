import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:pathguard_ai/core/constants/app_constants.dart';
import 'package:pathguard_ai/core/logging/app_error_logger.dart';
import 'package:pathguard_ai/core/storage/secure_vault.dart';
import 'package:pathguard_ai/features/sos/domain/caregiver_contact.dart';
import 'package:url_launcher/url_launcher.dart';

const String _caregiverStorageKey = 'pathguard_encrypted_caregivers_v1';
const String _cachedGpsKey = 'pathguard_encrypted_last_gps_v1';

class CaregiverSosRepository {
  CaregiverSosRepository({
    required this.vault,
    required this.logger,
  });

  final KeyValueVault vault;
  final AppErrorLogger logger;

  Future<List<CaregiverContact>> loadContacts() async {
    try {
      final raw = await vault.read(_caregiverStorageKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((item) => CaregiverContact.fromJson(item as Map<String, dynamic>))
          .toList(growable: false);
    } catch (e, st) {
      logger.recordError('CaregiverSosRepository.loadContacts', e, st);
      return const [];
    }
  }

  Future<void> saveContacts(List<CaregiverContact> contacts) async {
    await vault.write(
      _caregiverStorageKey,
      jsonEncode(contacts.map((c) => c.toJson()).toList()),
    );
  }

  Future<CachedGpsFix?> loadCachedGpsFix() async {
    try {
      final raw = await vault.read(_cachedGpsKey);
      if (raw == null || raw.isEmpty) return null;
      return CachedGpsFix.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (e, st) {
      logger.recordError('CaregiverSosRepository.loadCachedGpsFix', e, st);
      return null;
    }
  }

  Future<void> saveCachedGpsFix(CachedGpsFix fix) async {
    await vault.write(_cachedGpsKey, jsonEncode(fix.toJson()));
  }

  /// Fetches live GNSS coordinates with 6s timeout; if indoors or Airplane Mode
  /// cold-start times out, falls back cleanly to OS last-known and encrypted cached fix.
  Future<CachedGpsFix?> resolveBestAvailableFix() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (serviceEnabled) {
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.always ||
            permission == LocationPermission.whileInUse) {
          try {
            final live = await Geolocator.getCurrentPosition(
              locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.high,
                distanceFilter: 15,
                timeLimit: Duration(seconds: 6),
              ),
            );
            final fix = CachedGpsFix(
              latitude: live.latitude,
              longitude: live.longitude,
              capturedAt: DateTime.now().toUtc(),
              isLiveFix: true,
            );
            await saveCachedGpsFix(fix);
            return fix;
          } catch (_) {
            final lastOs = await Geolocator.getLastKnownPosition();
            if (lastOs != null) {
              final fix = CachedGpsFix(
                latitude: lastOs.latitude,
                longitude: lastOs.longitude,
                capturedAt: lastOs.timestamp.toUtc(),
                isLiveFix: false,
              );
              await saveCachedGpsFix(fix);
              return fix;
            }
          }
        }
      }
    } catch (e, st) {
      logger.recordError('CaregiverSosRepository.resolveFix', e, st);
    }
    return loadCachedGpsFix();
  }

  String buildOfflineSmsBody({
    required CachedGpsFix? fix,
    required DateTime nowUtc,
  }) {
    final ts = nowUtc.toUtc().toIso8601String();
    if (fix != null) {
      final lat = AppValidation.formatCoordinate(fix.latitude);
      final lng = AppValidation.formatCoordinate(fix.longitude);
      final fixTag = fix.isLiveFix
          ? 'Live GPS'
          : 'Last Known GPS @ ${fix.capturedAt.toUtc().toIso8601String()}';
      return 'PATHGUARD AI SOS [$ts]: I need assistance right now. '
          '$fixTag: $lat, $lng '
          'Map: https://maps.google.com/?q=$lat,$lng';
    }
    return 'PATHGUARD AI SOS [$ts]: I need assistance right now. '
        'GPS signal was unavailable indoors; please call me immediately.';
  }

  Future<SosDispatchResult> triggerOfflineSos({
    required CaregiverContact recipient,
    bool dryRun = false,
  }) async {
    final nowUtc = DateTime.now().toUtc();
    final fix = dryRun
        ? CachedGpsFix(
            latitude: 6.524379,
            longitude: 3.379206,
            capturedAt: nowUtc,
            isLiveFix: true,
          )
        : await resolveBestAvailableFix();

    final body = buildOfflineSmsBody(fix: fix, nowUtc: nowUtc);

    if (!dryRun) {
      final uri = Uri(
        scheme: 'sms',
        path: recipient.phoneNumber,
        queryParameters: {'body': body},
      );
      try {
        await launchUrl(uri);
      } catch (e, st) {
        logger.recordError('CaregiverSosRepository.launchSms', e, st);
      }
    }

    return SosDispatchResult(
      recipient: recipient,
      messageBody: body,
      gpsFix: fix,
      wasDryRun: dryRun,
      dispatchedAt: nowUtc,
    );
  }
}
