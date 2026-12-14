import SwiftUI
import Photos
import PhotosUI
import UniformTypeIdentifiers

// MARK: - Color 十六进制扩展
extension Color {
    init(hex: String) {
        let scanner = Scanner(string: hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted))
        var hexNumber: UInt64 = 0
        if scanner.scanHexInt64(&hexNumber) {
            let r, g, b, a: Double
            if hex.count == 6 {
                r = Double((hexNumber & 0xFF0000) >> 16) / 255.0
                g = Double((hexNumber & 0x00FF00) >> 8) / 255.0
                b = Double(hexNumber & 0x0000FF) / 255.0
                a = 1.0
                self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
                return
            } else if hex.count == 8 {
                r = Double((hexNumber & 0xFF000000) >> 24) / 255.0
                g = Double((hexNumber & 0x00FF0000) >> 16) / 255.0
                b = Double((hexNumber & 0x0000FF00) >> 8) / 255.0
                a = Double(hexNumber & 0x000000FF) / 255.0
                self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
                return
            }
        }
        self.init(.sRGB, red: 0, green: 0, blue: 0, opacity: 1)
    }
}

// MARK: - 全局设计系统规范 (Design System Tokens)
enum AppTheme {
    enum Radius {
        static let small: CGFloat = 8       // 状态徽标、芯片
        static let medium: CGFloat = 14     // 按键、输入框
        static let large: CGFloat = 18      // 子控制块、摇杆
        static let card: CGFloat = 24       // Liquid Glass 卡片容器标准大圆角
        static let dock: CGFloat = 34       // 悬浮药丸毛玻璃 Tab Bar
    }

    enum Spacing {
        static let xxs: CGFloat = 4
        static let xs: CGFloat = 8
        static let sm: CGFloat = 12
        static let md: CGFloat = 16
        static let lg: CGFloat = 20
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
    }

    enum Colors {
        // 1. 全局背景：纯深黑到极深海军蓝 (#060B14 -> #081426 -> #03070E)
        static let bgTop = Color(hex: "060B14")
        static let bgMid = Color(hex: "081426")
        static let bgBottom = Color(hex: "03070E")

        // 顶部微光深蓝泛光 (Subtle Ambient Glow)
        static let glowBlue = Color(hex: "173B6E")

        // 2. Liquid Glass 材质基底色彩
        static let cardNavy = Color(hex: "0A1526").opacity(0.72)
        static let cardStroke = LinearGradient(
            colors: [Color.white.opacity(0.18), Color.white.opacity(0.04)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )

        // 3. 关键行动按钮：醒目亮蓝渐变与高光
        static let primaryBlueGradient = LinearGradient(
            colors: [Color(hex: "2980FE"), Color(hex: "1064E8")],
            startPoint: .top,
            endPoint: .bottom
        )
        static let primaryBlueGlow = Color(hex: "2980FE").opacity(0.48)

        // 4. Liquid Glass Dock 材质
        static let dockBg = Color(hex: "071120").opacity(0.82)
        static let activeTabBg = Color(hex: "173A6B").opacity(0.70)
        static let activeTabTint = Color(hex: "4AA2FF")
        static let inactiveTabTint = Color.white.opacity(0.55)

        // 状态指示色
        static let statusGreen = Color(hex: "10D070")
        static let statusOrange = Color(hex: "FF9500")
        static let statusRed = Color(hex: "FF3B30")
        static let accentCyan = Color(hex: "3FA4FF")
    }
}

// MARK: - 统一卡片修饰器 (保持主界面纯净高质感深色卡片，避免全界面滥用玻璃)
struct GlassCardModifier: ViewModifier {
    var radius: CGFloat = AppTheme.Radius.card

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(AppTheme.Colors.cardNavy)
                    .overlay(
                        RoundedRectangle(cornerRadius: radius, style: .continuous)
                            .stroke(AppTheme.Colors.cardStroke, lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.35), radius: 14, x: 0, y: 6)
            )
    }
}

extension View {
    func glassCard(radius: CGFloat = AppTheme.Radius.card) -> some View {
        self.modifier(GlassCardModifier(radius: radius))
    }

    @ViewBuilder
    func applyGlassButtonStyle(isProminent: Bool = false) -> some View {
        if #available(iOS 26.0, *) {
            if isProminent {
                self.buttonStyle(.glassProminent)
            } else {
                self.buttonStyle(.glass)
            }
        } else {
            self.buttonStyle(PlainButtonStyle())
        }
    }
}

// MARK: - Apple 官方 Liquid Glass 规范架构说明 (Adopting Liquid Glass 技术规范)
// 遵循 Apple HIG 与官方 Liquid Glass 文档：
// 1. 系统标准控件与原生 Glass API（GlassEffectContainer + .buttonStyle(.glass) / .glassProminent）专属用于浮动交互层（Dock 导航栏与顶层操作按钮）。
// 2. 严禁使用自定义 .ultraThinMaterial、虚假手绘高光或渐变叠色，让系统原生光线反射与菲涅尔折射完全接管。
// 3. 底部导航栏优先采用 .safeAreaBar(edge: .bottom) 悬浮挂载，让下方内容滑动时透出真实的物理光学毛玻璃模糊效果。

// MARK: - 统一全景深空微光背景修饰组件 (Background & Lighting - 完全对标 MiniWatts 原生质感)
struct GlobalAtmosphereBackground: View {
    var glow: Color = AppTheme.Colors.accentCyan
    var glowIntensity: Double = 1.0
    private let spacing: CGFloat = 28

    var body: some View {
        ZStack {
            // 1. 底层：深邃碳晶微冷渐变 (#141822 -> #0A0D14 -> #07090E)
            LinearGradient(
                colors: [
                    Color(hex: "141822"),
                    Color(hex: "0A0D14"),
                    Color(hex: "07090E")
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            // 2. 仪器级超细微网格矩阵 (对标 MiniWatts 28pt 极细坐标网格纹理，全屏一体贯穿)
            Canvas { context, size in
                var path = Path()
                var x: CGFloat = 0
                while x <= size.width {
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: size.height))
                    x += spacing
                }
                var y: CGFloat = 0
                while y <= size.height {
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: size.width, y: y))
                    y += spacing
                }
                context.stroke(path, with: .color(Color.white.opacity(0.042)), lineWidth: 0.5)
            }
            .drawingGroup()

            // 3. 顶部柔和全景微光氛围 (以 plusLighter 混色平滑漫射至整个上半身与操作区)
            RadialGradient(
                colors: [glow.opacity(0.24 * glowIntensity), .clear],
                center: .init(x: 0.5, y: 0.16),
                startRadius: 0,
                endRadius: 440
            )
            .blendMode(.plusLighter)
        }
        .ignoresSafeArea()
    }
}

// MARK: - 页面容器脚手架 (确保全屏无缝一体化背景，彻底根除 TabView 导致的中间黑块)
struct TabPageScaffold<Content: View>: View {
    let topHeader: AnyView
    @ViewBuilder let content: () -> Content

    var body: some View {
        ZStack {
            GlobalAtmosphereBackground()

            VStack(spacing: 0) {
                topHeader
                    .padding(.horizontal, 20)
                    .padding(.top, 6)
                    .padding(.bottom, 6)

                content()
            }
        }
    }
}

// MARK: - 设备数据持久化模型
struct SavedDevice: Identifiable, Codable, Equatable {
    var id: String { ip }
    var ip: String
    var port: UInt16 = 5555
    var customName: String?
    var model: String
    var brand: String
    var androidVersion: String
    var resolution: String = ""
    var lastConnected: Date

    var displayName: String {
        if let custom = customName, !custom.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return custom
        }
        let b = brand.trimmingCharacters(in: .whitespacesAndNewlines)
        let m = model.trimmingCharacters(in: .whitespacesAndNewlines)
        if !b.isEmpty && !m.isEmpty {
            if m.lowercased().contains(b.lowercased()) {
                return m
            } else {
                return "\(b.uppercased()) \(m)"
            }
        }
        return m.isEmpty ? "Android 智能电视" : m
    }
}

// MARK: - 设备存储管理
final class DeviceStorage {
    private static let key = "saved_adb_devices_v4"

