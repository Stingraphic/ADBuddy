<div align="center">

<img src="docs/logo.png" width="112" alt="ADBuddy Logo" />

# ADBuddy

**A native SwiftUI iOS wireless ADB remote & management client for Android TV**

iOS 16+

[![GitHub release](https://img.shields.io/github/v/release/Stingraphic/ADBuddy?style=flat-square&color=blue)](https://github.com/Stingraphic/ADBuddy/releases)
[![Platform](https://img.shields.io/badge/platform-iOS%2016%2B-black?style=flat-square)](https://github.com/Stingraphic/ADBuddy)
[![Swift](https://img.shields.io/badge/Swift-5.10-orange?style=flat-square)](https://swift.org)
[![License](https://img.shields.io/github/license/Stingraphic/ADBuddy?style=flat-square&color=green)](LICENSE)

[简体中文](README.md) · English

[Installation](#installation) · [Screenshots](#screenshots) · [Features](#features) · [Build from Source](#option-1-build-with-xcode) · [License](#license)

</div>

---

No desktop relay and no third-party server app required on your TV. As long as your iPhone and Android TV are on the same local Wi-Fi network, ADBuddy lets you control your TV, capture screenshots/screen recordings, push files, and sideload APKs directly from iOS over the native ADB protocol.

<p align="center">\n  <img src="docs/animations/ADBuddy.svg" width="100%" alt="ADBuddy animated demo" />\n</p>\n
## Screenshots

<p align="center">
  <img src="docs/screenshots/1.png" width="31%" alt="ADBuddy Screenshot 1" />
  <img src="docs/screenshots/2.png" width="31%" alt="ADBuddy Screenshot 2" />
  <img src="docs/screenshots/3.png" width="31%" alt="ADBuddy Screenshot 3" />
</p>

## Features

* **Native Wireless ADB Protocol & Automatic RSA Auth**
  * Built from scratch using Apple's `Network` (`NWConnection`) and `Security` frameworks over TCP (port `5555`) and the `sync:` binary protocol, with zero third-party dependencies.
  * Automatically generates and persists a unique **RSA-2048** keypair locally on first launch (safe for both standard installs and sideloaded environments like LiveContainer).
* **TV Remote Control**
  * D-Pad navigation, OK/Back/Home/Menu, volume/mute, power control, direct text input to TV fields, and quick app launching.
* **Screenshots & Screen Recording**
  * Capture live TV screenshots (`screencap`) and save them directly to your iPhone Photos library.
  * Record TV screen sessions and pull the video straight into your iPhone Photos library.
* **Wireless APK Installer**
  * Pick `.apk` files from iOS **Files / iCloud Drive** (using `UIDocumentPickerViewController` with `asCopy: true` for full sideload compatibility), push to `/data/local/tmp`, and run `pm install`.
* **TV File Explorer**
  * Browse multi-level TV directories (default `/sdcard`), create new folders, and upload files from iPhone Photos or Files directly to the TV.
* **ADB Shell Terminal**
  * Built-in interactive shell for running custom ADB commands and inspecting output in real time.

---

## Requirements

* **OS**: iOS 16.0+
* **Toolchain**: Xcode 15+ (Swift / SwiftUI, zero external dependencies)

---

## Installation

### Option 1: Build with Xcode
1. Clone the repository and open `ADBuddy.xcodeproj`:
   ```bash
   git clone https://github.com/Stingraphic/ADBuddy.git
   cd ADBuddy
   open ADBuddy.xcodeproj
   ```
2. Select your Apple Developer Team (a free personal account works) under **Signing & Capabilities** and adjust the Bundle Identifier if needed.
3. Connect your iPhone and press Run (`Cmd + R`).

### Option 2: Sideload Unsigned IPA
Download the latest `ADBuddy-v1.18-iOS-unsigned.ipa` from [GitHub Releases](https://github.com/Stingraphic/ADBuddy/releases) and install it with AltStore, SideStore, or your preferred signing tool.

> **TV Setup**: Enable **Developer Options** on your Android TV (**Settings → About → tap Build Number**), then turn on **USB / Network ADB Debugging**. On first connection, accept the "Always allow from this computer" prompt on your TV screen.

---

## Privacy & Security

* ADBuddy operates strictly on your local network and **never collects or uploads any personal or device data**.
* Your RSA-2048 ADB keypair is generated locally on your device on first run and never shared across devices.

---

## License

Licensed under the [MIT License](LICENSE).

Made with ❤️ by [@Stingraphic](https://github.com/Stingraphic)
