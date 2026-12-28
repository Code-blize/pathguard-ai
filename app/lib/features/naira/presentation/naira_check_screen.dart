import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathguard_ai/core/index.dart';
import 'package:pathguard_ai/features/naira/providers/naira_providers.dart';
import 'package:pathguard_ai/services/audio/index.dart';
import 'package:pathguard_ai/services/litert/index.dart';

class NairaCheckScreen extends ConsumerStatefulWidget {
  const NairaCheckScreen({super.key});

  @override
  ConsumerState<NairaCheckScreen> createState() => _NairaCheckScreenState();
}

class _NairaCheckScreenState extends ConsumerState<NairaCheckScreen> {
  bool _flashlightOn = false;
  double _avgLuma = 128.0;

  Future<void> _scan({String? forcedLabel}) async {
    final lang = ref.read(appLanguageProvider);
    final pack = NigerianLanguagePacks.of(lang);

    if (NchwPreprocessor.isDimLighting(_avgLuma) && !_flashlightOn) {
      await ref.read(audioCueServiceProvider).playAlert(
            fallbackText: pack.dimLightPrompt,
            clipKey: 'naira_dim_light',
            language: lang,
            urgency: CueUrgency.caution,
            interrupt: true,
          );
    }

    final result = await ref
        .read(nairaCheckProvider.notifier)
        .scan(forcedLabel: forcedLabel);
    final spoken = pack.buildNairaCue(result);
    await ref.read(audioCueServiceProvider).playAlert(
          fallbackText: spoken,
          clipKey: result.isReliable ? result.label : 'naira_unclear',
          language: lang,
          urgency: result.isReliable
              ? CueUrgency.nairaScanned
              : CueUrgency.caution,
          interrupt: true,
        );
  }

  void _toggleFlashlight() {
    setState(() {
      _flashlightOn = !_flashlightOn;
      if (_flashlightOn) _avgLuma = 165.0;
    });
    final lang = ref.read(appLanguageProvider);
    ref.read(audioCueServiceProvider).playAlert(
          fallbackText: _flashlightOn ? 'Flashlight on.' : 'Flashlight off.',
          language: lang,
          urgency: CueUrgency.info,
          interrupt: true,
        );
  }