    static func loadDevices() -> [SavedDevice] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let list = try? JSONDecoder().decode([SavedDevice].self, from: data) else {
            return []
        }
        return list.sorted { $0.lastConnected > $1.lastConnected }
    }

    static func saveOrUpdate(ip: String, port: UInt16 = 5555, model: String, brand: String, androidVersion: String, resolution: String) {
        var list = loadDevices()
        let cleanModel = model.isEmpty ? "Android 电视" : model
        let cleanBrand = brand.isEmpty ? "TV" : brand

        if let idx = list.firstIndex(where: { $0.ip == ip }) {
            let existingCustom = list[idx].customName
            list[idx].model = cleanModel
            list[idx].brand = cleanBrand
            list[idx].androidVersion = androidVersion
            list[idx].resolution = resolution
            list[idx].lastConnected = Date()
            list[idx].customName = existingCustom
        } else {
            let newDev = SavedDevice(
                ip: ip,
                port: port,
                customName: nil,
                model: cleanModel,
                brand: cleanBrand,
                androidVersion: androidVersion,
                resolution: resolution,
                lastConnected: Date()
            )
            list.insert(newDev, at: 0)
        }

        if let data = try? JSONEncoder().encode(list) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    static func updateCustomName(for ip: String, newName: String) {
        var list = loadDevices()
        if let idx = list.firstIndex(where: { $0.ip == ip }) {
            let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
            list[idx].customName = trimmed.isEmpty ? nil : trimmed
            if let data = try? JSONEncoder().encode(list) {
                UserDefaults.standard.set(data, forKey: key)
            }
        }
    }

    static func deleteDevice(at ip: String) {
        var list = loadDevices()
        list.removeAll(where: { $0.ip == ip })
        if let data = try? JSONEncoder().encode(list) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}

// MARK: - 品牌主题与视觉
struct BrandTheme {
    let name: String
    let icon: String
    let color: Color

    static func parse(brand: String, model: String) -> BrandTheme {
        let combined = (brand + " " + model).lowercased()
        if combined.contains("sony") || combined.contains("bravia") {
            return BrandTheme(name: "SONY", icon: "tv.inset.filled", color: Color(red: 0.12, green: 0.42, blue: 0.95))
        } else if combined.contains("xiaomi") || combined.contains("redmi") || combined.contains("mitv") {
            return BrandTheme(name: "Xiaomi", icon: "tv.fill", color: Color(red: 1.0, green: 0.42, blue: 0.0))
        } else if combined.contains("tcl") {
            return BrandTheme(name: "TCL", icon: "tv.fill", color: Color(red: 0.92, green: 0.15, blue: 0.15))
        } else if combined.contains("hisense") {
            return BrandTheme(name: "Hisense", icon: "tv.fill", color: Color(red: 0.05, green: 0.55, blue: 0.85))
        } else if combined.contains("huawei") || combined.contains("honor") {
            return BrandTheme(name: "HUAWEI", icon: "tv.fill", color: Color(red: 0.85, green: 0.1, blue: 0.15))
        } else if combined.contains("google") || combined.contains("chromecast") || combined.contains("android") {
            return BrandTheme(name: "Google TV", icon: "tv.and.mediabox.fill", color: Color(red: 0.15, green: 0.75, blue: 0.4))
        } else if combined.contains("samsung") {
            return BrandTheme(name: "SAMSUNG", icon: "tv.fill", color: Color(red: 0.08, green: 0.45, blue: 0.85))
        } else {
            let label = brand.trimmingCharacters(in: .whitespacesAndNewlines)
            return BrandTheme(name: label.isEmpty ? "Android TV" : label.uppercased(), icon: "tv.fill", color: Color.blue)
        }
    }
}

// MARK: - 媒体保存安全管理器 (仅直存系统相册，零文件与缓存残留，失败自动清理)
final class MediaManager {
    static func saveImage(_ image: UIImage, completion: @escaping (Bool, String) -> Void) {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else {
                DispatchQueue.main.async {
                    completion(false, "保存失败：未授予系统相册权限")
                }
                return
            }

            PHPhotoLibrary.shared().performChanges({
                PHAssetChangeRequest.creationRequestForAsset(from: image)
            }) { success, error in
                DispatchQueue.main.async {
                    if success {
                        completion(true, "截图已保存至系统相册！")
                    } else {
                        let reason = error?.localizedDescription ?? "相册写入失败"
                        completion(false, "截图保存相册失败: \(reason)")
                    }
                }
            }
        }
    }

    static func saveVideo(from tempURL: URL, completion: @escaping (Bool, String) -> Void) {
        let cleanup = {
            try? FileManager.default.removeItem(at: tempURL)
        }

        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else {
                cleanup()
                DispatchQueue.main.async {
                    completion(false, "保存失败：未授予相册权限，临时录屏已自动删除")
                }
                return
            }

            PHPhotoLibrary.shared().performChanges({
                PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: tempURL)
            }) { success, error in
                // 无论成功或失败，导入完成后立即删除临时录屏缓存，确保零缓存残留
                cleanup()
                DispatchQueue.main.async {
                    if success {
                        completion(true, "录屏已保存至系统相册，临时缓存已清理！")
                    } else {
                        let reason = error?.localizedDescription ?? "相册写入失败"
                        completion(false, "录屏保存相册失败（已自动删除缓存）: \(reason)")
                    }
                }
            }
        }
    }
}

// MARK: - 主界面 (Apple Liquid Glass 全套技术集成)
struct ContentView: View {
    @StateObject private var adb = ADBClient()
    @State private var selectedTab: TabItem = .remote
    @State private var showDeviceManagerSheet = false
    @State private var showAboutSheet = false

    // 设备改名状态
    @State private var editingDevice: SavedDevice?
    @State private var editingNameInput: String = ""
    @State private var showRenameAlert = false

    // 常用设备列表
    @State private var savedDevices: [SavedDevice] = []

    // 吐司提示
    @State private var toastMessage: String?
    @State private var showToast = false

    @Namespace private var dockNamespace

    // 悬浮 Liquid Glass Dock 原生手势交互状态 (支持长按滑动与触感反馈)
    private let dockFeedbackGenerator = UISelectionFeedbackGenerator()

    enum TabItem: String, CaseIterable {
        case remote = "遥控器"
        case capture = "影音捕获"
        case transfer = "文件应用"
        case tools = "系统工具"

        var icon: String {
            switch self {
            case .remote: return "gamecontroller.fill"
            case .capture: return "camera.viewfinder"
            case .transfer: return "folder.fill"
            case .tools: return "terminal.fill"
            }
        }
    }

