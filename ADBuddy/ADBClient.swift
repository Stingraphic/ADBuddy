import Foundation
import Network
import Security
import UIKit

// MARK: - 辅助字节序解析 (杜绝 ARM64 内存对齐异常崩溃)
@inline(__always)
func readUInt32LE(from data: Data, offset: Int) -> UInt32 {
    guard offset + 4 <= data.count else { return 0 }
    let b0 = UInt32(data[offset])
    let b1 = UInt32(data[offset + 1]) << 8
    let b2 = UInt32(data[offset + 2]) << 16
    let b3 = UInt32(data[offset + 3]) << 24
    return b0 | b1 | b2 | b3
}

// MARK: - 线程安全的单次触发阀门 (替换指针操作，防止 EXC_BAD_ACCESS)
final class ContinuationGate: @unchecked Sendable {
    private var isResumed = false
    private let lock = NSLock()

    func resumeOnce(_ block: () -> Void) {
        lock.lock()
        defer { lock.unlock() }
        if !isResumed {
            isResumed = true
            block()
        }
    }
}

// MARK: - ADB 协议数据包
struct ADBPacket {
    static let A_SYNC: UInt32 = 0x434e5953
    static let A_CNXN: UInt32 = 0x4e584e43
    static let A_AUTH: UInt32 = 0x48545541
    static let A_OPEN: UInt32 = 0x4e45504f
    static let A_OKAY: UInt32 = 0x59414b4f
    static let A_CLSE: UInt32 = 0x45534c43
    static let A_WRTE: UInt32 = 0x45545257

    let command: UInt32
    let arg0: UInt32
    let arg1: UInt32
    let dataLength: UInt32
    let dataCheck: UInt32
    let magic: UInt32
    let data: Data

    func serialize() -> Data {
        var header = Data(capacity: 24 + data.count)
        var c = command.littleEndian
        var a0 = arg0.littleEndian
        var a1 = arg1.littleEndian
        var len = dataLength.littleEndian
        var chk = dataCheck.littleEndian
        var mag = magic.littleEndian
        header.append(Data(bytes: &c, count: 4))
        header.append(Data(bytes: &a0, count: 4))
        header.append(Data(bytes: &a1, count: 4))
        header.append(Data(bytes: &len, count: 4))
        header.append(Data(bytes: &chk, count: 4))
        header.append(Data(bytes: &mag, count: 4))
        header.append(data)
        return header
    }

    static func create(command: UInt32, arg0: UInt32, arg1: UInt32, data: Data = Data()) -> ADBPacket {
        var sum: UInt32 = 0
        for byte in data { sum = sum &+ UInt32(byte) }
        return ADBPacket(
            command: command,
            arg0: arg0,
            arg1: arg1,
            dataLength: UInt32(data.count),
            dataCheck: sum,
            magic: command ^ 0xFFFFFFFF,
            data: data
        )
    }
}

// MARK: - ADB RSA 鉴权 (首次启动自动生成 2048 位 RSA 密钥并持久化至 UserDefaults，避免 LiveContainer Keychain 崩溃)
struct ADBAuthKey {
    private static let privateKeyStorageKey = "ADBuddy.RSA2048.PrivateKeyDER"

