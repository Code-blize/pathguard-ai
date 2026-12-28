# PathGuard AI — Mobile & Accessibility UX Specification (Phase 0 Deliverable)

> **Owner:** Flutter & Mobile Lead (`app/`)  
> **Platform:** Flutter Android (`minSdk 24+`) · **Orientation:** Locked Portrait (`DeviceOrientation.portraitUp`)  
> **Accessibility Target:** Full Android **TalkBack** eyes-free operation + WCAG AAA high-contrast visuals (zero glassmorphism)

---

## 1. Core Screen Architecture & Flow

```mermaid
flowchart TD
    BOOT["App Launch (Portrait Locked)"] --> GUARD{"Informed Consent Accepted?"}
    GUARD -- "No" --> ONB["/onboarding (Spoken Safety & Privacy Notice)"]
    ONB -- "Accept" --> HUB["/home — Two-Mode Giant Touch Hub"]
    GUARD -- "Yes" --> HUB

    HUB -- "Top Half-Screen Button" --> HAZ["/hazards — Live Hazard Navigation (Camera + LiteRT / BLE)"]
    HUB -- "Bottom Half-Screen Button" --> NAIRA["/naira — Offline Old & New Naira Check + Flashlight Prompt"]
    HUB -- "Dedicated Bottom Bar (Long-Press / 3s Cancel)" --> SOS["/sos — Offline GPS SMS Caregiver SOS"]
    HUB -- "Top-Right Action" --> SET["/settings — Language, Contrast & Wearable Mode"]
```

---

## 2. Ergonomic & Visual Design Rules

1. **Two Giant Half-Screen Mode Buttons (`/home`):**
   - **Mode 1 — Hazard Navigation (Upper Half):** High-contrast Blue/Dark surface, minimum half-viewport height (`>= 180 dp`), unmistakable icon + 24 sp bold label.
   - **Mode 2 — Naira Check (Lower Half):** High-contrast Green/Dark surface, minimum half-viewport height (`>= 180 dp`), launches offline camera verifier immediately.
2. **Dedicated Accidental-Proof SOS Trigger:**
   - Anchored at the bottom of `/home` (and accessible via `/sos`).
   - Requires **long-press** OR starts a **spoken 3-second cancelable countdown** (`"SOS in 3... 2... 1... Tap anywhere to cancel"`) before opening the offline SMS composer so pocket taps never trigger false emergencies.
3. **Portrait Orientation Lock:**
   - Locked to `DeviceOrientation.portraitUp` at startup so camera tensor axes (`NCHW`) and blind users' muscle memory never rotate unpredictably.
4. **Zero Glassmorphism & Strict Semantic Colors:**
   - Solid WCAG AAA surfaces (High-Contrast Dark default + High-Contrast Light toggle synced instantly via Riverpod).
   - **Green** = Path Clear / Verified | **Blue** = Active Scanning | **Amber** = Caution / Dim Light / Uncertain | **Red** = Critical Hazard (`open_gutter`, `head_level_obstacle`) / SOS.
5. **Prevent False-Sense-of-Safety Messaging:**
   - First-run spoken & screen-reader onboarding explicitly states: *"PathGuard AI is an assistive companion—never a replacement for a white cane or sighted guide. Never test solo on active roads."*

---

## 3. Android TalkBack `Semantics` Label Table (Signed-Off Contract)

| Screen | Control / Region | `Semantics` Role | Exact Spoken Label | Spoken Hint / Live Behavior |
| :--- | :--- | :--- | :--- | :--- |
| `/onboarding` | Safety & Consent CTA | `button` | `"I Understand and Agree — Start PathGuard"` | `"Accepts safety and privacy notice and opens PathGuard"` |
| `/onboarding` | Read Aloud Button | `button` | `"Read Safety and Privacy Aloud"` | `"Speaks the offline privacy and safety notice"` |
| `/home` | Upper Mode Half-Screen | `button` | `"Hazard Navigation Mode"` | `"Opens offline street hazard camera and audio alerts"` |
| `/home` | Lower Mode Half-Screen | `button` | `"Naira Note Check Mode"` | `"Opens offline old and redesigned Naira verifier"` |
| `/home` | SOS Trigger Bar | `button` | `"Emergency Caregiver SOS"` | `"Hold or tap to start a 3-second cancelable offline GPS SMS countdown"` |
| `/home` | SOS Countdown Overlay | `liveRegion: true` | `"Emergency SOS in 3 seconds. Tap anywhere to cancel."` | Interrupts lower TTS; big full-screen cancel target |
| `/hazards` | Live Hazard Banner | `liveRegion: true` | `"[Severity]. [Spoken alert]."` | Auto-announces P0/P1 hazard transitions |
| `/hazards` | Repeat Last Alert | `button` | `"Repeat Last Spoken Alert"` | `"Repeats the most recent hazard alert aloud"` |
| `/naira` | Full-Screen Scan Target | `button` | `"Scan Naira Note Offline"` | `"Checks lighting and identifies 200, 500, or 1000 Naira note"` |
| `/naira` | Dim-Light Prompt | `liveRegion: true` | `"Lighting is dim. Tap to turn on flashlight."` | Shown when frame average luma `< 55 / 255` |
| `/sos` | Caregiver Form Save | `button` | `"Save Caregiver Securely"` | Disabled until regex-validated Nigerian phone & name |
| `/settings` | Language Selector | `button` | `"Voice Language: [Name]"` | Switches bundled clips & TTS between EN-NG / Pidgin / Yoruba |

---

## 4. Permission Degradation & Testing Rules

- **Camera / Bluetooth / Location Denied:** Never crash. Render `PermissionLockedCard` with spoken explanation, one-tap Android App Settings link, and Judge Simulator / Manual fallback.
- **Sighted Spotter Mandate:** All outdoor street, open-gutter, and market testing MUST be conducted with a sighted partner walking beside the tester.