    var body: some View {
        ZStack {
            // 全局深邃微光背景 (兜底防穿透)
            GlobalAtmosphereBackground()

            // 原生系统 Liquid Glass Dock 导航架构 (全屏根容器，完全对标 MiniWatts 与 Apple HIG 标准规范)
            TabView(selection: $selectedTab) {
                TabPageScaffold(topHeader: AnyView(topAestheticHeader)) {
                    RemoteControlView(adb: adb, showToast: triggerToast, openDeviceSheet: { showDeviceManagerSheet = true })
                }
                .tabItem {
                    Label(TabItem.remote.rawValue, systemImage: TabItem.remote.icon)
                }
                .tag(TabItem.remote)

                TabPageScaffold(topHeader: AnyView(topAestheticHeader)) {
                    MediaCaptureView(adb: adb, showToast: triggerToast, openDeviceSheet: { showDeviceManagerSheet = true })
                }
                .tabItem {
                    Label(TabItem.capture.rawValue, systemImage: TabItem.capture.icon)
                }
                .tag(TabItem.capture)

                TabPageScaffold(topHeader: AnyView(topAestheticHeader)) {
                    TransferAndExplorerView(adb: adb, showToast: triggerToast, openDeviceSheet: { showDeviceManagerSheet = true })
                }
                .tabItem {
                    Label(TabItem.transfer.rawValue, systemImage: TabItem.transfer.icon)
                }
                .tag(TabItem.transfer)

                TabPageScaffold(topHeader: AnyView(topAestheticHeader)) {
                    SystemToolsView(adb: adb, showToast: triggerToast, openDeviceSheet: { showDeviceManagerSheet = true })
                }
                .tabItem {
                    Label(TabItem.tools.rawValue, systemImage: TabItem.tools.icon)
                }
                .tag(TabItem.tools)
            }
            .tint(AppTheme.Colors.accentCyan)

            // 顶部浮动灵动通知 Toast (居顶，绝不遮挡底部导航栏与按键)
            if showToast, let msg = toastMessage {
                VStack {
                    HStack(spacing: 8) {
                        Image(systemName: msg.contains("失败") || msg.contains("错误") ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                            .foregroundColor(msg.contains("失败") || msg.contains("错误") ? AppTheme.Colors.statusOrange : AppTheme.Colors.accentCyan)
                            .font(.system(size: 15, weight: .bold))
                        Text(msg)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.white)
                            .lineLimit(2)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(
                        Capsule()
                            .fill(Color(hex: "081220").opacity(0.92))
                            .overlay(Capsule().stroke(Color.white.opacity(0.15), lineWidth: 1))
                            .shadow(color: Color.black.opacity(0.40), radius: 12, x: 0, y: 4)
                    )
                    .padding(.top, 52)
                    .transition(.asymmetric(
                        insertion: .move(edge: .top).combined(with: .opacity),
                        removal: .opacity.combined(with: .scale(scale: 0.95))
                    ))
                    Spacer()
                }
                .zIndex(999)
            }
        }
        .onAppear {
            refreshSavedDevices()
            // 彻底清除 UIKit 层 UITabBarController 的默认纯黑底色，确保 Backdrop 全屏穿透
            UIView.appearance(whenContainedInInstancesOf: [UITabBarController.self]).backgroundColor = .clear
        }
        // 设备管理 Sheet
        .sheet(isPresented: $showDeviceManagerSheet) {
            DeviceManagerSheet(
                adb: adb,
                savedDevices: $savedDevices,
                onSelectDevice: { ip in
                    showDeviceManagerSheet = false
                    connectTo(ip: ip)
                },
                onEditDevice: { dev in
                    self.editingDevice = dev
                    self.editingNameInput = dev.customName ?? dev.displayName
                    self.showRenameAlert = true
                },
                triggerToast: triggerToast
            )
        }
        // 关于页面 Sheet
        .sheet(isPresented: $showAboutSheet) {
            AboutSheet()
        }
        // 手动重命名 Alert
        .alert("自定义电视名称", isPresented: $showRenameAlert) {
            TextField("例如：客厅索尼电视", text: $editingNameInput)
            Button("保存") {
                if let dev = editingDevice {
                    DeviceStorage.updateCustomName(for: dev.ip, newName: editingNameInput)
                    refreshSavedDevices()
                    triggerToast("已更新设备名称！")
                }
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("你可以给此电视设置一个独一无二的名字，断开后永久保留。")
        }
    }

    // MARK: - 顶栏与悬浮状态胶囊 (遵循暗黑拟态卡片层次，原生 Glass 按键)
    private var topAestheticHeader: some View {
        HStack(alignment: .center) {
            // 左侧：若已连接则提供快捷断开按键
            if adb.isConnected {
                if #available(iOS 26.0, *) {
                    Button(action: {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        adb.disconnect()
                        triggerToast("已断开电视连接")
                    }) {
                        Image(systemName: "bolt.slash.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(AppTheme.Colors.statusRed)
                            .frame(width: 36, height: 36)
                    }
                    .buttonStyle(.glass)
                    .accessibilityLabel("断开当前电视连接")
                } else {
                    Button(action: {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        adb.disconnect()
                        triggerToast("已断开电视连接")
                    }) {
                        Image(systemName: "bolt.slash.fill")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(AppTheme.Colors.statusRed)
                            .frame(width: 40, height: 40)
                            .background(
                                Circle()
                                    .fill(AppTheme.Colors.statusRed.opacity(0.18))
                                    .overlay(Circle().stroke(AppTheme.Colors.statusRed.opacity(0.35), lineWidth: 1))
                            )
                    }
                    .accessibilityLabel("断开当前电视连接")
                }
            } else {
                Color.clear.frame(width: 40, height: 40)
            }

            Spacer()

            // 中间：标题与悬浮状态小胶囊 Badge
            VStack(spacing: 4) {
                Text(currentDeviceTitle)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)

                Button(action: {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    showDeviceManagerSheet = true
                }) {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(adb.isConnected ? AppTheme.Colors.statusGreen : AppTheme.Colors.statusOrange)
                            .frame(width: 7, height: 7)
                            .shadow(color: (adb.isConnected ? AppTheme.Colors.statusGreen : AppTheme.Colors.statusOrange).opacity(0.8), radius: 4)

                        Text(adb.isConnected ? "ADB Connected" : "No Device Connected")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(adb.isConnected ? AppTheme.Colors.statusGreen : AppTheme.Colors.statusOrange)

                        Image(systemName: "chevron.right")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor((adb.isConnected ? AppTheme.Colors.statusGreen : AppTheme.Colors.statusOrange).opacity(0.7))
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(
                        Capsule()
                            .fill(Color(hex: "07111F").opacity(0.85))
                            .overlay(
                                Capsule().stroke(
                                    (adb.isConnected ? AppTheme.Colors.statusGreen : AppTheme.Colors.statusOrange).opacity(0.35),
                                    lineWidth: 1
                                )
                            )
                            .shadow(color: Color.black.opacity(0.2), radius: 6, x: 0, y: 2)
                    )
                }
                .buttonStyle(PlainButtonStyle())
                .accessibilityLabel("当前连接状态：\(adb.isConnected ? "已连接" : "未连接")")
            }

            Spacer()

            // 右侧：原生系统 Liquid Glass 菜单 (严格遵循 Apple Liquid Glass Menu 规范)
            Menu {
                Section("电视设备与控制") {
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        showDeviceManagerSheet = true
                    } label: {
                        Label("电视设备管理与切换", systemImage: "tv")
                    }

                    if adb.isConnected {
                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            Task {
                                await adb.fetchDeviceInfo()
                                triggerToast("已刷新设备硬件状态")
                            }
                        } label: {
                            Label("刷新电视信息", systemImage: "arrow.clockwise")
                        }
                    }
                }

                Section("功能导航") {
                    Button {
                        selectTab(.remote)
                    } label: {
                        Label("电视遥控器", systemImage: "gamecontroller")
                    }
                    Button {
                        selectTab(.capture)
                    } label: {
                        Label("影音捕获与录屏", systemImage: "camera")
                    }
                    Button {
                        selectTab(.transfer)
                    } label: {
                        Label("文件与应用传输", systemImage: "folder")
                    }
                    Button {
                        selectTab(.tools)
                    } label: {
                        Label("系统终端与工具", systemImage: "wrench.and.screwdriver")
                    }
                }

                Section {
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        showAboutSheet = true
                    } label: {
                        Label("关于 ADBuddy", systemImage: "info.circle")
                    }
                }

                if adb.isConnected {
                    Divider()
                    Button(role: .destructive) {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        adb.disconnect()
                        triggerToast("已断开电视连接")
                    } label: {
                        Label("断开电视连接", systemImage: "bolt.slash.fill")
                    }
                }
            } label: {
                Image(systemName: "ellipsis.circle.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white.opacity(0.92))
                    .frame(width: 38, height: 38)
            }
            .applyGlassButtonStyle(isProminent: false)
            .accessibilityLabel("更多操作与设备设置菜单")
        }
    }

    private func selectTab(_ tab: TabItem) {
        if selectedTab != tab {
            dockFeedbackGenerator.selectionChanged()
            withAnimation(.spring(response: 0.32, dampingFraction: 0.74)) {
                selectedTab = tab
            }
        }
    }

    private var currentDeviceTitle: String {
        if let saved = savedDevices.first(where: { $0.ip == adb.tvModel || true }), adb.isConnected {
            return saved.displayName
        }
        if !adb.tvBrand.isEmpty && !adb.tvModel.isEmpty {
            return "\(adb.tvBrand.uppercased()) \(adb.tvModel)"
        }
        return adb.tvModel.isEmpty ? "Android 智能电视" : adb.tvModel
    }

    private func connectTo(ip: String) {
        guard !ip.isEmpty else {
            triggerToast("请输入有效的电视 IP")
            return
        }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()

        Task {
            do {
                try await adb.connect(host: ip)
                triggerToast("已连接到 \(adb.tvBrand) \(adb.tvModel)")

                // 强制同步保存 品牌 + 电视型号
                DeviceStorage.saveOrUpdate(
                    ip: ip,
                    model: adb.tvModel,
                    brand: adb.tvBrand,
                    androidVersion: adb.tvAndroidVersion,
                    resolution: adb.tvResolution
                )
                refreshSavedDevices()
            } catch {
                triggerToast("连接失败: \(error.localizedDescription)")
            }
        }
    }

    private func refreshSavedDevices() {
        self.savedDevices = DeviceStorage.loadDevices()
    }

    private func triggerToast(_ msg: String) {
        toastMessage = msg
        withAnimation { showToast = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.2) {
            withAnimation { showToast = false }
        }
    }
}

// MARK: - 电视设备中心 Sheet (Liquid Glass 卡片体系)
struct DeviceManagerSheet: View {
    @ObservedObject var adb: ADBClient
    @Binding var savedDevices: [SavedDevice]
    var onSelectDevice: (String) -> Void
    var onEditDevice: (SavedDevice) -> Void
    var triggerToast: (String) -> Void

    @State private var inputIP = "192.168.1."
    @Environment(\.presentationMode) var presentationMode

    var body: some View {
        ZStack {
            GlobalAtmosphereBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // 顶栏
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("电视设备管理")
                                .font(.system(size: 24, weight: .bold))
                                .foregroundColor(.white)
                            Text("管理已记住的电视，或连接局域网新设备")
                                .font(.system(size: 13))
                                .foregroundColor(.white.opacity(0.6))
                        }
                        Spacer()
                        Button("完成") {
                            presentationMode.wrappedValue.dismiss()
                        }
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(AppTheme.Colors.accentCyan)
                    }
                    .padding(.top, 16)

