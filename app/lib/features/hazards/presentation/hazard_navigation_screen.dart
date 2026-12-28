import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pathguard_ai/core/index.dart';
import 'package:pathguard_ai/features/hazards/providers/hazard_navigation_controller.dart';
import 'package:pathguard_ai/services/audio/index.dart';
import 'package:pathguard_ai/services/litert/index.dart';
import 'package:pathguard_ai/services/wearable/index.dart';
import 'package:permission_handler/permission_handler.dart';

class HazardNavigationScreen extends ConsumerStatefulWidget {
  const HazardNavigationScreen({super.key});

  @override
  ConsumerState<HazardNavigationScreen> createState() =>
      _HazardNavigationScreenState();
}

class _HazardNavigationScreenState
    extends ConsumerState<HazardNavigationScreen> {
  CameraController? _cameraController;
  bool _cameraInitializing = false;
  bool _cameraDenied = false;

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _startCameraPreview() async {
    final logger = ref.read(appErrorLoggerProvider);
    setState(() {
      _cameraInitializing = true;
      _cameraDenied = false;
    });

    try {
      final status = await Permission.camera.request();
      if (!status.isGranted) {
        if (!mounted) return;
        setState(() {
          _cameraInitializing = false;
          _cameraDenied = true;
        });
        return;
      }

      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (!mounted) return;
        setState(() => _cameraInitializing = false);
        logger.showUserFeedback(
          context,
          message: 'No rear camera detected on this device.',
          isError: true,
        );
        return;
      }

      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        back,
        ResolutionPreset.low,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _cameraController = controller;
        _cameraInitializing = false;
      });
    } catch (e, st) {
      logger.recordError('HazardNavigationScreen.startCamera', e, st);
      if (!mounted) return;
      setState(() => _cameraInitializing = false);
      logger.showUserFeedback(
        context,
        message: 'Camera unavailable. Simulator & BLE mode remain active.',
        isError: true,
      );
    }
  }

  Future<void> _stopCameraPreview() async {
    final ctrl = _cameraController;
    setState(() => _cameraController = null);
    await ctrl?.dispose();
  }

  void _simulateTwoFrameDetection({
    required int classIndex,
    required String label,
    required HazardZone zone,
  }) {
    final controller = ref.read(hazardNavigationControllerProvider.notifier);
    final det = DetectedHazard(
      classIndex: classIndex,
      label: label,
      confidence: 0.91,
      x1: 120,
      y1: 200,
      x2: 290,
      y2: 390,
      zone: zone,
    );
    // Feed 3 frames so both P0 (2 frames) and P1/P2 (3 frames) trigger anti-spam gate.
    controller.processLiteRtFrame([det]);
    controller.processLiteRtFrame([det]);
    controller.processLiteRtFrame([det]);
  }

  @override
  Widget build(BuildContext context) {
    final alertState = ref.watch(hazardNavigationControllerProvider);
    final connAsync = ref.watch(wearableConnectionProvider);
    final lang = ref.watch(appLanguageProvider);
    final semantics = context.semanticColors;
    final textTheme = Theme.of(context).textTheme;

    final (bg, fg, badge) = alertState.isClear
        ? (semantics.clear, semantics.onClear, 'PATH CLEAR')
        : switch (alertState.priority) {
            AlertPriority.p0Critical => (
                semantics.critical,
                semantics.onCritical,
                'CRITICAL HAZARD (P0)',
              ),
            AlertPriority.p1High => (
                semantics.caution,
                semantics.onCaution,
                'HIGH HAZARD (P1)',
              ),
            AlertPriority.p2Medium => (
                semantics.active,
                semantics.onActive,
                'CAUTION (P2)',
              ),
          };

    return Scaffold(
      appBar: AppBar(title: const Text('Hazard Navigation')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                liveRegion: true,
                label: '$badge. ${alertState.headline}. ${alertState.detail}',
                child: Container(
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
                      Text(badge,
                          style: textTheme.labelLarge?.copyWith(color: fg)),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        alertState.headline,
                        style: textTheme.headlineMedium?.copyWith(color: fg),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        alertState.detail,
                        style: textTheme.bodyMedium?.copyWith(color: fg),
                      ),
                    ],
                  ),
                ),
              ).animate().fadeIn(duration: 200.ms),
              const SizedBox(height: AppSpacing.md),

              if (_cameraDenied) ...[
                PermissionLockedCard(
                  title: 'Camera Permission Needed',
                  explanation:
                      'PathGuard AI uses your rear camera offline in temporary memory to spot open gutters and head-height obstacles.',
                  primaryActionLabel: 'Open Android App Settings',
                  onPrimaryAction: openAppSettings,
                  fallbackActionLabel: 'Continue With Test Simulator',
                  onFallbackAction: () => setState(() => _cameraDenied = false),
                ),
                const SizedBox(height: AppSpacing.md),
              ] else if (_cameraInitializing) ...[
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.lg),
                    child: Center(
                      child: BouncingDotsLoader(label: 'Starting offline camera'),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ] else if (_cameraController != null &&
                  _cameraController!.value.isInitialized) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppSpacing.borderRadius),
                  child: AspectRatio(
                    aspectRatio: 3 / 4,
                    child: CameraPreview(_cameraController!),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                AccessibleActionButton(
                  label: 'Stop Camera Preview',
                  semanticHint: 'Turns off live camera preview to save battery',
                  icon: Icons.videocam_off_rounded,
                  backgroundColor: semantics.caution,
                  foregroundColor: semantics.onCaution,
                  onPressed: _stopCameraPreview,
                ),
                const SizedBox(height: AppSpacing.md),
              ] else ...[
                AccessibleActionButton(
                  label: 'Start Live Offline Camera Preview',
                  semanticHint:
                      'Starts rear camera in low-power YUV420 mode for hazard detection',
                  icon: Icons.videocam_rounded,
                  backgroundColor: semantics.active,
                  foregroundColor: semantics.onActive,
                  onPressed: _startCameraPreview,
                ),
                const SizedBox(height: AppSpacing.md),
              ],

              AccessibleActionButton(
                label: 'Repeat Last Spoken Alert',
                semanticHint: 'Repeats the most recent hazard alert aloud',
                icon: Icons.replay_rounded,
                backgroundColor: semantics.clear,
                foregroundColor: semantics.onClear,
                onPressed: () => ref
                    .read(hazardNavigationControllerProvider.notifier)
                    .repeatLast(),
              ),
              const SizedBox(height: AppSpacing.md),

              // Wearable Status Card
              connAsync.when(
                loading: () => const Center(
                  child: BouncingDotsLoader(label: 'Checking wearable service'),
                ),
                error: (err, _) => Text(
                  'Wearable service unavailable; standalone mode active.',
                  style: textTheme.bodyMedium,
                ),
                data: (conn) => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Text(
                      '${conn.message} • Voice: ${lang.displayName}',
                      style: textTheme.bodyMedium,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              Semantics(
                header: true,
                child: Text(
                  'Anti-Spam & 5-Class Hazard Test Harness',
                  style: textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AccessibleActionButton(
                label: 'Test P0: open_gutter (Preempts Vehicle)',
                semanticHint: 'Simulates a persistent open gutter detection',
                icon: Icons.warning_amber_rounded,
                backgroundColor: semantics.critical,
                foregroundColor: semantics.onCritical,
                onPressed: () => _simulateTwoFrameDetection(
                  classIndex: 0,
                  label: 'open_gutter',
                  zone: HazardZone.center,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AccessibleActionButton(
                label: 'Test P0: head_level_obstacle',
                semanticHint: 'Simulates a low overhead obstacle detection',
                icon: Icons.height_rounded,
                backgroundColor: semantics.critical,
                foregroundColor: semantics.onCritical,
                onPressed: () => _simulateTwoFrameDetection(
                  classIndex: 1,
                  label: 'head_level_obstacle',
                  zone: HazardZone.center,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AccessibleActionButton(
                label: 'Test P1: vehicle (Left)',
                semanticHint: 'Simulates an approaching vehicle on the left',
                icon: Icons.directions_car_rounded,
                backgroundColor: semantics.caution,
                foregroundColor: semantics.onCaution,
                onPressed: () => _simulateTwoFrameDetection(
                  classIndex: 3,
                  label: 'vehicle',
                  zone: HazardZone.left,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AccessibleActionButton(
                label: 'Reset Banner to Path Clear',
                semanticHint: 'Clears current hazard banner and cooldown state',
                icon: Icons.check_circle_outline_rounded,
                backgroundColor: semantics.clear,
                foregroundColor: semantics.onClear,
                onPressed: () => ref
                    .read(hazardNavigationControllerProvider.notifier)
                    .resetClear(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