    private static let cachedKeyPair: (secKey: SecKey, adbPubKeyBase64: String)? = {
        let privAttrs: [String: Any] = [
            kSecAttrKeyType as String: kSecAttrKeyTypeRSA,
            kSecAttrKeyClass as String: kSecAttrKeyClassPrivate,
            kSecAttrKeySizeInBits as String: 2048
        ]

        var secKey: SecKey?
        if let savedData = UserDefaults.standard.data(forKey: privateKeyStorageKey) {
            var err: Unmanaged<CFError>?
            secKey = SecKeyCreateWithData(savedData as CFData, privAttrs as CFDictionary, &err)
        }

        if secKey == nil {
            let genAttrs: [String: Any] = [
                kSecAttrKeyType as String: kSecAttrKeyTypeRSA,
                kSecAttrKeySizeInBits as String: 2048,
                kSecPrivateKeyAttrs as String: [
                    kSecAttrIsPermanent as String: false
                ]
            ]
            var err: Unmanaged<CFError>?
            if let newKey = SecKeyCreateRandomKey(genAttrs as CFDictionary, &err),
               let exported = SecKeyCopyExternalRepresentation(newKey, &err) as Data? {
                UserDefaults.standard.set(exported, forKey: privateKeyStorageKey)
                secKey = newKey
            }
        }

        guard let validKey = secKey,
              let pubB64 = buildADBPublicKeyBase64(from: validKey) else {
            return nil
        }
        return (validKey, pubB64)
    }()

    static var adbPubKeyBase64: String {
        cachedKeyPair?.adbPubKeyBase64 ?? ""
    }

    static func sign(token: Data) -> Data? {
        guard let secKey = cachedKeyPair?.secKey else { return nil }
        var error: Unmanaged<CFError>?
        guard let signature = SecKeyCreateSignature(secKey, .rsaSignatureDigestPKCS1v15SHA1, token as CFData, &error) else { return nil }
        return signature as Data
    }

    private static func buildADBPublicKeyBase64(from secKey: SecKey) -> String? {
        guard let pubKey = SecKeyCopyPublicKey(secKey),
              let pubDER = SecKeyCopyExternalRepresentation(pubKey, nil) as Data?,
              let (modBE, exp) = parseRSAPublicKeyDER(pubDER),
              modBE.count == 256 else { return nil }

        let modLE = Array(modBE.reversed())
        var nWords = [UInt32](repeating: 0, count: 64)
        for i in 0..<64 {
            let base = i * 4
            nWords[i] = UInt32(modLE[base])
                | (UInt32(modLE[base + 1]) << 8)
                | (UInt32(modLE[base + 2]) << 16)
                | (UInt32(modLE[base + 3]) << 24)
        }

        let n0 = nWords[0]
        var inv: UInt32 = 1
        for _ in 0..<6 {
            inv = inv &* (2 &- n0 &* inv)
        }
        let n0inv = UInt32(0) &- inv

        // Compute rr = 2^4096 mod n via 4096 modular doublings
        var x = [UInt32](repeating: 0, count: 65)
        x[0] = 1
        for _ in 0..<4096 {
            var carry: UInt32 = 0
            for i in 0..<65 {
                let nextCarry = x[i] >> 31
                x[i] = (x[i] << 1) | carry
                carry = nextCarry
            }
            var ge = x[64] > 0
            if !ge {
                for i in stride(from: 63, through: 0, by: -1) {
                    if x[i] != nWords[i] {
                        ge = x[i] > nWords[i]
                        break
                    }
                    if i == 0 { ge = true }
                }
            }
            if ge {
                var borrow: UInt64 = 0
                for i in 0..<64 {
                    let diff = UInt64(x[i]) &- UInt64(nWords[i]) &- borrow
                    x[i] = UInt32(truncatingIfNeeded: diff)
                    borrow = (diff >> 63) & 1
                }
                x[64] = x[64] &- UInt32(borrow)
            }
        }

        var out = Data(capacity: 524)
        var wordsCountLE = UInt32(64).littleEndian
        var n0invLE = n0inv.littleEndian
        var expLE = exp.littleEndian
        out.append(Data(bytes: &wordsCountLE, count: 4))
        out.append(Data(bytes: &n0invLE, count: 4))
        out.append(contentsOf: modLE)
        for i in 0..<64 {
            var w = x[i].littleEndian
            out.append(Data(bytes: &w, count: 4))
        }
        out.append(Data(bytes: &expLE, count: 4))
        return out.base64EncodedString()
    }