                    // 当前已连接设备卡片 (支持快速断开)
                    if adb.isConnected {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("当前正在连接的电视")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(AppTheme.Colors.statusGreen)
                                Spacer()
                                Circle().fill(AppTheme.Colors.statusGreen).frame(width: 8, height: 8)
                                    .shadow(color: AppTheme.Colors.statusGreen.opacity(0.8), radius: 3)
                            }

                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(adb.tvBrand.isEmpty ? "Android 智能电视" : "\(adb.tvBrand) \(adb.tvModel)")
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundColor(.white)
                                    Text("ADB 会话活跃中 • \(adb.tvAndroidVersion)")
                                        .font(.system(size: 12))
                                        .foregroundColor(.white.opacity(0.6))
                                }

                                Spacer()

                                Button(action: {
                                    adb.disconnect()
                                    presentationMode.wrappedValue.dismiss()
                                    triggerToast("已断开电视连接")
                                }) {
                                    HStack(spacing: 4) {
                                        Image(systemName: "bolt.slash.fill")
                                        Text("断开连接")
                                    }
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(AppTheme.Colors.statusRed)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(AppTheme.Colors.statusRed.opacity(0.18))
                                    .cornerRadius(10)
                                }
                            }
                        }
                        .padding(16)
                        .glassCard(radius: AppTheme.Radius.card)
                    }

                    // 手动输入 IP 连接
                    VStack(alignment: .leading, spacing: 12) {
                        Text("手动连接新电视")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white.opacity(0.85))

                        HStack(spacing: 8) {
                            Image(systemName: "network")
                                .foregroundColor(AppTheme.Colors.accentCyan)

                            TextField("输入电视 IP (如 192.168.1.100)", text: $inputIP)
                                .font(.system(size: 15))
                                .foregroundColor(.white)
                                .keyboardType(.numbersAndPunctuation)

                            Button(action: {
                                onSelectDevice(inputIP.trimmingCharacters(in: .whitespacesAndNewlines))
                            }) {
                                Text("立即连接")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 9)
                                    .background(Capsule().fill(AppTheme.Colors.primaryBlueGradient))
                                    .shadow(color: AppTheme.Colors.primaryBlueGlow, radius: 8, x: 0, y: 3)
                            }
                        }
                        .padding(12)
                        .background(Color.black.opacity(0.25))
                        .cornerRadius(AppTheme.Radius.medium)
                        .overlay(
                            RoundedRectangle(cornerRadius: AppTheme.Radius.medium, style: .continuous)
                                .stroke(Color.white.opacity(0.1), lineWidth: 1)
                        )
                    }
                    .padding(16)
                    .glassCard()

                    // 已保存的设备列表
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("常用电视历史 (\(savedDevices.count))")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.white.opacity(0.85))
                            Spacer()
                        }

                        if savedDevices.isEmpty {
                            VStack(spacing: 10) {
                                Image(systemName: "tv.badge.wifi")
                                    .font(.system(size: 36))
                                    .foregroundColor(.white.opacity(0.3))
                                Text("暂无已记住的电视")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(.white.opacity(0.75))
                                Text("在上方的输入框中填写电视 IP 地址，点击【立即连接】即可自动保存并记住设备。")
                                    .font(.system(size: 12))
                                    .foregroundColor(.white.opacity(0.45))
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 28)
                            .padding(.horizontal, 16)
                        } else {
                            ForEach(savedDevices) { dev in
                                savedDeviceCard(dev)
                            }
                        }
                    }
                }
                .padding(20)
            }
        }
    }

    private func savedDeviceCard(_ dev: SavedDevice) -> some View {
        HStack {
            let theme = BrandTheme.parse(brand: dev.brand, model: dev.model)
            Image(systemName: theme.icon)
                .font(.system(size: 22))
                .foregroundColor(theme.color)
                .frame(width: 36)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(dev.displayName)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)

                    Button(action: { onEditDevice(dev) }) {
                        Image(systemName: "pencil.circle")
                            .font(.system(size: 16))
                            .foregroundColor(AppTheme.Colors.accentCyan)
                    }
                    .accessibilityLabel("修改电视名称")
                }

                Text("\(dev.ip) • \(dev.androidVersion)")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.6))

                if let custom = dev.customName, !custom.isEmpty {
                    Text("硬件: \(dev.brand) \(dev.model)")
                        .font(.system(size: 10))
                        .foregroundColor(.white.opacity(0.4))
                }
            }

            Spacer()

            Button(action: {
                onSelectDevice(dev.ip)
            }) {
                Text("连接")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(AppTheme.Colors.primaryBlueGradient))
                    .shadow(color: AppTheme.Colors.primaryBlueGlow, radius: 6, x: 0, y: 2)
            }
            .accessibilityLabel("连接到 \(dev.displayName)")
        }
        .padding(14)
        .glassCard(radius: AppTheme.Radius.large)
        .contextMenu {
            Button(action: { onEditDevice(dev) }) {
                Label("重命名电视名称", systemImage: "pencil")
            }
            Button(role: .destructive, action: {
                DeviceStorage.deleteDevice(at: dev.ip)
                savedDevices = DeviceStorage.loadDevices()
            }) {
                Label("删除此设备", systemImage: "trash")
            }
        }
    }
}

// MARK: - 1. 遥控器视图 (Apple Liquid Glass 触控圆盘 + 双滚轴 + 底部打字呼吸间隙)
struct RemoteControlView: View {
    @ObservedObject var adb: ADBClient
    var showToast: (String) -> Void
    var openDeviceSheet: () -> Void

    @State private var inputText = ""
    @State private var showNumberPad = false

