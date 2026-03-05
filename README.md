# SetupSync

[![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![Android](https://img.shields.io/badge/Android-3DDC84?style=for-the-badge&logo=android&logoColor=white)](https://www.android.com)

**SetupSync** is a high-performance system utility architected for advanced Android users and developers. It provides a robust framework for local data orchestration, system-level backups, and software lifecycle management through high-speed release channels.

---

## 🚀 Core Pillar Features

### 1. Data Orchestration Engine
*   **Quick Sync**: Atomically aggregate and archive SMS, Call Logs, and Contacts into secure local storage.
*   **Comprehensive Backup**: Full system data capture including application packages (APKs) and configuration manifests.
*   **Encrypted Storage**: Secure residency of backup archives using industry-standard hashing and encryption protocols.

### 2. Intelligent Persona System
Adapt the interface and capabilities based on user technical proficiency:
*   **Basic**: Standard data backup and system monitoring.
*   **Power User**: Unlocks advanced system tools and high-speed software acquisition.
*   **Super User**: (Root Required) Enables deep-level system modifications and internal data extraction.

### 3. Professional WhatsApp Migration
A deterministic, step-by-step protocol for migrating WhatsApp ecosystems:
*   **Lockdown Protocol**: Prevents data corruption by isolating network activity.
*   **Manual-to-Automated Sequence**: Guided transition from internal app backups to automated file-system archiving.
*   **Integrity Verification**: Systematic verification of archive checksums before and after transfer.

### 4. Software Hub & Repository
*   Access a curated catalog of specialized tools directly from high-speed release channels.
*   Automatic architecture detection and versioning (supports official official sources, package managers, and GitHub releases).

---

## 🛠 Tech Stack & Architecture

*   **Framework**: Flutter (Multi-package/layered architecture)
*   **State Management**: Riverpod (Reactive state handling)
*   **Persistence**: Hive (High-performance NoSQL local storage)
*   **Networking**: Dio (Robust HTTP layer for software acquisition)
*   **Native Bridge**: Custom MethodChannel implementation for Android system interactions (Root-aware).

---

## 📂 Project Structure

```text
lib/
├── core/         # Critical design tokens, themes, and globale constants
├── models/       # Immutable data structures and domain logic
├── services/     # Pluggable business logic and native bridges
├── utils/        # Stateless utility engines (UI & Filesystem)
├── widgets/      # Reusable UI components & design system tokens
└── pages/        # Compositional screens and user workflows
```

---

## 🚀 Getting Started

1.  **Environment**: Flutter SDK
2.  **Clone & Install**:
    ```bash
    git clone https://github.com/iamthetwodigiter/SetupSync.git
    flutter pub get --no-example
    ```
3.  **Run**:
    ```bash
    flutter run
    ```

*Note: Some features require Android 10+ and/or Root permissions to function correctly.*

---

Developed by **[thetwodigiter](https://www.thetwodigiter.app)** with ❤️ for the Android community.