    private static func parseRSAPublicKeyDER(_ der: Data) -> (modulus: [UInt8], exponent: UInt32)? {
        var idx = 0
        let bytes = [UInt8](der)
        func readLength() -> Int? {
            guard idx < bytes.count else { return nil }
            let b = bytes[idx]; idx += 1
            if b < 0x80 { return Int(b) }
            let count = Int(b & 0x7F)
            guard count > 0, count <= 4, idx + count <= bytes.count else { return nil }
            var len = 0
            for _ in 0..<count { len = (len << 8) | Int(bytes[idx]); idx += 1 }
            return len
        }
        guard idx < bytes.count, bytes[idx] == 0x30 else { return nil }
        idx += 1
        guard let _ = readLength() else { return nil }

        guard idx < bytes.count, bytes[idx] == 0x02 else { return nil }
        idx += 1
        guard let modLen = readLength(), idx + modLen <= bytes.count else { return nil }
        var modBytes = Array(bytes[idx..<(idx + modLen)])
        idx += modLen
        while modBytes.first == 0 && modBytes.count > 256 { modBytes.removeFirst() }
        while modBytes.count < 256 { modBytes.insert(0, at: 0) }

        guard idx < bytes.count, bytes[idx] == 0x02 else { return nil }
        idx += 1
        guard let expLen = readLength(), idx + expLen <= bytes.count else { return nil }
        var exp: UInt32 = 0
        for b in bytes[idx..<(idx + expLen)] { exp = (exp << 8) | UInt32(b) }
        return (modBytes, exp)
    }
}

// MARK: - ADB 单流通讯管理器
final class ADBStream {
    let localId: UInt32
    let remoteId: UInt32
    private var buffer = Data()
    private var isClosed = false
    private let client: ADBClient

    init(localId: UInt32, remoteId: UInt32, client: ADBClient) {
        self.localId = localId
        self.remoteId = remoteId
        self.client = client
    }

    func write(_ data: Data) async throws {
        let packet = ADBPacket.create(command: ADBPacket.A_WRTE, arg0: localId, arg1: remoteId, data: data)
        try await client.sendPacket(packet)
    }

    func read(count: Int) async throws -> Data {
        while buffer.count < count {
            if isClosed {
                if buffer.isEmpty {
                    throw ADBClient.ADBError.connectionClosed
                }
                let available = buffer
                buffer.removeAll()
                return available
            }
            let packet = try await client.receivePacket()
            if packet.arg1 == localId {
                if packet.command == ADBPacket.A_WRTE {
                    buffer.append(packet.data)
                    let okay = ADBPacket.create(command: ADBPacket.A_OKAY, arg0: localId, arg1: remoteId)
                    try await client.sendPacket(okay)
                } else if packet.command == ADBPacket.A_CLSE {
                    isClosed = true
                }
            }
        }
        let result = buffer.prefix(count)
        buffer.removeSubrange(0..<count)
        return result
    }

    func readAll() async throws -> Data {
        while !isClosed {
            let packet = try await client.receivePacket()
            if packet.arg1 == localId {
                if packet.command == ADBPacket.A_WRTE {
                    buffer.append(packet.data)
                    let okay = ADBPacket.create(command: ADBPacket.A_OKAY, arg0: localId, arg1: remoteId)
                    try await client.sendPacket(okay)
                } else if packet.command == ADBPacket.A_CLSE {
                    isClosed = true
                    let clse = ADBPacket.create(command: ADBPacket.A_CLSE, arg0: localId, arg1: remoteId)
                    try? await client.sendPacket(clse)
                    break
                }
            }
        }
        let result = buffer
        buffer.removeAll()
        return result
    }

    func close() async throws {
        if !isClosed {
            isClosed = true
            let clse = ADBPacket.create(command: ADBPacket.A_CLSE, arg0: localId, arg1: remoteId)
            try? await client.sendPacket(clse)
        }
    }
}