    var body: some View {
        GeometryReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    // 顶部弹性呼吸间距 (将整个遥控器整体居中下移，避免紧贴顶栏)
                    Spacer(minLength: 18)

                    // 1. 系统按键 (电源、静音、信号源、重启)
                    HStack(spacing: 14) {
                        glassControlButton(icon: "power", label: "电源", color: AppTheme.Colors.statusRed) { sendKey(26) }
                        glassControlButton(icon: "speaker.slash.fill", label: "静音", color: .secondary) { sendKey(164) }
                        glassControlButton(icon: "tv", label: "信号源", color: AppTheme.Colors.accentCyan) { sendKey(178) }
                        glassControlButton(icon: "arrow.clockwise", label: "重启", color: AppTheme.Colors.statusOrange) {
                            Task { _ = try? await adb.executeShell("reboot") }
                            showToast("已向电视发送重启指令")
                        }
                    }
                    .padding(.horizontal, 16)

                    Spacer(minLength: 12)

                    // 2. 辅助功能行 (返回、主页、菜单、数字小键盘开关)
                    HStack(spacing: 14) {
                        glassControlButton(icon: "arrow.uturn.backward", label: "返回", color: AppTheme.Colors.statusOrange) { sendKey(4) }
                        glassControlButton(icon: "house.fill", label: "主页", color: Color(hex: "2980FE")) { sendKey(3) }
                        glassControlButton(icon: "text.justify", label: "菜单", color: Color.purple) { sendKey(82) }
                        glassControlButton(icon: "number", label: showNumberPad ? "收起" : "数字键", color: AppTheme.Colors.statusGreen) {
                            withAnimation(.spring()) { showNumberPad.toggle() }
                        }
                    }
                    .padding(.horizontal, 16)

                    Spacer(minLength: 16)

                    // 3. 核心大型 D-Pad 方向控制圆盘 (276pt 深邃拟态圆盘)
                    largeSiriClickpad

                    Spacer(minLength: 16)

                    // 4. 实体遥控器双滚轴 + 媒体控制岛 (VOL+ - / 播放 / CH+ -)
                    rockerAndMediaControlIsland
                        .padding(.horizontal, 16)

                    // 展开数字键盘
                    if showNumberPad {
                        Spacer(minLength: 12)
                        numberPadGrid
                            .padding(.horizontal, 16)
                            .transition(.opacity.combined(with: .scale(scale: 0.95)))
                    }

                    Spacer(minLength: 14)

                    // 5. 底部文字即时同步输入框
                    smartKeyboardBar
                        .padding(.horizontal, 16)

                    // 底部对称弹性留白 (与顶部 Spacer 协同实现整屏纵向舒适居中)
                    Spacer(minLength: 28)
                }
                .frame(maxWidth: .infinity, minHeight: proxy.size.height)
                .padding(.bottom, 20)
            }
        }
    }

    // 276pt 大型方向触控圆盘
    private var largeSiriClickpad: some View {
        ZStack {
            // 外圈深蓝黑微光高光描边圆盘
            Circle()
                .fill(Color(hex: "081222").opacity(0.92))
                .overlay(
                    Circle()
                        .stroke(
                            LinearGradient(
                                colors: [Color.white.opacity(0.18), Color.white.opacity(0.04)],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 1
                        )
                )
                .shadow(color: Color.black.opacity(0.35), radius: 14, x: 0, y: 6)
                .frame(width: 276, height: 276)

            // 方向按键
            VStack {
                dpadDirectionButton(icon: "chevron.up", keycode: 19, label: "向上")
                Spacer()
            }
            .frame(height: 276)

            VStack {
                Spacer()
                dpadDirectionButton(icon: "chevron.down", keycode: 20, label: "向下")
            }
            .frame(height: 276)

            HStack {
                dpadDirectionButton(icon: "chevron.left", keycode: 21, label: "向左")
                Spacer()
            }
            .frame(width: 276)

            HStack {
                Spacer()
                dpadDirectionButton(icon: "chevron.right", keycode: 22, label: "向右")
            }
            .frame(width: 276)

            // 中心 OK 按钮 (亮蓝 Liquid Glass + 鲜明光晕)
            Button(action: { sendKey(23) }) {
                ZStack {
                    Circle()
                        .fill(AppTheme.Colors.primaryBlueGradient)
                        .frame(width: 96, height: 96)
                        .overlay(
                            Circle()
                                .stroke(Color.white.opacity(0.28), lineWidth: 1)
                        )
                        .shadow(color: AppTheme.Colors.primaryBlueGlow, radius: 14, x: 0, y: 5)

                    Text("OK")
                        .font(.system(size: 22, weight: .black))
                        .foregroundColor(.white)
                }
            }
            .buttonStyle(ScaleButtonStyle())
            .accessibilityLabel("确定")
            .accessibilityHint("确认当前电视选中的项目")
        }
    }

    private func dpadDirectionButton(icon: String, keycode: Int, label: String) -> some View {
        Button(action: { sendKey(keycode) }) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.white.opacity(0.85))
                .frame(width: 70, height: 70)
                .contentShape(Rectangle())
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityLabel(label)
        .accessibilityHint("向\(label)移动电视光标")
    }

    // 双滚轴与播放控制岛
    private var rockerAndMediaControlIsland: some View {
        HStack(alignment: .center, spacing: 14) {
            // 左侧：音量调节机械摇杆 (绝对圆角 Capsule)
            verticalRocker(topIcon: "plus", label: "VOL", bottomIcon: "minus", topKey: 24, bottomKey: 25)

            // 中间：多媒体播放控制卡片 (「多媒体播放控制」文字置于框外底部)
            VStack(spacing: 8) {
                HStack(spacing: 14) {
                    Button(action: { sendKey(89) }) {
                        Image(systemName: "gobackward.10")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 46, height: 46)
                            .background(
                                Circle()
                                    .fill(Color.white.opacity(0.08))
                                    .overlay(Circle().stroke(Color.white.opacity(0.12), lineWidth: 1))
                            )
                    }
                    .accessibilityLabel("快退 10 秒")

                    // 播放/暂停关键按钮：亮蓝胶囊
                    Button(action: { sendKey(85) }) {
                        Image(systemName: "playpause.fill")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 60, height: 48)
                            .background(Capsule().fill(AppTheme.Colors.primaryBlueGradient))
                            .shadow(color: AppTheme.Colors.primaryBlueGlow, radius: 8, x: 0, y: 3)
                    }
                    .accessibilityLabel("播放或暂停")

                    Button(action: { sendKey(90) }) {
                        Image(systemName: "goforward.10")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 46, height: 46)
                            .background(
                                Circle()
                                    .fill(Color.white.opacity(0.08))
                                    .overlay(Circle().stroke(Color.white.opacity(0.12), lineWidth: 1))
                            )
                    }
                    .accessibilityLabel("快进 10 秒")
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .glassCard(radius: AppTheme.Radius.large)

                Text("多媒体播放控制")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.white.opacity(0.55))
            }
            .frame(maxWidth: .infinity)

            // 右侧：频道/翻页机械摇杆 (绝对圆角 Capsule)
            verticalRocker(topIcon: "chevron.up", label: "CH", bottomIcon: "chevron.down", topKey: 166, bottomKey: 167)
        }
    }

    private func verticalRocker(topIcon: String, label: String, bottomIcon: String, topKey: Int, bottomKey: Int) -> some View {
        VStack(spacing: 0) {
            Button(action: { sendKey(topKey) }) {
                Image(systemName: topIcon)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 58, height: 48)
            }
            .accessibilityLabel("\(label) 增加")

            Text(label)
                .font(.system(size: 11, weight: .black))
                .foregroundColor(AppTheme.Colors.accentCyan)
                .frame(width: 58, height: 22)

            Button(action: { sendKey(bottomKey) }) {
                Image(systemName: bottomIcon)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 58, height: 48)
            }
            .accessibilityLabel("\(label) 减少")
        }
        .background(
            Capsule()
                .fill(AppTheme.Colors.cardNavy)
                .overlay(Capsule().stroke(AppTheme.Colors.cardStroke, lineWidth: 1))
                .shadow(color: Color.black.opacity(0.35), radius: 14, x: 0, y: 6)
        )
    }

    private var numberPadGrid: some View {
        VStack(spacing: 8) {
            ForEach([[7, 8, 9], [4, 5, 6], [1, 2, 3]], id: \.self) { row in
                HStack(spacing: 12) {
                    ForEach(row, id: \.self) { num in
                        numKeyButton("\(num)", keycode: 7 + num)
                    }
                }
            }
            HStack(spacing: 12) {
                Button("DEL") { sendKey(67) }
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(AppTheme.Colors.statusRed)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Color.white.opacity(0.08))
                    .cornerRadius(AppTheme.Radius.medium)
                    .accessibilityLabel("删除键")

                numKeyButton("0", keycode: 7)

                Button("ENTER") { sendKey(66) }
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(AppTheme.Colors.accentCyan)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Color.white.opacity(0.08))
                    .cornerRadius(AppTheme.Radius.medium)
                    .accessibilityLabel("回车确认键")
            }
        }
        .padding(12)
        .glassCard(radius: AppTheme.Radius.large)
    }

    private func numKeyButton(_ title: String, keycode: Int) -> some View {
        Button(action: { sendKey(keycode) }) {
            Text(title)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(Color.white.opacity(0.08))
                .cornerRadius(AppTheme.Radius.medium)
        }
        .accessibilityLabel("数字 \(title)")
    }

    // 智能文字输入栏 (深色半透明胶囊 + 充分呼吸空间)
    private var smartKeyboardBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "keyboard")
                .foregroundColor(AppTheme.Colors.accentCyan)
                .font(.system(size: 17))
                .accessibilityHidden(true)

            TextField("手机打字同步推送到电视...", text: $inputText)
                .font(.system(size: 14))
                .foregroundColor(.white)
                .accessibilityLabel("电视文字输入框")
                .accessibilityHint("输入文本后点击右侧发送推送到电视")

            if !inputText.isEmpty {
                Button(action: { inputText = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundColor(.white.opacity(0.45))
                }
                .accessibilityLabel("清空输入内容")
            }

            // 发送按键：亮蓝胶囊按键
            Button("发送") {
                guard !inputText.isEmpty else { return }
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                let t = inputText
                Task {
                    do {
                        try await adb.sendText(t)
                        showToast("已发送文字到电视")
                        inputText = ""
                    } catch {
                        showToast("发送失败: \(error.localizedDescription)")
                    }
                }
            }
            .font(.system(size: 13, weight: .bold))
            .foregroundColor(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Capsule().fill(AppTheme.Colors.primaryBlueGradient))
            .shadow(color: AppTheme.Colors.primaryBlueGlow, radius: 6, x: 0, y: 2)
            .accessibilityLabel("发送文字至电视")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(
            Capsule()
                .fill(AppTheme.Colors.cardNavy)
                .overlay(Capsule().stroke(AppTheme.Colors.cardStroke, lineWidth: 1))
                .shadow(color: Color.black.opacity(0.25), radius: 8, x: 0, y: 3)
        )
    }

    private func glassControlButton(icon: String, label: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            action()
        }) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 23, weight: .semibold))
                    .foregroundColor(color)
                    .frame(width: 60, height: 60)
                    .background(
                        Circle()
                            .fill(Color(hex: "0E1A2C").opacity(0.85))
                            .overlay(Circle().stroke(color.opacity(0.32), lineWidth: 1))
                            .shadow(color: Color.black.opacity(0.28), radius: 7, x: 0, y: 3)
                    )

                Text(label)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white.opacity(0.88))
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(label)
        .accessibilityHint("点击发送\(label)指令至电视")
    }

    private func sendKey(_ keycode: Int) {
        if !adb.isConnected {
            openDeviceSheet()
            return
        }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        Task {
            do {
                try await adb.sendKeyEvent(keycode)
            } catch {
                showToast("按键发送失败: \(error.localizedDescription)")
            }
        }
    }
}

// MARK: - 2. 影音捕获视图 (Liquid Glass 卡片)
struct MediaCaptureView: View {
    @ObservedObject var adb: ADBClient
    var showToast: (String) -> Void
    var openDeviceSheet: () -> Void

    @State private var screenshot: UIImage?
    @State private var isCapturing = false

