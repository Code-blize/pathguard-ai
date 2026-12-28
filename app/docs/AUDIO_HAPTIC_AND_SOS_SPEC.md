# PathGuard AI — Audio/Haptic Matrix, Anti-Spam Engine & Offline SOS Spec (Phase 1 Deliverable)

> **Owner:** Flutter & Mobile Lead (`app/`) ↔ Audio, Voice Assets & Data Lead (`audio/`)

---

## 1. Bundled Offline Audio & Haptic Matrix

Voice alerts prioritize **bundled 1–2 second MP3/OGG clips** (zero internet, natural Nigerian accents) played via `just_audio`, capped to **one active voice prompt at a time** (with automatic fallback to offline `flutter_tts` while clips are being finalized).

| Alert Key | Priority | Asset Filename (`audio/<lang>/<key>.mp3`) | EN-NG Script | Pidgin Script | Haptic Pattern | Cooldown |
| :--- | :-: | :--- | :--- | :--- | :--- | :-: |
| `open_gutter` | **P0** | `open_gutter.mp3` | `"Stop! Open gutter ahead."` | `"Wait! Open gutter dey front."` | Rapid triple heavy pulse | **2.0 s** |
| `head_level_obstacle` | **P0** | `head_level_obstacle.mp3` | `"Stop! Low obstacle at head height."` | `"Wait! Something hang low for head."` | Rapid triple heavy pulse | **2.0 s** |
| `stairs_steps` | **P1** | `stairs_steps.mp3` | `"Caution: steps ahead."` | `"Watch out: steps dey front."` | Double medium pulse | **3.0 s** |
| `vehicle` | **P1** | `vehicle.mp3` | `"Caution: vehicle nearby."` | `"Watch out: motor dey come."` | Double medium pulse | **3.0 s** |
| `person` | **P2** | `person.mp3` | `"Person ahead."` | `"Person dey front."` | Single soft pulse | **4.0 s** |
| `naira_200_old` / `new` | **P3** | `naira_200_old.mp3`, `naira_200_new.mp3` | `"Two hundred Naira, old/new."` | `"Two hundred Naira."` | Soft chime / selection click | None |
| `naira_500_old` / `new` | **P3** | `naira_500_old.mp3`, `naira_500_new.mp3` | `"Five hundred Naira, old/new."` | `"Five hundred Naira."` | Soft chime / selection click | None |
| `naira_1000_old` / `new` | **P3** | `naira_1000_old.mp3`, `naira_1000_new.mp3` | `"One thousand Naira, old/new."` | `"One thousand Naira."` | Soft chime / selection click | None |
| `naira_unclear` | **P3** | `naira_unclear.mp3` | `"Note unclear. Hold steadier."` | `"I no see am well. Hold am steady."` | Single medium pulse | None |
| `naira_dim_light` | **P3** | `naira_dim_light.mp3` | `"Lighting is dim. Turn on flashlight."` | `"Place dark. On your torchlight."` | Single soft pulse | **5.0 s** |
| `sos_countdown` | **SOS** | `sos_countdown.mp3` | `"SOS in 3 seconds. Tap to cancel."` | `"SOS in 3 seconds. Tap to stop am."` | Sustained heavy vibration | None |

---

## 2. Anti-Spam Alert Engine Rules (Phase 3 Spec)

1. **Consecutive-Frame Persistence:** A hazard class MUST be detected across **2 consecutive frames** (`open_gutter`, `head_level_obstacle`) or **3 consecutive frames** (`stairs_steps`, `vehicle`, `person`) before triggering an audio alert — eliminates single-frame flicker spam.
2. **Per-Class Cooldown:** `2.0 s` for P0 (`open_gutter`, `head_level_obstacle`), `3.0 s` for P1 (`stairs_steps`, `vehicle`), `4.0 s` for P2 (`person`).
3. **Strict Priority Preemption:** `open_gutter` and `head_level_obstacle` immediately interrupt any playing `vehicle` or `person` audio prompt.
4. **One Active Prompt Cap:** Never overlap two clips or queue stale alerts.

---

## 3. Offline SMS SOS Payload & Indoor GPS Fallback Spec

- **Encrypted Local Storage:** Caregiver names, Nigerian phone numbers (validated via `^(\+234|0)[789][01]\d{8}$`), and cached last-known GPS coordinates (`lat`, `lng`, `capturedAtIso`) are stored encrypted via `flutter_secure_storage`.
- **Accidental-Trigger Protection:** SOS requires a **long-press** or triggers a **3-second cancelable countdown** with full-screen cancel target before launching the SMS intent.
- **Indoor GPS Timeout Strategy:**
  1. Attempt live GNSS fix (`LocationAccuracy.high`, `6 s` timeout).
  2. If live fix times out indoors or in Airplane Mode cold-start, automatically fall back to `Geolocator.getLastKnownPosition()` and then to the app's **encrypted cached last-known coordinate** (clearly marked `[Last Known Fix @ <timestamp>]`).
  3. SMS Payload Format (zero mobile data required):
     ```text
     PATHGUARD AI SOS [2026-12-28T14:05:00Z]: I need help right now.
     GPS (Live): 6.524379, 3.379206
     Map: https://maps.google.com/?q=6.524379,3.379206
     ```