// MARK: - 电视文件/文件夹实体
struct TVFileItem: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let isDirectory: Bool
    let path: String

    var iconName: String {
        if isDirectory { return "folder.fill" }
        let ext = (name as NSString).pathExtension.lowercased()
        switch ext {
        case "apk": return "arrow.down.app.fill"
        case "mp4", "mkv", "avi", "mov", "ts", "flv": return "film.fill"
        case "mp3", "flac", "wav", "aac", "ogg": return "music.note"
        case "jpg", "jpeg", "png", "webp", "gif": return "photo.fill"
        case "zip", "rar", "7z", "tar", "gz": return "doc.zipper"
        case "txt", "log", "json", "xml": return "doc.text.fill"
        default: return "doc.fill"
        }
    }
}

// MARK: - ADB 客户端
@MainActor
final class ADBClient: ObservableObject {
    @Published var isConnected = false
    @Published var statusMessage = "未连接"
    @Published var tvModel = "未知电视"
    @Published var tvBrand = ""
    @Published var tvAndroidVersion = ""
    @Published var tvResolution = ""

    private var connection: NWConnection?
    private var localIdCounter: UInt32 = 1
    private var maxDataSize: UInt32 = 256 * 1024

    private(set) var lastHost: String = ""
    private(set) var lastPort: UInt16 = 5555

    enum ADBError: LocalizedError {
        case disconnected, connectionClosed, connectionFailed(String), timeout, commandFailed(String)
        var errorDescription: String? {
            switch self {
            case .disconnected: return "电视未连接"
            case .connectionClosed: return "连接已断开"
            case .connectionFailed(let msg): return "连接失败: \(msg)"
            case .timeout: return "操作超时"
            case .commandFailed(let msg): return "执行失败: \(msg)"
            }
        }
    }

    func ensureConnected() async throws {
        if connection == nil || !isConnected {
            guard !lastHost.isEmpty else { throw ADBError.disconnected }
            try await connect(host: lastHost, port: lastPort)
        }
    }