    // 录屏工作室状态
    @State private var recordSeconds = 15
    @State private var isRecording = false
    @State private var recordStatus = ""

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                screenshotCinemaCard
                studioRecordingCard
                Spacer(minLength: 96)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
    }

    private var screenshotCinemaCard: some View {
        VStack(spacing: 14) {
            HStack {
                Label("电视即时截图", systemImage: "camera.viewfinder")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                Spacer()

                Button(action: takeScreenshot) {
                    HStack(spacing: 6) {
                        if isCapturing {
                            ProgressView().scaleEffect(0.7)
                        } else {
                            Image(systemName: "camera.fill")
                        }
                        Text(isCapturing ? "截图中..." : "立即抓取画面")
                            .font(.system(size: 13, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(AppTheme.Colors.primaryBlueGradient))
                    .shadow(color: AppTheme.Colors.primaryBlueGlow, radius: 8, x: 0, y: 3)
                }
                .disabled(isCapturing)
            }

            // 16:9 仿真影院荧幕
            ZStack {
                RoundedRectangle(cornerRadius: AppTheme.Radius.large, style: .continuous)
                    .fill(Color.black.opacity(0.95))
                    .aspectRatio(16/9, contentMode: .fit)

                if let img = screenshot {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                        .cornerRadius(AppTheme.Radius.medium)
                } else {
                    VStack(spacing: 10) {
                        Image(systemName: "tv")
                            .font(.system(size: 44))
                            .foregroundColor(.white.opacity(0.25))
                        Text("电视屏幕暂未抓取")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white.opacity(0.75))
                        Text("点击右上角【立即抓取画面】捕获电视实时荧幕")
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.45))
                    }
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.Radius.large, style: .continuous)
                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
            )

            if let img = screenshot {
                Button(action: {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    MediaManager.saveImage(img) { _, msg in
                        showToast(msg)
                    }
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: "square.and.arrow.down.fill")
                        Text("重新保存至相册")
                    }
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(AppTheme.Colors.statusGreen)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(AppTheme.Colors.statusGreen.opacity(0.15))
                    .cornerRadius(12)
                }
            }
        }
        .padding(16)
        .glassCard()
    }

    private var studioRecordingCard: some View {
        VStack(spacing: 16) {
            HStack {
                Label("电视录像工作室", systemImage: "record.circle")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                Spacer()

                HStack(spacing: 6) {
                    Circle()
                        .fill(isRecording ? AppTheme.Colors.statusRed : Color.gray)
                        .frame(width: 8, height: 8)
                    Text(isRecording ? "REC 录制中" : "待机 STANDBY")
                        .font(.system(size: 11, weight: .black))
                        .foregroundColor(isRecording ? AppTheme.Colors.statusRed : .white.opacity(0.6))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(isRecording ? AppTheme.Colors.statusRed.opacity(0.18) : Color.white.opacity(0.08))
                .cornerRadius(6)
            }

            // 时长挑选分段药丸
            HStack(spacing: 6) {
                ForEach([5, 10, 15, 30, 60], id: \.self) { sec in
                    let isSelected = recordSeconds == sec
                    Button(action: { recordSeconds = sec }) {
                        Text("\(sec)s")
                            .font(.system(size: 13, weight: isSelected ? .bold : .medium))
                            .foregroundColor(isSelected ? .white : .white.opacity(0.6))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                Group {
                                    if isSelected {
                                        Capsule()
                                            .fill(Color.white.opacity(0.18))
                                            .overlay(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 1))
                                    } else {
                                        Capsule().fill(Color.clear)
                                    }
                                }
                            )
                    }
                    .disabled(isRecording)
                }
            }
            .padding(4)
            .background(Color.black.opacity(0.3))
            .clipShape(Capsule())

            // 大型发光雷达录制按钮
            ZStack {
                Circle()
                    .stroke(isRecording ? AppTheme.Colors.statusRed.opacity(0.4) : Color.orange.opacity(0.2), lineWidth: 4)
                    .frame(width: 110, height: 110)

                Button(action: startRecording) {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: isRecording ? [AppTheme.Colors.statusRed, Color(red: 0.8, green: 0.1, blue: 0.2)] : [Color.orange, AppTheme.Colors.statusRed],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 92, height: 92)
                            .shadow(color: (isRecording ? AppTheme.Colors.statusRed : Color.orange).opacity(0.4), radius: 10, x: 0, y: 5)

                        VStack(spacing: 3) {
                            Image(systemName: isRecording ? "stop.fill" : "record.circle")
                                .font(.system(size: 28, weight: .bold))
                                .foregroundColor(.white)
                            Text(isRecording ? "拉取中" : "录制 \(recordSeconds) 秒")
                                .font(.system(size: 11, weight: .black))
                                .foregroundColor(.white)
                        }
                    }
                }
                .disabled(isRecording)
                .buttonStyle(ScaleButtonStyle())
            }
            .padding(.vertical, 4)

            if isRecording {
                Text(recordStatus)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(AppTheme.Colors.statusOrange)
            }
        }
        .padding(16)
        .glassCard()
    }

    private func takeScreenshot() {
        if !adb.isConnected {
            openDeviceSheet()
            return
        }
        isCapturing = true
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        Task {
            do {
                let img = try await adb.takeScreenshot()
                self.screenshot = img
                MediaManager.saveImage(img) { _, msg in
                    showToast(msg)
                }
            } catch {
                showToast("截屏失败: \(error.localizedDescription)")
            }
            isCapturing = false
        }
    }

    private func startRecording() {
        if !adb.isConnected {
            openDeviceSheet()
            return
        }
        isRecording = true
        recordStatus = "电视正在录制中 (倒计时 \(recordSeconds) 秒)..."
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()

        Task {
            do {
                let url = try await adb.recordScreen(seconds: recordSeconds) { s in
                    DispatchQueue.main.async { self.recordStatus = s }
                }

                MediaManager.saveVideo(from: url) { _, msg in
                    showToast(msg)
                }
            } catch {
                showToast("录屏失败: \(error.localizedDescription)")
            }
            isRecording = false
        }
    }
}

// MARK: - 3. 文件与应用 (置顶 APK 安装，多层级电视目录)
struct TransferAndExplorerView: View {
    @ObservedObject var adb: ADBClient
    var showToast: (String) -> Void
    var openDeviceSheet: () -> Void

    // 目录层级
    @State private var currentPath: String = "/sdcard"
    @State private var directoryItems: [TVFileItem] = []
    @State private var isLoadingDir = false

    // 新建文件夹弹窗
    @State private var showNewFolderAlert = false
    @State private var newFolderNameInput = ""

    enum FileImportMode {
        case generalFile
        case apk
    }

    // 上传状态
    @State private var showFileImporter = false
    @State private var fileImportMode: FileImportMode = .generalFile
    @State private var showPhotoPicker = false

    @State private var isUploading = false
    @State private var uploadProgress: Double = 0.0
    @State private var uploadStatusText: String = ""

