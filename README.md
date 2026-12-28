# PathGuard AI

**An offline-first assistive mobility companion for blind and low-vision Nigerians.**  
*Track 2: Independent Mobility & Navigation · Submission Deadline: January 15, 2027*

PathGuard AI runs completely offline on standard Android smartphones (₦0 extra hardware required) to help visually impaired users detect nearby Nigerian street hazards, verify old and redesigned Naira banknotes, receive instant voice guidance in familiar Nigerian accents, and trigger one-tap offline GPS SOS alerts via SMS.

> **Prototype Note:** Both the working Flutter Android prototype and the optional ESP32-S3 ultrasonic haptic wearable are **optional sprint deliverables** built on top of our core system architecture, data card, evaluation plan, and audio/UX specifications.

---

## Core Scope (v1)

| Module | What It Does | Status |
| :--- | :--- | :--- |
| **Street Hazard Detection** | On-device detection for 5 high-risk classes: `open_gutter`, `stairs_steps`, `vehicle` (cars, okada, keke), `head_level_obstacle`, `person` | `In Progress` |
| **Old & New Naira ID** | Offline denomination & series classification for old and redesigned **₦200, ₦500, ₦1,000** notes + an explicit `unclear_background` reject class | `In Progress` |
| **Offline Voice Alerts** | Bundled short audio clips (MP3/OGG) in **Nigerian English** & **Pidgin** (+ local language stretch goal) with priority cooldowns to prevent alert fatigue | `In Progress` |
| **Offline Caregiver SOS** | One-tap (with cancel buffer) Android GNSS coordinates sent via standard **SMS** — works with zero mobile data | `In Progress` |
| **Wearable Add-on *(Optional)*** | Clip-on **ESP32-S3 + ultrasonic sensor** sending BLE alerts for phone-in-pocket haptics (included only if hardware is available) | `Optional` |

---

## Important Safety & Honest-Use Disclaimers

* **Assistive Companion, Not a Replacement:** PathGuard AI supplements—and **does not replace**—a white cane, guide, or human judgment in live traffic. Always test outdoor hazard modes alongside a **sighted spotter**.
* **Denomination/Series Identification, Not Lab Counterfeit Detection:** The Naira classifier identifies visible denomination and old/new series patterns (both remain legal tender in Nigeria). It does **not** guarantee detection of sophisticated counterfeit banknotes.
* **Privacy by Design:** All camera processing runs locally on-device with no cloud uploads or account sign-in required. Field data collected for training avoids identifiable faces and license plates.

---

## Repository Structure

```text
pathguard-ai/
├── app/          # Flutter Android app (UI, TalkBack, camera, LiteRT, SMS SOS)
├── ml/           # ML/CV configs, notebooks, annotation rubric, eval CSVs & export scripts
├── audio/        # Voice scripts (EN/Pidgin/local), asset specs & lightweight final clips
├── firmware/     # Optional ESP32-S3 + ultrasonic BLE wearable code
├── docs/         # Team & role roadmaps, Model Cards, Data Card, pitch deck assets
├── .gitignore    # Blocks raw datasets, heavy model weights, secrets & build artifacts
└── README.md     # Project overview & contributor guide
```

---

## External Assets (Not Committed to Git)

To keep the repository fast and within GitHub file limits, heavy files live outside Git:

* **Raw Street & Naira Datasets:** `<paste-google-drive-or-kaggle-dataset-link>`
* **Raw Audio Recordings (WAV):** `<paste-drive-audio-folder-link>`
* **Trained Checkpoints & Frozen `.tflite` Models:** See **GitHub Releases** `<paste-releases-link>` or `<paste-drive-models-link>`
* **Demo Video & Pitch Deck *(due Jan 15)*:** `<paste-link-when-ready>`

---

## Sprint Timeline (Dec 27, 2026 – Jan 15, 2027)

* **Dec 27–29:** Alignment, scope freeze, repo scaffold, class taxonomy & UX specs
* **Dec 30–Jan 2:** Data/audio specs, optional field capture & app skeleton *(Jan 1 light buffer)*
* **Jan 3–7:** Baseline model specs/training (Colab/Kaggle), LiteRT export & core offline modules
* **Jan 8–11:** Alert cooldown calibration, quantization audit, parity checks & wearable Go/No-Go (**Jan 10**)
* **Jan 12–14:** **Feature & Model Freeze (Jan 12)**, Model/Data Cards, QA & submission assets
* **Jan 15:** Final link check & submission (target 3–4 hrs before cutoff)

---

## Architecture Notes for Contributors

* **Two Decoupled Models:** Hazard detection (`YOLO26n` / `YOLO11n`, `416×416` or `320×320`) and Naira classification (`YOLO26n-cls` / `MobileNetV3-Small`, `224×224`) run separately so each uses optimal resolution and confidence thresholds.
* **LiteRT Contract (`flutter_litert`):**
  * Input tensor is **`NCHW` `(1, 3, H, W)`** RGB `float32` normalized to `[0.0, 1.0]` — **not** legacy `NHWC`.
  * Read output shape carefully by quantization flag (`w8a32` with `nms=False` vs. static `quantize=8` requiring on-device NMS).
  * Always run inference inside a background isolate (`IsolateInterpreter`) and verify Python ↔ Dart parity on 5 fixed images.

---

## How to Contribute (One-Repo Workflow)

1. **Never push directly to `main`.** Create a branch prefixed by your role (`app/`, `ml/`, `audio/`, `firmware/`, or `docs/`).
2. Work inside **your role's folder** whenever possible to avoid merge conflicts.
3. Never commit raw image datasets, `.pt` checkpoints, `.wav` masters, `.apk` builds, or API/signing keys.

```bash
git clone [https://github.com/](https://github.com/)<owner>/pathguard-ai.git
cd pathguard-ai

# Start each new task from the latest main
git checkout main
git pull origin main
git checkout -b ml/annotation-rubric

# Stage only your folder, commit, and push
git add ml/
git commit -m "Add v1 hazard and Naira annotation rubric"
git push -u origin ml/annotation-rubric
```

Open a **Pull Request** on GitHub, leave a 1–2 line summary, and have one teammate review before merging. *(Non-Git contributors can upload directly via **Add file → Upload files** on GitHub and choose **"Create a new branch for this commit and start a pull request"**.)*

---

## Team & Roles

| Role | Owner | Focus Folder |
| :--- | :--- | :--- |
| **ML & Computer Vision Lead** | `Obasi-Uzoma Blessing and ` | `ml/` |
| **Flutter & Mobile Lead** | `<name>` | `app/` |
| **Audio, Voice Assets & Data Lead** | `<name>` | `audio/` |
| **Hardware / IoT Lead *(Optional)*** | `<name>` | `firmware/` |
| **Product, Accessibility & Pitch Lead** | `<name>` | `docs/` |

---

## Licensing Notice

* **Repository License:** `<MIT / Apache-2.0 — confirm as a team>`
* **Model Dependency Note:** Ultralytics YOLO checkpoints and training code are licensed under **AGPL-3.0** (compatible with open-source submissions). For future closed-source commercial deployment, document or swap to permissive **Apache-2.0** alternatives (e.g., YOLOX, RF-DETR, or MobileNet-family classifiers).

---

*Built with care for accessibility and real-world Nigerian conditions.*
