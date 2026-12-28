import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathguard_ai/core/index.dart';
import 'package:pathguard_ai/features/sos/domain/caregiver_contact.dart';
import 'package:pathguard_ai/features/sos/providers/sos_providers.dart';
import 'package:pathguard_ai/services/audio/index.dart';

class SosCaregiverScreen extends ConsumerStatefulWidget {
  const SosCaregiverScreen({super.key, this.autoStartCountdown = false});

  final bool autoStartCountdown;

  @override
  ConsumerState<SosCaregiverScreen> createState() => _SosCaregiverScreenState();
}

class _SosCaregiverScreenState extends ConsumerState<SosCaregiverScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _relationController = TextEditingController();

  bool _isFormValid = false;
  Timer? _countdownTimer;
  int _secondsRemaining = 0;
  bool _pendingDryRun = false;

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_revalidate);
    _phoneController.addListener(_revalidate);
  }

  void _revalidate() {
    final valid = AppValidation.isValidCaregiverName(_nameController.text) &&
        AppValidation.isValidNigerianPhone(_phoneController.text);
    if (valid != _isFormValid) {
      setState(() => _isFormValid = valid);
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _nameController.dispose();
    _phoneController.dispose();
    _relationController.dispose();
    super.dispose();
  }

  void _startCancelableCountdown(
    CaregiverContact contact, {
    required bool dryRun,
  }) {
    _countdownTimer?.cancel();
    final lang = ref.read(appLanguageProvider);
    final pack = NigerianLanguagePacks.of(lang);

    setState(() {
      _secondsRemaining = 3;
      _pendingDryRun = dryRun;
    });

    ref.read(audioCueServiceProvider).playAlert(
          fallbackText: pack.sosCountdown,
          clipKey: 'sos_countdown',
          language: lang,
          urgency: CueUrgency.sos,
          interrupt: true,
        );

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() => _secondsRemaining = 0);
        _dispatchSos(contact, dryRun: _pendingDryRun);
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  void _cancelCountdown() {
    _countdownTimer?.cancel();
    final lang = ref.read(appLanguageProvider);
    final pack = NigerianLanguagePacks.of(lang);
    setState(() => _secondsRemaining = 0);
    ref.read(audioCueServiceProvider).playAlert(
          fallbackText: pack.sosCancelled,
          language: lang,
          urgency: CueUrgency.info,
          interrupt: true,
        );
  }

  Future<void> _saveCaregiver() async {
    final logger = ref.read(appErrorLoggerProvider);
    final lang = ref.read(appLanguageProvider);
    try {
      await ref.read(caregiverContactsProvider.notifier).addContact(
            name: _nameController.text,
            phoneNumber: _phoneController.text,
            relationship: _relationController.text,
          );
      _nameController.clear();
      _phoneController.clear();
      _relationController.clear();
      if (!mounted) return;
      logger.showUserFeedback(
        context,
        message: 'Caregiver saved in encrypted vault.',
      );
      await ref.read(audioCueServiceProvider).playAlert(
            fallbackText: 'Trusted caregiver saved securely.',
            language: lang,
          );
    } catch (e, st) {
      logger.recordError('SosCaregiverScreen.saveCaregiver', e, st);
      if (!mounted) return;
      logger.showUserFeedback(
        context,
        message: e.toString().replaceFirst('FormatException: ', ''),
        isError: true,
      );
    }
  }

  Future<void> _dispatchSos(
    CaregiverContact contact, {
    required bool dryRun,
  }) async {
    final logger = ref.read(appErrorLoggerProvider);
    final lang = ref.read(appLanguageProvider);
    final pack = NigerianLanguagePacks.of(lang);

    await ref.read(audioCueServiceProvider).playAlert(
          fallbackText: pack.sosSending,
          language: lang,
          urgency: CueUrgency.sos,
          interrupt: true,
        );

    try {
      final result = await ref
          .read(caregiverSosRepositoryProvider)
          .triggerOfflineSos(recipient: contact, dryRun: dryRun);
      ref.read(lastSosDispatchProvider.notifier).record(result);
      if (!mounted) return;
      logger.showUserFeedback(
        context,
        message: dryRun
            ? 'Dry-Run SOS payload generated (no SMS charge).'
            : 'Offline SOS SMS opened for ${contact.name}.',
      );
    } catch (e, st) {
      logger.recordError('SosCaregiverScreen.dispatchSos', e, st);
      if (!mounted) return;
      logger.showUserFeedback(
        context,
        message: 'Could not open SMS app. Check cellular SIM.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final contactsAsync = ref.watch(caregiverContactsProvider);
    final lastSos = ref.watch(lastSosDispatchProvider);
    final semantics = context.semanticColors;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Caregiver SOS (Offline SMS)')),
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  contactsAsync.when(
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(AppSpacing.lg),
                        child: BouncingDotsLoader(
                          label: 'Loading encrypted caregivers',
                        ),
                      ),
                    ),
                    error: (err, _) => Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Text(
                          'Could not read encrypted caregiver store.',
                          style: textTheme.bodyLarge
                              ?.copyWith(color: semantics.critical),
                        ),
                      ),
                    ),
                    data: (contacts) {
                      final primary = contacts.isNotEmpty ? contacts.first : null;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AccessibleActionButton(
                            label: primary == null
                                ? 'Add Caregiver Below to Enable SOS'
                                : 'SEND OFFLINE SOS (3s CANCEL) — ${primary.name}',
                            semanticHint:
                                'Starts a 3-second cancelable countdown before opening offline GPS SMS',
                            icon: Icons.sos_rounded,
                            backgroundColor: semantics.critical,
                            foregroundColor: semantics.onCritical,
                            isEnabled: primary != null,
                            onPressed: primary == null
                                ? null
                                : () => _startCancelableCountdown(
                                      primary,
                                      dryRun: false,
                                    ),
                          ),
                          if (primary != null) ...[
                            const SizedBox(height: AppSpacing.sm),
                            AccessibleActionButton(
                              label: 'Judge Dry-Run SOS (3s Cancel, No Charge)',
                              semanticHint:
                                  'Tests 3-second cancelable SOS countdown and GPS payload without sending SMS',
                              icon: Icons.science_rounded,
                              backgroundColor: semantics.caution,
                              foregroundColor: semantics.onCaution,
                              onPressed: () => _startCancelableCountdown(
                                primary,
                                dryRun: true,
                              ),
                            ),
                          ],
                          if (lastSos != null) ...[
                            const SizedBox(height: AppSpacing.md),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                child: Semantics(
                                  liveRegion: true,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        lastSos.wasDryRun
                                            ? 'Last SOS Dry-Run Payload'
                                            : 'Last SOS Dispatched',
                                        style: textTheme.titleMedium,
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        lastSos.messageBody,
                                        style: textTheme.bodyMedium,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ).animate().fadeIn(duration: 200.ms),
                          ],
                          const SizedBox(height: AppSpacing.lg),
                          Semantics(
                            header: true,
                            child: Text(
                              'Encrypted Caregivers (${contacts.length})',
                              style: textTheme.titleLarge,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          if (contacts.isEmpty)
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                child: Text(
                                  'No caregivers saved yet. Contacts and cached indoor GPS coordinates stay encrypted on-device.',
                                  style: textTheme.bodyMedium,
                                ),
                              ),
                            )
                          else
                            ...contacts.map(
                              (c) => Padding(
                                padding:
                                    const EdgeInsets.only(bottom: AppSpacing.sm),
                                child: Card(
                                  child: ListTile(
                                    title: Text(
                                      '${c.name} (${c.relationship})',
                                      style: textTheme.titleMedium,
                                    ),
                                    subtitle: Text(
                                      c.phoneNumber,
                                      style: textTheme.bodyMedium,
                                    ),
                                    trailing: IconButton(
                                      tooltip: 'Remove ${c.name}',
                                      iconSize: 28,
                                      constraints: const BoxConstraints(
                                        minWidth: AppSpacing.minTouchTarget,
                                        minHeight: AppSpacing.minTouchTarget,
                                      ),
                                      onPressed: () => ref
                                          .read(caregiverContactsProvider.notifier)
                                          .removeContact(c.id),
                                      icon: Icon(
                                        Icons.delete_outline_rounded,
                                        color: semantics.critical,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Semantics(
                    header: true,
                    child: Text('Add Trusted Caregiver', style: textTheme.titleLarge),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _nameController,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Full Name (Required)',
                      hintText: 'e.g., Adeola Ojo',
                      errorText: _nameController.text.isNotEmpty &&
                              !AppValidation.isValidCaregiverName(
                                _nameController.text,
                              )
                          ? 'Use letters only (2–49 characters)'
                          : null,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Nigerian Phone Number (Required)',
                      hintText: '08031234567 or +2348031234567',
                      errorText: _phoneController.text.isNotEmpty &&
                              !AppValidation.isValidNigerianPhone(
                                _phoneController.text,
                              )
                          ? 'Enter a valid 11-digit or +234 Nigerian number'
                          : null,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: _relationController,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      labelText: 'Relationship (Optional)',
                      hintText: 'e.g., Sister, Guide, Parent',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AccessibleActionButton(
                    label: 'Save Caregiver Securely',
                    semanticHint:
                        'Validates and encrypts caregiver details on your device',
                    icon: Icons.verified_user_rounded,
                    backgroundColor: semantics.clear,
                    foregroundColor: semantics.onClear,
                    isEnabled: _isFormValid,
                    onPressed: _isFormValid ? _saveCaregiver : null,
                  ),
                ],
              ),
            ),

            // Full-screen 3-second cancelable SOS safety overlay
            if (_secondsRemaining > 0)
              Positioned.fill(
                child: Semantics(
                  liveRegion: true,
                  button: true,
                  label:
                      'Emergency SOS in $_secondsRemaining seconds. Tap anywhere to cancel.',
                  child: Material(
                    color: semantics.critical,
                    child: InkWell(
                      onTap: _cancelCountdown,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.cancel_rounded,
                              size: 84,
                              color: semantics.onCritical,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              'SOS IN $_secondsRemaining...',
                              style: textTheme.headlineMedium?.copyWith(
                                color: semantics.onCritical,
                                fontSize: 40,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              'TAP ANYWHERE TO CANCEL',
                              textAlign: TextAlign.center,
                              style: textTheme.titleLarge?.copyWith(
                                color: semantics.onCritical,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