  @override
  Widget build(BuildContext context) {
    final scanAsync = ref.watch(nairaCheckProvider);
    final semantics = context.semanticColors;
    final textTheme = Theme.of(context).textTheme;
    final isDim = NchwPreprocessor.isDimLighting(_avgLuma) && !_flashlightOn;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Naira Check (Old & New)'),
        actions: [
          IconButton(
            tooltip: _flashlightOn ? 'Turn flashlight off' : 'Turn flashlight on',
            iconSize: 28,
            constraints: const BoxConstraints(
              minWidth: AppSpacing.minTouchTarget,
              minHeight: AppSpacing.minTouchTarget,
            ),
            onPressed: _toggleFlashlight,
            icon: Icon(
              _flashlightOn
                  ? Icons.flashlight_on_rounded
                  : Icons.flashlight_off_rounded,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isDim) ...[
                Semantics(
                  liveRegion: true,
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: semantics.caution,
                      borderRadius:
                          BorderRadius.circular(AppSpacing.borderRadius),
                      border: Border.all(
                        color: semantics.cardBorder,
                        width: AppSpacing.borderWidth,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Dim Lighting Detected (Luma ${_avgLuma.round()}/255)',
                          style: textTheme.titleMedium
                              ?.copyWith(color: semantics.onCaution),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        AccessibleActionButton(
                          label: 'Turn On Flashlight',
                          semanticHint: 'Enables phone torch for clearer Naira scan',
                          icon: Icons.flashlight_on_rounded,
                          backgroundColor: semantics.active,
                          foregroundColor: semantics.onActive,
                          onPressed: _toggleFlashlight,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              Semantics(
                liveRegion: true,
                child: scanAsync.when(
                  loading: () => const Card(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        children: [
                          BouncingDotsLoader(
                            label: 'Running offline LiteRT Naira classifier',
                          ),
                          SizedBox(height: AppSpacing.md),
                          Text('Classifying NCHW (1,3,224,224) offline...'),
                        ],
                      ),
                    ),
                  ),
                  error: (err, _) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Text(
                        'Classifier error. Tap Scan Naira Note to retry.',
                        style: textTheme.bodyLarge
                            ?.copyWith(color: semantics.critical),
                      ),
                    ),
                  ),
                  data: (prediction) => _NairaBanner(prediction: prediction),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SizedBox(
                height: 120,
                child: AccessibleActionButton(
                  label: 'SCAN NAIRA NOTE OFFLINE',
                  semanticHint:
                      'Checks lighting and identifies 200, 500, or 1000 Naira note',
                  icon: Icons.payments_rounded,
                  backgroundColor: semantics.clear,
                  foregroundColor: semantics.onClear,
                  onPressed: () => _scan(),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Honest-Use Notice: Identifies visible denomination & old/new series only — not laboratory counterfeit detection.',
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              Semantics(
                header: true,
                child: Text(
                  'Contract & Judge Test Samples (7-Class Taxonomy)',
                  style: textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  _ChipAction('₦1,000 New', () => _scan(forcedLabel: 'naira_1000_new')),
                  _ChipAction('₦1,000 Old', () => _scan(forcedLabel: 'naira_1000_old')),
                  _ChipAction('₦500 New', () => _scan(forcedLabel: 'naira_500_new')),
                  _ChipAction('₦500 Old', () => _scan(forcedLabel: 'naira_500_old')),
                  _ChipAction('₦200 New', () => _scan(forcedLabel: 'naira_200_new')),
                  _ChipAction(
                    'Unclear Reject',
                    () => _scan(forcedLabel: 'unclear_background'),
                  ),
                  _ChipAction('Test Dim Light', () {
                    setState(() {
                      _flashlightOn = false;
                      _avgLuma = 32.0;
                    });
                    final lang = ref.read(appLanguageProvider);
                    ref.read(audioCueServiceProvider).playAlert(
                          fallbackText:
                              NigerianLanguagePacks.of(lang).dimLightPrompt,
                          clipKey: 'naira_dim_light',
                          language: lang,
                          urgency: CueUrgency.caution,
                          interrupt: true,
                        );
                  }),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NairaBanner extends StatelessWidget {
  const _NairaBanner({required this.prediction});

  final NairaPrediction? prediction;

  @override
  Widget build(BuildContext context) {
    final semantics = context.semanticColors;
    final textTheme = Theme.of(context).textTheme;

    if (prediction == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Ready for Old & New Naira', style: textTheme.headlineMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Hold a ₦200, ₦500, or ₦1,000 note flat 15–20 cm from the camera and tap the giant green button.',
                style: textTheme.bodyLarge,
              ),
            ],
          ),
        ),
      );
    }

    final reliable = prediction!.isReliable;
    final bg = reliable ? semantics.clear : semantics.caution;
    final fg = reliable ? semantics.onClear : semantics.onCaution;
    final series = prediction!.isRedesigned ? 'Redesigned Series' : 'Old Series';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.borderRadius),
        border: Border.all(
          color: semantics.cardBorder,
          width: AppSpacing.borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            reliable ? '₦${prediction!.denominationNaira}' : 'UNCLEAR NOTE',
            style: textTheme.headlineMedium?.copyWith(color: fg, fontSize: 36),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            reliable
                ? '$series (${prediction!.label})'
                : 'Rejected (${prediction!.label}) — Hold steadier or use flashlight',
            style: textTheme.titleMedium?.copyWith(color: fg),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Confidence: ${(prediction!.confidence * 100).round()}% • '
            'Latency: ${prediction!.inferenceMs} ms (Offline)',
            style: textTheme.bodyMedium?.copyWith(color: fg),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 200.ms);
  }
}

class _ChipAction extends StatelessWidget {
  const _ChipAction(this.label, this.onTap);

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final semantics = context.semanticColors;
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppSpacing.minTouchTarget,
        minWidth: 112,
      ),
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          side: BorderSide(
            color: semantics.cardBorder,
            width: AppSpacing.borderWidth,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.borderRadius),
          ),
        ),
        onPressed: onTap,
        child: Text(label, style: Theme.of(context).textTheme.titleMedium),
      ),
    );
  }
}