    // MARK: 1. 连接与认证
    func connect(host: String, port: UInt16 = 5555) async throws {
        disconnect()
        self.lastHost = host
        self.lastPort = port
        statusMessage = "连接中..."

        let endpoint = NWEndpoint.hostPort(host: NWEndpoint.Host(host), port: NWEndpoint.Port(rawValue: port)!)
        let conn = NWConnection(to: endpoint, using: .tcp)
        self.connection = conn

        let gate = ContinuationGate()
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            conn.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    gate.resumeOnce { continuation.resume() }
                case .failed(let err):
                    gate.resumeOnce { continuation.resume(throwing: err) }
                case .cancelled:
                    gate.resumeOnce { continuation.resume(throwing: ADBError.disconnected) }
                default: break
                }
            }
            conn.start(queue: .global(qos: .userInitiated))
        }

        // 发起握手
        statusMessage = "握手中..."
        let hostString = "host::features=shell_v2,cmd,stat_v2\0"
        let cnxnPacket = ADBPacket.create(
            command: ADBPacket.A_CNXN,
            arg0: 0x01000000,
            arg1: maxDataSize,
            data: hostString.data(using: .utf8)!
        )
        try await sendPacket(cnxnPacket)

        // 鉴权轮询
        while true {
            let res = try await receivePacket()
            if res.command == ADBPacket.A_CNXN {
                self.maxDataSize = res.arg1
                self.isConnected = true
                self.statusMessage = "已连接"
                break
            } else if res.command == ADBPacket.A_AUTH {
                if res.arg0 == 1 { // A_AUTH_TOKEN
                    let token = res.data
                    if let signature = ADBAuthKey.sign(token: token) {
                        let sigPacket = ADBPacket.create(command: ADBPacket.A_AUTH, arg0: 2, arg1: 0, data: signature)
                        try await sendPacket(sigPacket)

                        let nextPacket = try await receivePacket()
                        if nextPacket.command == ADBPacket.A_CNXN {
                            self.isConnected = true
                            self.statusMessage = "已连接"
                            break
                        }
                    }
                    self.statusMessage = "请在电视屏幕上勾选【始终允许】并点击【确定】..."
                    let pubKeyString = "\(ADBAuthKey.adbPubKeyBase64) adbuddy@ios\0"
                    let pubKeyPacket = ADBPacket.create(
                        command: ADBPacket.A_AUTH,
                        arg0: 3,
                        arg1: 0,
                        data: pubKeyString.data(using: .utf8)!
                    )
                    try await sendPacket(pubKeyPacket)
                }
            }
        }

        // 同步等待硬件信息解析，确保外部连接回调时立即拿到真实的品牌与型号
        await self.fetchDeviceInfo()
    }

    func disconnect() {
        connection?.cancel()
        connection = nil
        isConnected = false
        statusMessage = "未连接"
    }

    func fetchDeviceInfo() async {
        // 1. 获取型号 (多级回退确保不为空)
        var foundModel = ""
        if let model = try? await executeShell("getprop ro.product.model") {
            let clean = model.trimmingCharacters(in: .whitespacesAndNewlines)
            if !clean.isEmpty && clean.lowercased() != "unknown" { foundModel = clean }
        }
        if foundModel.isEmpty, let model2 = try? await executeShell("getprop ro.product.device") {
            let clean = model2.trimmingCharacters(in: .whitespacesAndNewlines)
            if !clean.isEmpty && clean.lowercased() != "unknown" { foundModel = clean }
        }
        if foundModel.isEmpty, let model3 = try? await executeShell("getprop ro.build.product") {
            let clean = model3.trimmingCharacters(in: .whitespacesAndNewlines)
            if !clean.isEmpty && clean.lowercased() != "unknown" { foundModel = clean }
        }
        if !foundModel.isEmpty { self.tvModel = foundModel }

        // 2. 获取品牌/制造商
        var foundBrand = ""
        if let brand = try? await executeShell("getprop ro.product.brand") {
            let clean = brand.trimmingCharacters(in: .whitespacesAndNewlines)
            if !clean.isEmpty && clean.lowercased() != "unknown" { foundBrand = clean }
        }
        if foundBrand.isEmpty, let brand2 = try? await executeShell("getprop ro.product.manufacturer") {
            let clean = brand2.trimmingCharacters(in: .whitespacesAndNewlines)
            if !clean.isEmpty && clean.lowercased() != "unknown" { foundBrand = clean }
        }
        if !foundBrand.isEmpty { self.tvBrand = foundBrand }

        // 3. 获取安卓系统版本
        if let ver = try? await executeShell("getprop ro.build.version.release") {
            let clean = ver.trimmingCharacters(in: .whitespacesAndNewlines)
            if !clean.isEmpty { self.tvAndroidVersion = "Android \(clean)" }
        }

        // 4. 获取物理分辨率
        if let size = try? await executeShell("wm size") {
            let clean = size.replacingOccurrences(of: "Physical size: ", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
            if !clean.isEmpty { self.tvResolution = clean }
        }
    }

    // MARK: 新建远程目录
    func createDirectory(at path: String) async throws {
        guard isConnected else { throw ADBError.disconnected }
        _ = try await executeShell("mkdir -p \"\(path)\"")
    }

    // MARK: 列出电视指定目录下的文件夹与文件
    func listDirectory(at path: String) async throws -> [TVFileItem] {
        guard isConnected else { throw ADBError.disconnected }
        let clean = path.trimmingCharacters(in: .whitespacesAndNewlines)
        let target = clean.isEmpty ? "/sdcard" : clean
        let output = try await executeShell("ls -1 -p \"\(target)\"")
        let lines = output.components(separatedBy: .newlines)
        var items: [TVFileItem] = []

        for raw in lines {
            let line = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty || line == "./" || line == "../" || line == "." || line == ".." { continue }
            let isDir = line.hasSuffix("/")
            let name = isDir ? String(line.dropLast()) : line
            let fullPath = target.hasSuffix("/") ? "\(target)\(name)" : "\(target)/\(name)"
            items.append(TVFileItem(name: name, isDirectory: isDir, path: fullPath))
        }

        return items.sorted { a, b in
            if a.isDirectory != b.isDirectory {
                return a.isDirectory && !b.isDirectory
            }
            return a.name.localizedStandardCompare(b.name) == .orderedAscending
        }
    }

    // MARK: 2. Shell 与按键控制 (带自动重连自愈机制)
    func executeShell(_ command: String) async throws -> String {
        try await ensureConnected()
        do {
            let stream = try await openStream("shell:\(command)\0")
            let outputData = try await stream.readAll()
            return String(data: outputData, encoding: .utf8) ?? ""
        } catch {
            // 若遭遇管道异常断开 (如 error 57)，自动尝试重新建连并重试一次
            if !lastHost.isEmpty {
                try? await connect(host: lastHost, port: lastPort)
                let retryStream = try await openStream("shell:\(command)\0")
                let retryData = try await retryStream.readAll()
                return String(data: retryData, encoding: .utf8) ?? ""
            }
            throw error
        }
    }

    func sendKeyEvent(_ keycode: Int) async throws {
        _ = try await executeShell("input keyevent \(keycode)")
    }

    func sendText(_ text: String) async throws {
        let escaped = text.replacingOccurrences(of: " ", with: "%s")
            .replacingOccurrences(of: "'", with: "\\'")
        _ = try await executeShell("input text '\(escaped)'")
    }

    // MARK: 3. 截屏 (/data/local/tmp 绝对权限目录安全抓取，彻底避免黑屏与 socket 挂死)
    func takeScreenshot() async throws -> UIImage {
        try await ensureConnected()

        let uniqueId = "\(Int(Date().timeIntervalSince1970))_\(UUID().uuidString.prefix(4))"
        let tmpRemote = "/data/local/tmp/tv_shot_\(uniqueId).png"
        let shotCmd = "screencap -p \(tmpRemote)"
        _ = try await executeShell(shotCmd)

        // 给予电视 SurfaceFlinger 300ms 完成帧缓冲区向 PNG 文件的落盘刷盘
        try await Task.sleep(nanoseconds: 300_000_000)

        let pngData = try await pullFile(remotePath: tmpRemote)
        _ = try? await executeShell("rm -f \(tmpRemote)")

        guard pngData.count > 1024, let img = UIImage(data: pngData) else {
            throw ADBError.commandFailed("电视截屏数据异常或未能正确解码画面")
        }
        return img
    }

    // MARK: 4. 录屏 (720p/4Mbps 完美适配 4K 电视硬编芯片，杜绝绿屏)
    func recordScreen(seconds: Int, progressHandler: @escaping (String) -> Void) async throws -> URL {
        try await ensureConnected()
        let uniqueId = "\(Int(Date().timeIntervalSince1970))_\(UUID().uuidString.prefix(4))"
        let tmpRemote = "/data/local/tmp/tv_record_\(uniqueId).mp4"

        progressHandler("电视正在录制中 (倒计时 \(seconds) 秒)...")

        // 关键点：4K 电视（如 Redmi X Pro 3840x2160）若不指定 size，硬件编码器会崩溃吐出全零 YUV (导致录屏纯绿)！
        // 显式指定标准 720p (1280x720) 与 4Mbps 码率，确保 MediaCodec 硬件编码器正常输出真实视频帧！
        let recordCmd = "screenrecord --size 1280x720 --bit-rate 4000000 --time-limit \(seconds) \(tmpRemote)"
        let shellOut = try await executeShell(recordCmd)

        if shellOut.contains("not found") {
            throw ADBError.commandFailed("该电视系统未内置 screenrecord 录屏组件")
        }

        progressHandler("录制完成，正在拉取视频到手机...")
        // 缓冲等待电视完成 mp4 moov 索引与文件流同步
        try await Task.sleep(nanoseconds: 600_000_000)

        let videoData = try await pullFile(remotePath: tmpRemote)
        _ = try? await executeShell("rm -f \(tmpRemote)")

        guard videoData.count > 1024 else {
            throw ADBError.commandFailed("拉取视频数据异常 (大小 \(videoData.count) 字节)，电视可能中断了录制")
        }

        let localURL = FileManager.default.temporaryDirectory.appendingPathComponent("TV_Record_\(uniqueId).mp4")
        try videoData.write(to: localURL)
        return localURL
    }

    // MARK: 5. 文件传输与 APK 安装
    func uploadFile(data: Data, remotePath: String, progress: @escaping (Double) -> Void) async throws {
        try await ensureConnected()
        let stream = try await openStream("sync:\0")

        let pathArg = "\(remotePath),33188"
        var sendReq = Data("SEND".utf8)
        var pathLenLE = UInt32(pathArg.utf8.count).littleEndian
        sendReq.append(Data(bytes: &pathLenLE, count: 4))
        sendReq.append(Data(pathArg.utf8))
        try await stream.write(sendReq)

        let chunkSize = 32 * 1024
        var offset = 0
        let total = data.count
        while offset < total {
            let len = min(chunkSize, total - offset)
            let chunk = data.subdata(in: offset..<(offset + len))

            var chunkReq = Data("DATA".utf8)
            var chunkLenLE = UInt32(len).littleEndian
            chunkReq.append(Data(bytes: &chunkLenLE, count: 4))
            chunkReq.append(chunk)
            try await stream.write(chunkReq)

            offset += len
            progress(Double(offset) / Double(max(total, 1)))
        }

        var doneReq = Data("DONE".utf8)
        var ts = UInt32(Date().timeIntervalSince1970).littleEndian
        doneReq.append(Data(bytes: &ts, count: 4))
        try await stream.write(doneReq)

        let respHeader = try await stream.read(count: 8)
        let resId = String(data: respHeader.prefix(4), encoding: .utf8) ?? ""
        if resId != "OKAY" {
            let msgLen = Int(readUInt32LE(from: respHeader, offset: 4))
            let msg = try? await stream.read(count: msgLen)
            let msgStr = msg != nil ? (String(data: msg!, encoding: .utf8) ?? "") : ""
            throw ADBError.commandFailed("传输失败: \(resId) \(msgStr)")
        }

        var quitReq = Data("QUIT".utf8)
        var zero: UInt32 = 0
        quitReq.append(Data(bytes: &zero, count: 4))
        try? await stream.write(quitReq)
        try? await stream.close()
    }

    func installAPK(data: Data, progress: @escaping (String, Double) -> Void) async throws -> String {
        let tempRemotePath = "/data/local/tmp/temp_app_install.apk"
        progress("正在推送 APK 到电视...", 0.0)
        try await uploadFile(data: data, remotePath: tempRemotePath) { p in
            progress("正在推送 APK (\(Int(p * 100))%)...", p)
        }

        progress("电视执行系统安装 (pm install)...", 1.0)
        let result = try await executeShell("pm install -r -d \(tempRemotePath)")
        _ = try? await executeShell("rm -f \(tempRemotePath)")
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - 底层流构建
    func openStream(_ destination: String) async throws -> ADBStream {
        let localId = localIdCounter
        localIdCounter += 1
        let openPacket = ADBPacket.create(
            command: ADBPacket.A_OPEN,
            arg0: localId,
            arg1: 0,
            data: destination.data(using: .utf8)!
        )
        try await sendPacket(openPacket)

        while true {
            let res = try await receivePacket()
            if res.arg1 == localId {
                if res.command == ADBPacket.A_OKAY {
                    return ADBStream(localId: localId, remoteId: res.arg0, client: self)
                } else if res.command == ADBPacket.A_CLSE {
                    throw ADBError.commandFailed("电视拒绝打开服务: \(destination)")
                }
            } else {
                // 若收到旧流残留的数据写包，回复 A_CLSE 告知电视该流已终止，防止电视 adbd 阻塞挂起
                if res.command == ADBPacket.A_WRTE {
                    let clse = ADBPacket.create(command: ADBPacket.A_CLSE, arg0: res.arg1, arg1: res.arg0)
                    try? await sendPacket(clse)
                }
            }
        }
    }

    func pullFile(remotePath: String) async throws -> Data {
        let stream = try await openStream("sync:\0")
        var hasCleanQuit = false

        func closeSyncStream() async {
            guard !hasCleanQuit else { return }
            hasCleanQuit = true
            var quitReq = Data("QUIT".utf8)
            var zero: UInt32 = 0
            quitReq.append(Data(bytes: &zero, count: 4))
            try? await stream.write(quitReq)
            try? await stream.close()
        }

        do {
            var req = Data("RECV".utf8)
            var lenLE = UInt32(remotePath.utf8.count).littleEndian
            req.append(Data(bytes: &lenLE, count: 4))
            req.append(Data(remotePath.utf8))
            try await stream.write(req)

            var fileData = Data()
            while true {
                let header = try await stream.read(count: 8)
                guard header.count == 8 else { break }
                let idStr = String(data: header.prefix(4), encoding: .utf8) ?? ""
                let chunkLen = Int(readUInt32LE(from: header, offset: 4))

                if idStr == "DATA" {
                    let chunk = try await stream.read(count: chunkLen)
                    fileData.append(chunk)
                } else if idStr == "DONE" {
                    break
                } else if idStr == "FAIL" {
                    let msgData = try await stream.read(count: chunkLen)
                    let msg = String(data: msgData, encoding: .utf8) ?? "未知错误"
                    await closeSyncStream()
                    throw ADBError.commandFailed("拉取失败: \(msg)")
                } else {
                    break
                }
            }

            await closeSyncStream()
            return fileData
        } catch {
            await closeSyncStream()
            throw error
        }
    }

    func sendPacket(_ packet: ADBPacket) async throws {
        guard let conn = connection else { throw ADBError.disconnected }
        let data = packet.serialize()
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            conn.send(content: data, completion: .contentProcessed { err in
                if let err = err { continuation.resume(throwing: err) }
                else { continuation.resume() }
            })
        }
    }

    func receivePacket() async throws -> ADBPacket {
        let headerData = try await readExact(length: 24)
        let cmd = readUInt32LE(from: headerData, offset: 0)
        let a0 = readUInt32LE(from: headerData, offset: 4)
        let a1 = readUInt32LE(from: headerData, offset: 8)
        let len = readUInt32LE(from: headerData, offset: 12)
        let chk = readUInt32LE(from: headerData, offset: 16)
        let mag = readUInt32LE(from: headerData, offset: 20)

        var payload = Data()
        if len > 0 {
            payload = try await readExact(length: Int(len))
        }
        return ADBPacket(command: cmd, arg0: a0, arg1: a1, dataLength: len, dataCheck: chk, magic: mag, data: payload)
    }

    private func readExact(length: Int) async throws -> Data {
        guard let conn = connection else { throw ADBError.disconnected }
        var acc = Data()
        while acc.count < length {
            let needed = length - acc.count
            let chunk: Data = try await withCheckedThrowingContinuation { continuation in
                conn.receive(minimumIncompleteLength: 1, maximumLength: needed) { data, _, isComplete, err in
                    if let err = err { continuation.resume(throwing: err) }
                    else if let data = data, !data.isEmpty { continuation.resume(returning: data) }
                    else if isComplete { continuation.resume(throwing: ADBError.disconnected) }
                }
            }
            acc.append(chunk)
        }
        return acc
    }
}