    // APK 安装
    @State private var isInstallingAPK = false
    @State private var apkProgress: Double = 0.0
    @State private var apkStatusText = ""
    @State private var lastInstallResult = ""

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                topAPKInstallSection
                multiLevelTVExplorerSection
                Spacer(minLength: 96)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
        .onAppear {
            if adb.isConnected {
                loadDirectory(currentPath)
            }
        }
        .sheet(isPresented: $showFileImporter) {
            DocumentPickerSheet(contentTypes: [.item]) { url in
                switch fileImportMode {
                case .generalFile:
                    handlePickedFile(url)
                case .apk:
                    handlePickedAPK(url)
                }
            }
        }
        .sheet(isPresented: $showPhotoPicker) {
            PhotoVideoPicker { tempURL, filename in
                uploadLocalURL(tempURL, filename: filename)
            }
        }
        .alert("在当前电视目录创建新文件夹", isPresented: $showNewFolderAlert) {
            TextField("输入文件夹名称", text: $newFolderNameInput)
            Button("创建") {
                createRemoteFolder()
            }
            Button("取消", role: .cancel) {}
        }
    }

    // 第一部分：一键安装 APK
    private var topAPKInstallSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("一键安装 APK 到电视", systemImage: "arrow.down.app.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                Spacer()
                Text("静默后台推送安装")
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.55))
            }

            Button(action: {
                if !adb.isConnected { openDeviceSheet(); return }
                fileImportMode = .apk
                showFileImporter = true
            }) {
                HStack(spacing: 8) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 18))
                    Text(isInstallingAPK ? "正在安装 APK 中..." : "选择本地 APK 安装包")
                        .font(.system(size: 15, weight: .bold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Capsule().fill(AppTheme.Colors.primaryBlueGradient))
                .overlay(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 1))
                .shadow(color: AppTheme.Colors.primaryBlueGlow, radius: 12, x: 0, y: 5)
            }
            .disabled(isInstallingAPK)

            if isInstallingAPK {
                VStack(alignment: .leading, spacing: 4) {
                    ProgressView(value: apkProgress, total: 1.0)
                        .accentColor(AppTheme.Colors.accentCyan)
                    Text(apkStatusText)
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.7))
                }
            }

            if !lastInstallResult.isEmpty {
                HStack {
                    Image(systemName: lastInstallResult.contains("Success") ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                        .foregroundColor(lastInstallResult.contains("Success") ? AppTheme.Colors.statusGreen : AppTheme.Colors.statusRed)
                    Text("安装结果: \(lastInstallResult)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white)
                        .lineLimit(2)
                }
                .padding(10)
                .background(lastInstallResult.contains("Success") ? AppTheme.Colors.statusGreen.opacity(0.15) : AppTheme.Colors.statusRed.opacity(0.15))
                .cornerRadius(10)
            }
        }
        .padding(16)
        .glassCard()
    }

    // 第二部分：多层级电视目录与双源上传
    private var multiLevelTVExplorerSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("电视文件管理器 (多层级)", systemImage: "folder.badge.gearshape")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                Spacer()

                Button(action: {
                    if !adb.isConnected { openDeviceSheet(); return }
                    showNewFolderAlert = true
                }) {
                    Image(systemName: "folder.badge.plus")
                        .font(.system(size: 16))
                        .foregroundColor(AppTheme.Colors.accentCyan)
                }

                Button(action: {
                    if !adb.isConnected { openDeviceSheet(); return }
                    loadDirectory(currentPath)
                }) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 16))
                        .foregroundColor(AppTheme.Colors.accentCyan)
                }
            }

            // 可点击多层级面包屑路径
            breadcrumbBar

            // 常用目录快捷跳跃
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    quickJumpChip("📥 下载", "/sdcard/Download")
                    quickJumpChip("🎬 电影", "/sdcard/Movies")
                    quickJumpChip("🖼️ 相册", "/sdcard/DCIM")
                    quickJumpChip("🎵 音乐", "/sdcard/Music")
                    quickJumpChip("📦 临时", "/data/local/tmp")
                    quickJumpChip("💾 根目录", "/sdcard")
                }
            }

            // 多层级目录列表
            VStack(spacing: 1) {
                if currentPath != "/sdcard" && currentPath != "/" {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.turn.left.up")
                            .foregroundColor(AppTheme.Colors.accentCyan)
                        Text(".. 返回上一级")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(AppTheme.Colors.accentCyan)
                        Spacer()
                    }
                    .padding(.vertical, 10)
                    .padding(.horizontal, 12)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        goUpDirectory()
                    }
                    Divider().background(Color.white.opacity(0.08))
                }

                if isLoadingDir {
                    HStack {
                        Spacer()
                        ProgressView().scaleEffect(0.8)
                        Text("正在拉取电视目录...")
                            .font(.system(size: 13))
                            .foregroundColor(.white.opacity(0.6))
                        Spacer()
                    }
                    .padding(24)
                } else if directoryItems.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "folder.badge.questionmark")
                            .font(.system(size: 32))
                            .foregroundColor(.white.opacity(0.3))
                        Text("当前文件夹暂无内容")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white.opacity(0.75))
                        Text("当前目录为空或受系统安全隔离保护\n可尝试返回上一级或通过下方按钮上传文件")
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.45))
                            .multilineTextAlignment(.center)
                    }
                    .padding(.vertical, 28)
                    .padding(.horizontal, 16)
                    .frame(maxWidth: .infinity)
                } else {
                    ForEach(directoryItems) { item in
                        HStack(spacing: 10) {
                            Image(systemName: item.iconName)
                                .foregroundColor(item.isDirectory ? .yellow : AppTheme.Colors.accentCyan)
                                .font(.system(size: 16))
                                .frame(width: 22)

                            Text(item.name)
                                .font(.system(size: 14, weight: item.isDirectory ? .semibold : .regular))
                                .foregroundColor(item.isDirectory ? .white : .white.opacity(0.8))
                                .lineLimit(1)

                            Spacer()

                            if item.isDirectory {
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12))
                                    .foregroundColor(.white.opacity(0.4))
                            }
                        }
                        .padding(.vertical, 10)
                        .padding(.horizontal, 12)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if item.isDirectory {
                                loadDirectory(item.path)
                            }
                        }
                        Divider().background(Color.white.opacity(0.08))
                    }
                }
            }
            .background(Color.black.opacity(0.30))
            .cornerRadius(AppTheme.Radius.medium)

            // 下方双源上传面板
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("上传文件至当前目录:")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white.opacity(0.7))
                    Spacer()
                }

                HStack(spacing: 12) {
                    Button(action: {
                        if !adb.isConnected { openDeviceSheet(); return }
                        showPhotoPicker = true
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "photo.on.rectangle")
                            Text("手机相册上传")
                        }
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.pink.opacity(0.85))
                        .cornerRadius(12)
                    }
                    .disabled(isUploading)

                    Button(action: {
                        if !adb.isConnected { openDeviceSheet(); return }
                        fileImportMode = .generalFile
                        showFileImporter = true
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "doc.fill")
                            Text("手机文件上传")
                        }
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.blue.opacity(0.85))
                        .cornerRadius(12)
                    }
                    .disabled(isUploading)
                }

                if isUploading {
                    VStack(alignment: .leading, spacing: 4) {
                        ProgressView(value: uploadProgress, total: 1.0)
                            .accentColor(AppTheme.Colors.statusGreen)
                        Text(uploadStatusText)
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.7))
                    }
                    .padding(.top, 4)
                }
            }
            .padding(.top, 6)
        }
        .padding(16)
        .glassCard()
    }

    private var breadcrumbBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                Button(action: { loadDirectory("/sdcard") }) {
                    Text("根目录")
                        .font(.system(size: 12, weight: currentPath == "/sdcard" ? .bold : .medium))
                        .foregroundColor(currentPath == "/sdcard" ? AppTheme.Colors.accentCyan : .white.opacity(0.6))
                }

                let comps = currentPath.split(separator: "/").map { String($0) }
                ForEach(0..<comps.count, id: \.self) { i in
                    Image(systemName: "chevron.forward")
                        .font(.system(size: 9))
                        .foregroundColor(.white.opacity(0.3))

                    let subPath = "/" + comps[0...i].joined(separator: "/")
                    Button(action: { loadDirectory(subPath) }) {
                        Text(comps[i])
                            .font(.system(size: 12, weight: i == comps.count - 1 ? .bold : .medium))
                            .foregroundColor(i == comps.count - 1 ? AppTheme.Colors.accentCyan : .white.opacity(0.85))
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color.black.opacity(0.25))
            .cornerRadius(AppTheme.Radius.small)
        }
    }

    private func quickJumpChip(_ title: String, _ path: String) -> some View {
        Button(action: { loadDirectory(path) }) {
            Text(title)
                .font(.system(size: 12, weight: currentPath == path ? .bold : .medium))
                .foregroundColor(currentPath == path ? .white : .white.opacity(0.7))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    Group {
                        if currentPath == path {
                            Capsule().fill(AppTheme.Colors.primaryBlueGradient)
                        } else {
                            Capsule().fill(Color.white.opacity(0.08))
                        }
                    }
                )
        }
    }

    private func loadDirectory(_ path: String) {
        isLoadingDir = true
        currentPath = path
        Task {
            do {
                let items = try await adb.listDirectory(at: path)
                self.directoryItems = items
            } catch {
                showToast("获取目录失败: \(error.localizedDescription)")
            }
            isLoadingDir = false
        }
    }

    private func goUpDirectory() {
        if currentPath == "/sdcard" || currentPath == "/" { return }
        var comps = currentPath.split(separator: "/").map { String($0) }
        if !comps.isEmpty {
            comps.removeLast()
            let up = "/" + comps.joined(separator: "/")
            loadDirectory(up.isEmpty ? "/" : up)
        }
    }

    private func createRemoteFolder() {
        let name = newFolderNameInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        let dir = currentPath.hasSuffix("/") ? currentPath : "\(currentPath)/"
        let full = "\(dir)\(name)"
        Task {
            do {
                try await adb.createDirectory(at: full)
                showToast("文件夹创建成功！")
                loadDirectory(currentPath)
            } catch {
                showToast("创建失败: \(error.localizedDescription)")
            }
            newFolderNameInput = ""
        }
    }

    private func readCopiedSandboxFile(from url: URL) async throws -> Data {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                defer {
                    try? FileManager.default.removeItem(at: url)
                }
                do {
                    let data = try Data(contentsOf: url)
                    continuation.resume(returning: data)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    private func handlePickedFile(_ url: URL) {
        let filename = url.lastPathComponent
        isUploading = true
        uploadProgress = 0.0
        uploadStatusText = "正在读取 \(filename)..."

        Task {
            do {
                let data = try await readCopiedSandboxFile(from: url)
                uploadData(data, filename: filename)
            } catch {
                isUploading = false
                showToast("无法读取选中的文件: \(error.localizedDescription)")
            }
        }
    }

    private func uploadLocalURL(_ tempURL: URL, filename: String) {
        defer { try? FileManager.default.removeItem(at: tempURL) }
        guard let data = try? Data(contentsOf: tempURL) else {
            showToast("无法读取选中的相册文件")
            return
        }
        uploadData(data, filename: filename)
    }

    private func uploadData(_ data: Data, filename: String) {
        let dir = currentPath.hasSuffix("/") ? currentPath : "\(currentPath)/"
        let fullPath = "\(dir)\(filename)"

        isUploading = true
        uploadProgress = 0.0
        uploadStatusText = "正在传输 \(filename)..."

        Task {
            do {
                try await adb.uploadFile(data: data, remotePath: fullPath) { p in
                    DispatchQueue.main.async {
                        self.uploadProgress = p
                        self.uploadStatusText = "上传中 (\(Int(p * 100))%)..."
                    }
                }
                showToast("已成功上传至:\n\(fullPath)")
                loadDirectory(currentPath)
            } catch {
                showToast("上传失败: \(error.localizedDescription)")
            }
            isUploading = false
        }
    }

    private func handlePickedAPK(_ url: URL) {
        isInstallingAPK = true
        apkProgress = 0.0
        apkStatusText = "正在读取 APK 文件..."
        lastInstallResult = ""

        Task {
            do {
                let data = try await readCopiedSandboxFile(from: url)
                apkStatusText = "正在推送到电视..."
                let resStr = try await adb.installAPK(data: data) { text, p in
                    DispatchQueue.main.async {
                        self.apkStatusText = text
                        self.apkProgress = p
                    }
                }
                self.lastInstallResult = resStr
                showToast("安装流程结束: \(resStr)")
            } catch {
                self.lastInstallResult = "失败: \(error.localizedDescription)"
                showToast("安装失败: \(error.localizedDescription)")
            }
            isInstallingAPK = false
        }
    }
}

// MARK: - 4. 系统与终端视图 (Liquid Glass 卡片)
struct SystemToolsView: View {
    @ObservedObject var adb: ADBClient
    var showToast: (String) -> Void
    var openDeviceSheet: () -> Void

    @State private var customCommand = "getprop ro.product.model"
    @State private var terminalOutput = "欢迎使用 ADB 终端控制台。\n输入命令并点击【执行】。\n"
    @State private var isExecuting = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                deviceInfoCard
                terminalCard
                Spacer(minLength: 96)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
    }

    private var deviceInfoCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("电视硬件与系统参数", systemImage: "info.circle.fill")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)

            VStack(spacing: 8) {
                infoRow(title: "品牌", value: adb.tvBrand.isEmpty ? (adb.isConnected ? "获取中..." : "未连接") : adb.tvBrand)
                infoRow(title: "电视型号", value: adb.tvModel)
                infoRow(title: "系统版本", value: adb.tvAndroidVersion.isEmpty ? (adb.isConnected ? "获取中..." : "未连接") : adb.tvAndroidVersion)
                infoRow(title: "屏幕分辨率", value: adb.tvResolution.isEmpty ? (adb.isConnected ? "获取中..." : "未连接") : adb.tvResolution)
            }

            if adb.isConnected {
                Button(action: {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    adb.disconnect()
                    showToast("已断开电视连接")
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: "bolt.slash.fill")
                        Text("断开当前电视连接")
                    }
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(AppTheme.Colors.statusRed)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(AppTheme.Colors.statusRed.opacity(0.15))
                    .cornerRadius(12)
                }
                .padding(.top, 4)
            }
        }
        .padding(16)
        .glassCard()
    }

    private func infoRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 14))
                .foregroundColor(.white.opacity(0.6))
            Spacer()
            Text(value)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.white)
        }
        .padding(.vertical, 2)
    }

    private var terminalCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("ADB Shell 终端控制台", systemImage: "terminal")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                Spacer()
                Button("清空") {
                    terminalOutput = ""
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(AppTheme.Colors.accentCyan)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    cmdChip("pm list packages -3")
                    cmdChip("dumpsys battery")
                    cmdChip("wm size")
                    cmdChip("input keyevent 26")
                }
            }

            ScrollView {
                Text(terminalOutput)
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundColor(AppTheme.Colors.statusGreen)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
            }
            .frame(height: 180)
            .background(Color.black.opacity(0.95))
            .cornerRadius(12)

            HStack {
                Text("$")
                    .font(.system(size: 15, weight: .bold, design: .monospaced))
                    .foregroundColor(AppTheme.Colors.accentCyan)

                TextField("输入任意 shell 命令...", text: $customCommand)
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundColor(.white)

                Button("执行") {
                    runCommand()
                }
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 7)
                .background(Capsule().fill(AppTheme.Colors.primaryBlueGradient))
                .shadow(color: AppTheme.Colors.primaryBlueGlow, radius: 6, x: 0, y: 2)
                .disabled(isExecuting)
            }
            .padding(8)
            .background(Color.white.opacity(0.08))
            .cornerRadius(12)
        }
        .padding(16)
        .glassCard()
    }

    private func cmdChip(_ cmd: String) -> some View {
        Button(action: {
            customCommand = cmd
            runCommand()
        }) {
            Text(cmd)
                .font(.system(size: 12, design: .monospaced))
                .foregroundColor(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.white.opacity(0.08))
                .cornerRadius(6)
        }
    }

    private func runCommand() {
        if !adb.isConnected {
            openDeviceSheet()
            return
        }
        let cmd = customCommand.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cmd.isEmpty else { return }

        isExecuting = true
        terminalOutput.append("\n$ \(cmd)\n")
        UIImpactFeedbackGenerator(style: .light).impactOccurred()

        Task {
            do {
                let out = try await adb.executeShell(cmd)
                terminalOutput.append(out.isEmpty ? "[执行完毕，无回显]\n" : out + "\n")
            } catch {
                terminalOutput.append("错误: \(error.localizedDescription)\n")
            }
            isExecuting = false
        }
    }
}

