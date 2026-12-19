<div align="center">

<img src="docs/logo.png" width="112" alt="ADBuddy Logo" />

# ADBuddy

**一款专为 iPhone 打造的纯原生无线 ADB 电视遥控与管理客户端**

iOS 16+

[![GitHub release](https://img.shields.io/github/v/release/Stingraphic/ADBuddy?style=flat-square&color=blue)](https://github.com/Stingraphic/ADBuddy/releases)
[![Platform](https://img.shields.io/badge/platform-iOS%2016%2B-black?style=flat-square)](https://github.com/Stingraphic/ADBuddy)
[![Swift](https://img.shields.io/badge/Swift-5.10-orange?style=flat-square)](https://swift.org)
[![License](https://img.shields.io/github/license/Stingraphic/ADBuddy?style=flat-square&color=green)](LICENSE)

简体中文 · [English](README_EN.md)

[下载安装](#安装说明) · [界面预览](#界面预览) · [核心功能](#核心功能) · [编译指南](#方式一xcode-直接编译) · [开源协议](#开源协议)

</div>

---

无需电脑中转、无需在电视端安装任何第三方服务端，只要 iPhone 与 Android 电视处于同一局域网，即可通过纯原生 Swift 实现的无线 ADB 协议实现低延迟遥控、截屏录屏、APK 无线安装、文件管理与系统级调试。

\n<p align="center">\n  <img src="docs/animations/ADBuddy.svg" width="100%" alt="ADBuddy 动画演示" />\n</p>\n
## 界面预览

<p align="center">
  <img src="docs/screenshots/1.png" width="31%" alt="ADBuddy Screenshot 1" />
  <img src="docs/screenshots/2.png" width="31%" alt="ADBuddy Screenshot 2" />
  <img src="docs/screenshots/3.png" width="31%" alt="ADBuddy Screenshot 3" />
</p>

## 核心功能

* **纯原生无线 ADB 协议与自动 RSA 鉴权**
  * 基于 Apple `Network`（`NWConnection`）与 `Security` 框架从零实现 ADB TCP 协议（默认端口 `5555`）与 `sync:` 文件传输协议，零第三方依赖。
  * 首次启动在本地自动生成专属 **RSA-2048** 密钥对并持久化保存（兼容常规安装及 LiveContainer 等侧载环境），电视端勾选「始终允许」后自动完成后续免弹窗认证。
* **电视遥控器**
  * 支持方向导航、确认、返回、主页、菜单、音量调节、静音、电源键控制。
  * 支持文字输入直接发送至电视输入框，以及常用电视应用快捷启动。
* **屏幕截图与录屏**
  * 一键截取电视当前画面（`screencap`）并直接保存至 iPhone 系统相册。
  * 支持电视端录屏并将录制的视频拉取回手机相册保存。
* **APK 无线安装**
  * 支持从 iPhone「文件 / iCloud Drive」选取 `.apk` 安装包（基于 `UIDocumentPickerViewController` `asCopy: true` 安全副本机制，兼容自签 / 侧载权限），自动推送至电视并执行 `pm install`。
* **电视文件管理器**
  * 支持多层级浏览电视目录（默认 `/sdcard`）、新建文件夹，以及从手机相册或「文件」App 直接上传文件到电视指定目录。
* **ADB Shell 终端**
  * 内置轻量级交互终端，可直接向电视发送自定义 `shell` 调试命令并实时查看回显。

---

## 环境要求

* **系统要求**：iOS 16.0+
* **开发工具**：Xcode 15+（Swift / SwiftUI，无任何第三方依赖）

---

## 安装说明

### 方式一：Xcode 直接编译
1. 克隆仓库后使用 Xcode 打开 `ADBuddy.xcodeproj`：
   ```bash
   git clone https://github.com/Stingraphic/ADBuddy.git
   cd ADBuddy
   open ADBuddy.xcodeproj
   ```
2. 在 Target `ADBuddy` 的 **Signing & Capabilities** 中选择你自己的 Apple 开发者账号（免费个人账号即可），按需修改 Bundle Identifier。
3. 连接 iPhone 真机直接运行安装。

### 方式二：使用未签名包自签（Sideload）
前往 [GitHub Releases](https://github.com/Stingraphic/ADBuddy/releases) 下载最新 `ADBuddy-v1.18-iOS-unsigned.ipa`（或后续版本），通过 AltStore / SideStore / 个人签名工具签名安装。

> **使用前准备（电视端）**：请在 Android 电视的 **设置 → 关于本机** 中连续点击版本号开启「开发者模式」，并在 **开发者选项** 中打开 **USB 调试 / 网络 ADB 调试**；首次连接时请在电视屏幕上勾选「始终允许使用这台计算机进行调试」并确认。

---

## 隐私与安全说明

* ADBuddy 为纯本地局域网工具，**不收集、不上传任何设备信息或操作数据**。
* ADB 鉴权所需的 RSA-2048 私钥仅在首次使用时由当前设备本地生成并保存于应用沙盒内，不同设备互不共享。

---

## 开源协议

本项目基于 [MIT License](LICENSE) 开源。

Made with ❤️ by [@Stingraphic](https://github.com/Stingraphic)
