# ADBuddy

> 纯原生 SwiftUI 打造的 iOS 无线 ADB 电视遥控与管理客户端 —— 无需电脑中转、无需电视端安装第三方服务端，打开即连。

---

## 应用截图

<table>
  <tr>
    <td align="center"><img src="screenshots/screenshot-1.png" width="260" alt="ADBuddy Screenshot 1" /></td>
    <td align="center"><img src="screenshots/screenshot-2.png" width="260" alt="ADBuddy Screenshot 2" /></td>
    <td align="center"><img src="screenshots/screenshot-3.png" width="260" alt="ADBuddy Screenshot 3" /></td>
  </tr>
</table>

---

## 核心功能

- **纯原生无线 ADB 协议栈**
  - 基于 Apple `Network`（`NWConnection`）与 `Security` 框架从零实现 ADB TCP 协议（端口 `5555`）与 `sync:` 文件传输协议。
  - 首次启动在本地动态生成专属 **RSA-2048** 密钥对并持久化存储（兼容常规安装及 LiveContainer 等侧载环境），电视端点击“始终允许”后自动完成后续鉴权。
- **电视遥控器**
  - 支持方向键、确认、返回、主页、菜单、音量调节、静音、电源键、文字输入发送，以及常用电视应用快捷启动。
- **屏幕截图与录屏**
  - 一键截取电视画面并保存至 iPhone 系统相册。
  - 支持电视端录屏并将视频拉取回手机相册保存。
- **APK 无线安装**
  - 支持从 iPhone「文件 / iCloud Drive」选取 `.apk`（使用 `asCopy: true` 安全副本机制，兼容自签 / 侧载权限），自动推送至电视并执行 `pm install`。
- **电视文件管理器**
  - 多层级浏览电视目录（默认 `/sdcard`）、新建文件夹，并支持从手机相册或「文件」App 直接上传文件到电视指定目录。
- **ADB Shell 终端**
  - 内置简易交互式命令行，可直接向电视发送自定义 `shell` 调试命令并查看输出。

---

## 技术栈与环境要求

- **系统要求**：iOS 16.0+
- **开发工具**：Xcode 15+ / Swift 5.10+
- **系统框架**：`SwiftUI`、`Network`、`Security`、`Photos`、`PhotosUI`、`UniformTypeIdentifiers`（零第三方依赖）

---

## 编译与运行

1. 克隆仓库并在 Xcode 中打开 [`ADBuddy.xcodeproj`](ADBuddy.xcodeproj)：
   ```bash
   git clone https://github.com/Stingraphic/ADBuddy.git
   cd ADBuddy
   open ADBuddy.xcodeproj
   ```
2. 在 **Signing & Capabilities** 中选择你自己的 Apple Developer Team（免费个人账号即可）。
3. 连接 iPhone 真机，点击 Run（`Cmd + R`）编译安装；或前往 **Releases** 下载未签名 `.ipa` 进行侧载安装。

---

## 使用前准备（电视端）

1. 在 Android 电视 / 电视盒子的 **设置 → 关于本机** 中连续点击版本号开启 **开发者模式**。
2. 进入 **开发者选项**，打开 **USB 调试** 与 **无线调试 / 网络 ADB 调试**。
3. 确保 iPhone 与电视处于同一局域网，在 ADBuddy 中输入电视 IP 地址（默认端口 `5555`）并连接；首次连接请在电视屏幕上勾选 **“始终允许使用这台计算机进行调试”** 并点击确定。

---

## 隐私与安全说明

- ADBuddy 为纯本地局域网工具，**不收集、不上传任何设备信息或操作数据**。
- ADB 鉴权所需的 RSA-2048 私钥仅在首次使用时由当前设备本地生成并保存于应用沙盒内，不同设备互不共享。

---

## 开源协议

本项目基于 [MIT License](LICENSE) 开源。
