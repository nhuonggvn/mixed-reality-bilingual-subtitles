<h1 align="center">Mixed Reality Bilingual Subtitles</h1>

<p align="center">
  Real-time bilingual subtitle &amp; translation system for <strong>Mixed Reality (Meta Quest 3 &amp; Android)</strong> built with Flutter, Clean Architecture (BLoC), On-Device Google ML Kit, Secure WebSocket (WSS), and WebXR.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-3.x-02569B?style=flat-square&logo=flutter" alt="Flutter" />
  <img src="https://img.shields.io/badge/Dart-3.13%2B-0175C2?style=flat-square&logo=dart" alt="Dart" />
  <img src="https://img.shields.io/badge/Architecture-Clean%20%2B%20BLoC-purple?style=flat-square" alt="Clean Architecture + BLoC" />
  <img src="https://img.shields.io/badge/XR-WebXR%20%2F%20Meta%20Quest%203-111827?style=flat-square" alt="WebXR" />
  <img src="https://img.shields.io/badge/Translation-ML%20Kit%20Offline%20%2B%20Cloud-10B981?style=flat-square" alt="Translation" />
</p>

---

## Overview

**Mixed Reality Bilingual Subtitles (`mr_bilingual_subtitle`)** is an Android companion &amp; embedded WebXR gateway application that captures live speech, translates it in real time (English &lt;-&gt; Vietnamese), and streams synchronized bilingual subtitle packets over a local **HTTPS / Secure WebSocket (`wss://`)** server directly into a **Meta Quest 3** Mixed Reality passthrough HUD.

## System Architecture

```mermaid
flowchart LR
    Mic["Android Microphone (STT)"] --> Session["SubtitleSession BLoC"]
    Session --> Translator["Hybrid Translator (On-Device ML Kit / Cloud)"]
    Translator --> History["SQLite History (sqflite)"]
    Translator --> Gateway["Embedded HTTPS / WSS MR Gateway"]
    Gateway -->|"TLS WebSocket (JSON Packets)"| Quest["Meta Quest 3 WebXR Spatial HUD"]
```

## Key Features

- **Real-Time Speech &amp; Hybrid Translation (`subtitle_session`)**:
  - Live speech recognition via `speech_to_text` with debounced/throttled translation (`TranslationThrottle`).
  - Supports **On-Device Google ML Kit** (low-latency offline translation) and **Cloud Translation** modes, with bidirectional `EN <-> VI` switching.
- **Embedded Mixed Reality Gateway &amp; WebXR HUD (`mr_gateway`)**:
  - Hosts a local TLS-secured HTTPS + WebSocket server directly from the Android device (`assets/certs/` + `assets/webxr/`).
  - Streams live bilingual subtitle packets to **Meta Quest 3** browser in passthrough WebXR mode (`mr_webxr_app.js`, `mr_pose_controller.js`, `mr_spatial_renderer.js`).
  - Real-time spatial HUD controls: head-locked vs. world-anchored modes, distance, vertical offset, and font scale sliders.
- **Persistent Bilingual History (`history`)**:
  - Local SQLite storage (`sqflite`) with summary metrics, record deletion, clear all, and export capabilities.
- **Built-In QA &amp; Benchmark Suite (`qa_benchmark`)**:
  - Evaluates translation quality (**BLEU / WER**) against a golden dataset, measures end-to-end **pipeline latency breakdown**, and tracks device endurance checklists.
- **Multi-Device Responsive UI**:
  - Designed with Clean Architecture (`data` / `domain` / `presentation`) and `flutter_bloc`, verified against small viewports (`320x640`) and `1.6x` system text scaling.

## Project Structure

```text
.
├── lib/
│   ├── main.dart
│   ├── core/                     # Theme, constants, failures, throttle, shared widgets
│   └── features/
│       ├── subtitle_session/     # Live STT, offline ML Kit & cloud translation, Home UI
│       ├── mr_gateway/           # Local HTTPS/WSS server, IP resolver, spatial HUD controls
│       ├── history/              # SQLite persistence, history BLoC, export & history UI
│       └── qa_benchmark/         # BLEU/WER metrics, latency breakdown, endurance checklist
├── assets/
│   ├── certs/                    # Self-signed TLS certs for local HTTPS/WSS gateway
│   └── webxr/                    # WebXR spatial subtitle client & gateway test page
├── scripts/
│   ├── generate_cert.ps1         # Regenerate local TLS certificates
│   └── qa_measure_device.ps1     # Device telemetry & QA measurement helper
├── test/                         # 20 unit & widget test suites across core and all features
└── docs/                         # Project plan, defense handbook, architecture notes
```

## Tech Stack

| Layer | Technologies |
|---|---|
| **App Framework** | Flutter, Dart `^3.13.4` |
| **State Management** | `flutter_bloc`, `equatable` |
| **Speech &amp; Translation** | `speech_to_text`, `google_mlkit_translation`, `http` |
| **Local Storage** | `sqflite`, `path` |
| **Mixed Reality Client** | WebXR Device API, JavaScript (`mr_webxr_app.js`, `mr_pose_controller.js`, `mr_spatial_renderer.js`), TLS WebSocket (`wss://`) |
| **Testing &amp; QA** | `flutter_test`, `flutter_lints`, built-in BLEU/WER &amp; latency benchmark module |

## Getting Started

### Prerequisites
- Flutter SDK (Dart `^3.13.4`)
- Android device (for live microphone + ML Kit on-device models)
- Meta Quest 3 (optional, on the same local Wi-Fi network for WebXR HUD testing)

### Install &amp; Run

```powershell
# 1. Install dependencies
flutter pub get

# 2. (Optional) Regenerate local TLS certificates for HTTPS/WSS gateway
powershell -ExecutionPolicy Bypass -File scripts/generate_cert.ps1

# 3. Run on connected Android device
flutter run
```

### Connecting Meta Quest 3
1. Start the **MR Gateway** inside the Android app to display the local `https://<android-lan-ip>:<port>` URL.
2. Open the Meta Quest Browser on the same Wi-Fi network, navigate to the URL, and accept the local self-signed certificate.
3. Enter **WebXR Passthrough** mode to view real-time bilingual subtitles anchored in 3D space.

## Quality Assurance &amp; Testing

```powershell
# Static analysis (must report 0 issues)
flutter analyze

# Run all unit & widget tests
flutter test
```