// MARK: - 原生文件选择器 (asCopy: true，系统自动复制至本地沙盒后读取，兼容全能签/iCloud Drive)
struct DocumentPickerSheet: UIViewControllerRepresentable {
    var contentTypes: [UTType] = [.item]
    var onPicked: (URL) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: contentTypes, asCopy: true)
        picker.allowsMultipleSelection = false
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, UIDocumentPickerDelegate {
        let parent: DocumentPickerSheet

        init(_ parent: DocumentPickerSheet) {
            self.parent = parent
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            parent.dismiss()
            if let url = urls.first {
                parent.onPicked(url)
            }
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            parent.dismiss()
        }
    }
}

// MARK: - 相册与视频选取器
struct PhotoVideoPicker: UIViewControllerRepresentable {
    var onPicked: (URL, String) -> Void
    @Environment(\.presentationMode) var presentationMode

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration()
        config.filter = .any(of: [.images, .videos])
        config.selectionLimit = 1
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, PHPickerViewControllerDelegate {
        let parent: PhotoVideoPicker

        init(_ parent: PhotoVideoPicker) {
            self.parent = parent
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            parent.presentationMode.wrappedValue.dismiss()
            guard let provider = results.first?.itemProvider else { return }

            let isVideo = provider.hasItemConformingToTypeIdentifier(UTType.movie.identifier)
            let typeIdentifier = isVideo ? UTType.movie.identifier : UTType.image.identifier
            let defaultName = isVideo ? "TV_Video_\(Int(Date().timeIntervalSince1970)).mp4" : "TV_Photo_\(Int(Date().timeIntervalSince1970)).jpg"

            provider.loadFileRepresentation(forTypeIdentifier: typeIdentifier) { url, error in
                guard let tempURL = url else { return }
                let ext = tempURL.pathExtension.isEmpty ? (isVideo ? "mp4" : "jpg") : tempURL.pathExtension
                let localTemp = FileManager.default.temporaryDirectory.appendingPathComponent("Upload_\(Int(Date().timeIntervalSince1970)).\(ext)")
                try? FileManager.default.removeItem(at: localTemp)
                try? FileManager.default.copyItem(at: tempURL, to: localTemp)

                DispatchQueue.main.async {
                    self.parent.onPicked(localTemp, localTemp.lastPathComponent)
                }
            }
        }
    }
}

struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1.0)
            .animation(.easeInOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - 关于页面 (App 介绍与版本信息)
struct AboutSheet: View {
    @Environment(\.dismiss) private var dismiss

    private var appVersion: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.16"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "16"
        return "v\(short) (Build \(build))"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                GlobalAtmosphereBackground()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 22) {
                        // App 徽标与名称
                        VStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(AppTheme.Colors.primaryBlueGradient)
                                    .frame(width: 84, height: 84)
                                    .overlay(Circle().stroke(Color.white.opacity(0.28), lineWidth: 1))
                                    .shadow(color: AppTheme.Colors.primaryBlueGlow, radius: 18, x: 0, y: 6)

                                Image(systemName: "tv.and.mediabox.fill")
                                    .font(.system(size: 36, weight: .bold))
                                    .foregroundColor(.white)
                            }

                            Text("ADBuddy")
                                .font(.system(size: 26, weight: .bold))
                                .foregroundColor(.white)

                            Text("智能电视无线 ADB 遥控与调试助手")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.white.opacity(0.70))

                            Text("版本 \(appVersion)")
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .foregroundColor(AppTheme.Colors.accentCyan)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 6)
                                .background(
                                    Capsule()
                                        .fill(AppTheme.Colors.accentCyan.opacity(0.14))
                                        .overlay(Capsule().stroke(AppTheme.Colors.accentCyan.opacity(0.35), lineWidth: 1))
                                )
                        }
                        .padding(.top, 16)

                        // App 简介卡片
                        VStack(alignment: .leading, spacing: 14) {
                            Label("关于本应用", systemImage: "sparkles")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.white)

                            Text("ADBuddy 是一款专为 iPhone 打造的纯原生无线 ADB 电视遥控与管理客户端，无需在电视端安装任何第三方服务端，即可通过局域网实现低延迟控制与系统级调试。")
                                .font(.system(size: 14))
                                .foregroundColor(.white.opacity(0.78))
                                .lineSpacing(4)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(18)
                        .glassCard()

                        // 核心功能介绍卡片
                        VStack(alignment: .leading, spacing: 14) {
                            Label("核心功能", systemImage: "square.grid.2x2.fill")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.white)

                            aboutFeatureRow(icon: "gamecontroller.fill", color: AppTheme.Colors.accentCyan, title: "全能电视遥控", desc: "大尺寸触控圆盘、胶囊双滚轴、多媒体播放控制及手机键盘同步输入。")
                            aboutFeatureRow(icon: "camera.viewfinder", color: AppTheme.Colors.statusGreen, title: "无缓存影音捕获", desc: "实时抓取电视画面与 720p 硬件编码录屏，直存系统相册且零缓存残留。")
                            aboutFeatureRow(icon: "folder.fill", color: AppTheme.Colors.statusOrange, title: "文件与应用传输", desc: "局域网无线推送安装 APK 安装包，支持电视多层级目录浏览与管理。")
                            aboutFeatureRow(icon: "terminal.fill", color: .purple, title: "内置 ADB 终端", desc: "支持常用快捷指令与自定义 Shell 命令执行，助力高效调试。")
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(18)
                        .glassCard()
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 32)
                }
            }
            .navigationTitle("关于")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") {
                        dismiss()
                    }
                    .foregroundColor(AppTheme.Colors.accentCyan)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func aboutFeatureRow(icon: String, color: Color, title: String, desc: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(color)
                .frame(width: 34, height: 34)
                .background(color.opacity(0.16))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                Text(desc)
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.65))
                    .lineSpacing(2)
            }
        }
    }
}

// MARK: - SwiftUI 实时画布预览 (Xcode Canvas Previews)
#Preview("iPhone 17 Pro Max 实时预览") {
    ContentView()
        .preferredColorScheme(.dark)
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .preferredColorScheme(.dark)
    }
}
