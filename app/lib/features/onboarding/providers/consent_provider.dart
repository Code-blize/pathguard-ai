import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathguard_ai/core/index.dart';

const String _consentKey = 'pathguard_informed_consent_v1';

class ConsentNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final vault = ref.watch(secureVaultProvider);
    final logger = ref.watch(appErrorLoggerProvider);
    try {
      return (await vault.read(_consentKey)) == 'accepted';
    } catch (e, st) {
      logger.recordError('ConsentNotifier.build', e, st);
      return false;
    }
  }

  Future<void> acceptConsent() async {
    final vault = ref.read(secureVaultProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await vault.write(_consentKey, 'accepted');
      return true;
    });
  }

  Future<void> revokeConsent() async {
    final vault = ref.read(secureVaultProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await vault.delete(_consentKey);
      return false;
    });
  }
}

final consentProvider = AsyncNotifierProvider<ConsentNotifier, bool>(
  ConsentNotifier.new,
);
