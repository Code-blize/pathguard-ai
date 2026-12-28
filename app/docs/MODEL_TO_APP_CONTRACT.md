# PathGuard AI — Model-to-App LiteRT Integration Contract (Phase 0 Deliverable)

> **Authors:** Flutter & Mobile Lead (`app/`) ↔ ML & Computer Vision Lead (`Obasi-Uzoma Blessing`, `ml/`)  
> **Runtime:** `flutter_litert` + `IsolateInterpreter` (off the UI thread; Android `minSdk 24+`)  
> **Purpose:** Lock exact tensor layouts, label ordering, output decoding, and parity verification before model freezing so zero silent garbage outputs occur.

---

## 1. Decoupled Model Specifications

| Model | Asset Path (Uncommitted / Releases) | Input Tensor Shape | Input Layout & Type | Normalization | Frame Throttling |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Hazard Detector** (`YOLO26n` / `YOLO11n`) | `app/assets/models/hazards.tflite` | `(1, 3, 416, 416)` *(or `320×320`)* | **`NCHW`**, RGB, `float32` | `[0.0, 1.0]` (`pixel / 255.0`) | Drop incoming camera frames while isolate is busy |
| **Naira Classifier** (`YOLO26n-cls` / `MobileNetV3-Small`) | `app/assets/models/naira.tflite` | `(1, 3, 224, 224)` | **`NCHW`**, RGB, `float32` | `[0.0, 1.0]` (`pixel / 255.0`) | On-demand single frame + dim-light luma check (`< 55/255`) |

> [!IMPORTANT]
> **Critical Guardrail:** Input tensor layout is strictly **`NCHW` `(1, 3, H, W)`** (channel-first: all R, then all G, then all B), RGB `float32` scaled `[0.0, 1.0]`. **Do NOT use legacy `NHWC` preprocessing.** All tensors are read **by index** (`0`), never by legacy tensor name strings.

---

## 2. Locked Label Order (`app/assets/labels/`)

### A. Street Hazards (`app/assets/labels/hazards_labels.txt`) — 5 Classes

| Index | Class ID | Priority Tier | Preempts |
| :-: | :--- | :-: | :--- |
| `0` | `open_gutter` | **P0 CRITICAL** | `vehicle`, `stairs_steps`, `person` |
| `1` | `head_level_obstacle` | **P0 CRITICAL** | `vehicle`, `stairs_steps`, `person` |
| `2` | `stairs_steps` | **P1 HIGH** | `person` |
| `3` | `vehicle` | **P1 HIGH** | `person` |
| `4` | `person` | **P2 MEDIUM** | None |

### B. Old & New Naira Notes (`app/assets/labels/naira_labels.txt`) — 7 Classes

| Index | Class ID | Spoken Denomination (EN-NG) |
| :-: | :--- | :--- |
| `0` | `naira_200_old` | `"Old two hundred Naira note"` |
| `1` | `naira_200_new` | `"Redesigned two hundred Naira note"` |
| `2` | `naira_500_old` | `"Old five hundred Naira note"` |
| `3` | `naira_500_new` | `"Redesigned five hundred Naira note"` |
| `4` | `naira_1000_old` | `"Old one thousand Naira note"` |
| `5` | `naira_1000_new` | `"Redesigned one thousand Naira note"` |
| `6` | `unclear_background` | `"Note unclear. Hold steadier or turn on flashlight."` |

*(ML Lead sign-off: If `ml/` export uses a different class index order, commit the updated `hazards_labels.txt` / `naira_labels.txt` alongside the frozen `.tflite` release tag so index mapping stays 100% locked.)*

---

## 3. Output Tensor Decoding Modes (Both Supported in `app/lib/services/litert/`)

1. **Mode A — `w8a32` with `nms=False` (or embedded post-processing):**
   - Shape: `(1, max_det, 6)` → `[x1, y1, x2, y2, score, class_id]` in **input pixel coordinates** (`0..H`).
   - App filters by per-class confidence threshold (`>= 0.45` hazards, `>= 0.75` Naira); **no Dart NMS required**.
2. **Mode B — Static INT8 (`quantize=8`):**
   - Shape: `(1, 4 + C, anchors)` (e.g., `(1, 9, 3549)` for `416×416`, 5 classes) in **normalized `[0, 1]` `[cx, cy, w, h, class_0..class_4]`** format.
   - App converts `cx,cy,w,h → x1,y1,x2,y2`, filters by score threshold, and runs **class-aware Dart NMS (`IoU >= 0.45`)**.

---

## 4. Phase 3 Python ↔ Flutter Parity Check Protocol

Before Feature Freeze (**Jan 12**):
1. ML Lead freezes 5–10 fixed validation images (`ml/parity_samples/`) and commits reference JSON outputs from Python `ai-edge-litert` (`boxes`, `scores`, `class_ids`).
2. Mobile Lead runs the identical images through Flutter `NchwPreprocessor` + `IsolateInterpreter` + `YoloOutputDecoder`.
3. **Pass Gate:** Top boxes and confidence scores match Python `ai-edge-litert` within **`< 1%`**. If GPU/NNAPI delegate diverges, app falls back deterministically to CPU `IsolateInterpreter`.
