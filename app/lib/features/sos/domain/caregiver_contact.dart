import 'package:flutter/foundation.dart';

@immutable
class CaregiverContact {
  const CaregiverContact({
    required this.id,
    required this.name,
    required this.phoneNumber,
    required this.relationship,
  });

  final String id;
  final String name;
  final String phoneNumber;
  final String relationship;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phoneNumber': phoneNumber,
        'relationship': relationship,
      };

  factory CaregiverContact.fromJson(Map<String, dynamic> json) {
    return CaregiverContact(
      id: json['id'] as String,
      name: json['name'] as String,
      phoneNumber: json['phoneNumber'] as String,
      relationship: json['relationship'] as String? ?? 'Caregiver',
    );
  }
}

@immutable
class CachedGpsFix {
  const CachedGpsFix({
    required this.latitude,
    required this.longitude,
    required this.capturedAt,
    required this.isLiveFix,
  });

  final double latitude;
  final double longitude;
  final DateTime capturedAt;
  final bool isLiveFix;

  Map<String, dynamic> toJson() => {
        'latitude': latitude,
        'longitude': longitude,
        'capturedAt': capturedAt.toUtc().toIso8601String(),
      };

  factory CachedGpsFix.fromJson(Map<String, dynamic> json) {
    return CachedGpsFix(
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      capturedAt: DateTime.parse(json['capturedAt'] as String).toUtc(),
      isLiveFix: false,
    );
  }
}

@immutable
class SosDispatchResult {
  const SosDispatchResult({
    required this.recipient,
    required this.messageBody,
    required this.gpsFix,
    required this.wasDryRun,
    required this.dispatchedAt,
  });

  final CaregiverContact recipient;
  final String messageBody;
  final CachedGpsFix? gpsFix;
  final bool wasDryRun;
  final DateTime dispatchedAt;
}
