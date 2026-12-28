import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathguard_ai/core/index.dart';
import 'package:pathguard_ai/features/sos/data/caregiver_sos_repository.dart';
import 'package:pathguard_ai/features/sos/domain/caregiver_contact.dart';

final caregiverSosRepositoryProvider = Provider<CaregiverSosRepository>((ref) {
  return CaregiverSosRepository(
    vault: ref.watch(secureVaultProvider),
    logger: ref.watch(appErrorLoggerProvider),
  );
});

class CaregiverContactsNotifier extends AsyncNotifier<List<CaregiverContact>> {
  @override
  Future<List<CaregiverContact>> build() async {
    return ref.watch(caregiverSosRepositoryProvider).loadContacts();
  }

  Future<void> addContact({
    required String name,
    required String phoneNumber,
    required String relationship,
  }) async {
    final cleanedName = name.trim();
    final cleanedPhone = phoneNumber.trim().replaceAll(' ', '');
    if (!AppValidation.isValidCaregiverName(cleanedName)) {
      throw const FormatException('Please enter a valid caregiver name.');
    }
    if (!AppValidation.isValidNigerianPhone(cleanedPhone)) {
      throw const FormatException(
        'Enter a valid Nigerian phone number (e.g., 08031234567 or +2348031234567).',
      );
    }
    final repo = ref.read(caregiverSosRepositoryProvider);
    final current = state.value ?? await repo.loadContacts();
    final updated = [
      ...current,
      CaregiverContact(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: cleanedName,
        phoneNumber: cleanedPhone,
        relationship:
            relationship.trim().isEmpty ? 'Caregiver' : relationship.trim(),
      ),
    ];
    await repo.saveContacts(updated);
    ref.invalidateSelf();
  }

  Future<void> removeContact(String id) async {
    final repo = ref.read(caregiverSosRepositoryProvider);
    final current = state.value ?? await repo.loadContacts();
    await repo.saveContacts(
      current.where((c) => c.id != id).toList(growable: false),
    );
    ref.invalidateSelf();
  }
}

final caregiverContactsProvider =
    AsyncNotifierProvider<CaregiverContactsNotifier, List<CaregiverContact>>(
  CaregiverContactsNotifier.new,
);

class LastSosDispatchNotifier extends Notifier<SosDispatchResult?> {
  @override
  SosDispatchResult? build() => null;

  void record(SosDispatchResult result) => state = result;
}

final lastSosDispatchProvider =
    NotifierProvider<LastSosDispatchNotifier, SosDispatchResult?>(
  LastSosDispatchNotifier.new,
);
