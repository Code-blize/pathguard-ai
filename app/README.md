# PathGuard AI — Mobile App (`app/`)

Offline-first Flutter Android app (`minSdk 24+`, portrait locked) for blind and low-vision Nigerians.

## Role Specs (Phase 0 & Phase 1 Deliverables)

- [Mobile & Accessibility UX Spec + TalkBack Table](docs/MOBILE_ACCESSIBILITY_SPEC.md)
- [Model-to-App LiteRT Contract (`NCHW`, `w8a32` & INT8 NMS)](docs/MODEL_TO_APP_CONTRACT.md)
- [Audio/Haptic Matrix, Anti-Spam Engine & Offline SOS Spec](docs/AUDIO_HAPTIC_AND_SOS_SPEC.md)
- [Testing One — Flutter App Demo Video](docs/demos/testing_one_flutter_app.mp4)

## Quick Start

```bash
cd app
flutter pub get
flutter analyze
flutter test
flutter run
```

## Architecture

- `lib/core/` — WCAG AAA High-Contrast themes, GoRouter Informed Consent guard, encrypted vault, Bouncing Dots loader, accessible widgets
- `lib/services/litert/` — `NCHW (1, 3, H, W)` RGB `float32 [0.0, 1.0]` preprocessor, dim-light luma checker, dual `w8a32` + static INT8 NMS decoder, `AntiSpamAlertEngine`
- `lib/services/audio/` — Single-prompt `just_audio` offline clip player + `flutter_tts` fallback + urgency haptics (EN-NG, Pidgin, Yoruba)
- `lib/services/wearable/` — Decoupled `WearableService` (Standalone Android default + optional ESP32-S3 BLE)
- `lib/features/` — `onboarding/`, `hazards/` (Two-Mode Giant Hub + live camera), `naira/` (7-class old/new Naira + dim-light flashlight prompt), `sos/` (3s cancel countdown + cached indoor GPS + offline SMS), `settings/`
