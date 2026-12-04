import AppKit
import Carbon

/// 安装、卸载字游：拷贝到 /Library/Input Methods（管理员权限）、编译词库、注册输入法
enum Installer {
    static let bundleID = "com.owen.inputmethod.Zyo"
    /// 装在 ~/Library 的输入法在安全输入打开时会被系统置灰，所以装到 /Library
    static let target = URL(fileURLWithPath: "/Library/Input Methods/Zyo.app")
    static let oldTarget = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Input Methods/Zyo.app")

    /// 安装器包内的字游
    static var bundledApp: URL? { Bundle.main.url(forResource: "Zyo", withExtension: "app") }

    static func version(of app: URL) -> String? {
        let plist = app.appendingPathComponent("Contents/Info.plist")
        guard let info = NSDictionary(contentsOf: plist) else { return nil }
        return info["CFBundleShortVersionString"] as? String
    }

    static var installedVersion: String? { version(of: target) ?? version(of: oldTarget) }

    enum Failure: LocalizedError {
        case cancelled
        case missingBundle
        case script(String)
        case register(OSStatus)

        var errorDescription: String? {
            switch self {
            case .cancelled: "已取消"
            case .missingBundle: "安装包不完整，请重新下载"
            case .script(let message): message
            case .register(let status): "注册输入法失败（\(status)）"
            }
        }
    }

    // MARK: - 安装

    @MainActor
    static func copy(from source: URL) throws {
        try runAsAdmin("""
            set -e
            killall Zyo 2>/dev/null || true
            mkdir -p \(quote(target.deletingLastPathComponent().path))
            rm -rf \(quote(target.path))
            ditto \(quote(source.path)) \(quote(target.path))
            xattr -dr com.apple.quarantine \(quote(target.path)) 2>/dev/null || true
            rm -rf \(quote(oldTarget.path))
            """)
    }

    /// 以当前用户身份编译词库到 ~/Library/Application Support/Zyo，空目录约 10s
    @discardableResult
    static func deploy() async -> Bool {
        let executable = target.appendingPathComponent("Contents/MacOS/Zyo")
        return await Task.detached {
            let process = Process()
            process.executableURL = executable
            process.arguments = ["--deploy"]
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            do {
                try process.run()
            } catch {
                return false
            }
            process.waitUntilExit()
            return process.terminationStatus == 0
        }.value
    }

    /// 新系统首次安装时注销重新登录后「+」列表里才有字游，TISEnableInputSource 也不起作用，
    /// 所以只注册，由用户注销后手动添加（2026-12-03 macOS 26.6.2 虚拟机实测）
    @MainActor
    static func register() throws {
        let status = TISRegisterInputSource(target as CFURL)
        guard status == noErr else { throw Failure.register(status) }
    }

    // MARK: - 卸载

    @MainActor
    static func uninstall() throws {
        for source in inputSources() {
            TISDisableInputSource(source)
        }
        // 用户词频和编译产物（~/Library/Application Support/Zyo）保留，重装后接着用
        try runAsAdmin("""
            killall Zyo 2>/dev/null || true
            rm -rf \(quote(target.path)) \(quote(oldTarget.path))
            """)
    }

    // MARK: - 工具

    private static func inputSources() -> [TISInputSource] {
        let filter = [kTISPropertyBundleID as String: bundleID] as CFDictionary
        guard let list = TISCreateInputSourceList(filter, true)?.takeRetainedValue() else { return [] }
        return (list as NSArray).map { $0 as! TISInputSource }
    }

    /// 弹出系统的管理员密码框执行 shell 脚本；用 NSAppleScript 而不是 osascript 进程，密码框才会显示安装器的名字
    @MainActor
    private static func runAsAdmin(_ script: String) throws {
        let escaped = script
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        let source = "do shell script \"\(escaped)\" with administrator privileges"
        var error: NSDictionary?
        NSAppleScript(source: source)?.executeAndReturnError(&error)
        guard let error else { return }
        if error[NSAppleScript.errorNumber] as? Int == -128 { throw Failure.cancelled }
        throw Failure.script(error[NSAppleScript.errorMessage] as? String ?? "安装失败")
    }

    private static func quote(_ path: String) -> String {
        "'" + path.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }
}
