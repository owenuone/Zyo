import AppKit
import Carbon
import os

/// 安装、卸载字游：拷贝到 /Library/Input Methods（管理员权限）、编译词库、注册输入法
enum Installer {
    static let log = Logger(subsystem: "com.owen.inputmethod.ZyoInstaller", category: "enable")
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
        // 卸载后再装到同一路径时，LaunchServices 仍记着这里的 App 已删除，切换到字游时系统启动不了它、
        // 立刻退回原输入法（手动切换也不行）。重新登记即可（2026-12-07 虚拟机，lsregister -f 验证）
        let status = LSRegisterURL(target as CFURL, true)
        log.notice("LSRegisterURL = \(status)")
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

    @MainActor
    static func register() throws {
        let status = TISRegisterInputSource(target as CFURL)
        guard status == noErr else { throw Failure.register(status) }
        broadcastInputSourcesChanged()
    }

    /// 广播输入源列表变化，让各 App 刷新自己缓存的 TIS 列表。卸载后重装时字游的启用状态没变，
    /// 系统不发通知，各 App 的缓存里仍没有字游，选中（自动或手动）都会立刻退回原输入法
    /// （2026-12-07 虚拟机：广播后即可切换）
    private static func broadcastInputSourcesChanged() {
        let names = [
            "AppleInstalledInputSourcesChangedNotification",
            "AppleEnabledInputSourcesChangedNotification",
            "com.apple.Carbon.TISNotifyEnabledKeyboardInputSourcesChanged",
        ]
        for name in names {
            DistributedNotificationCenter.default().postNotificationName(
                NSNotification.Name(name), object: nil, userInfo: nil, deliverImmediately: true)
        }
    }

    /// 已启用时（升级、重装）只需注册并选中，不必再走 `enable`
    @MainActor
    static var isEnabled: Bool { inputSources().contains { isEnabled($0) } }

    /// 不注销直接启用字游：TISEnableInputSource 会让系统打开「键盘」设置并弹出
    /// 「允许"安装字游"启用"字游"？」，用户点允许后生效。
    /// 刚注册的输入源不在 pboard 保存的输入源缓存里，键盘设置找不到它就只打开页面、不弹窗，
    /// 所以先结束 pboard 让缓存重建；启用后再结束一次 pboard 和 TextInputMenuAgent 刷新菜单栏，然后选中字游。
    /// 做法同搜狗，2026-12-07 在 macOS 26.6.2 虚拟机对照验证（不结束 pboard 则 90s 无弹窗）。
    /// pboard 重启会丢剪贴板，每次结束 pboard 前保存、之后马上恢复（不等用户点允许，
    /// 否则等待期间剪贴板一直是空的）。返回是否启用成功
    @MainActor
    static func enable(timeout: Duration, skipped: () -> Bool) async -> Bool {
        let clock = ContinuousClock()
        let clipboard = Clipboard.save()
        kill("pboard")
        let firstKill = clock.now
        try? await Task.sleep(for: .seconds(1))
        let registered = TISRegisterInputSource(target as CFURL) == noErr
        // 卸载后重装时，注册完系统就已当作启用（只是菜单栏还没显示），再请求启用的弹窗点允许也不会有变化
        if registered { broadcastInputSourcesChanged() }
        let alreadyEnabled = registered ? await runFresh(checkEnabledArgument) : false
        log.notice("注册 \(registered)，已启用 \(alreadyEnabled)")
        if registered && !alreadyEnabled {
            for source in inputSources() {
                TISEnableInputSource(source)
            }
        }
        // 剪贴板和输入源缓存在 pboard 里是两块数据，写回剪贴板不影响刚重建的缓存
        clipboard.restore()
        guard registered else { return false }

        if !alreadyEnabled {
            let deadline = clock.now + timeout
            while !enabledInPreferences, !(await runFresh(checkEnabledArgument)) {
                guard clock.now < deadline, !skipped() else { return false }
                try? await Task.sleep(for: .seconds(1))
            }
            // launchd 对启动后 10 秒内退出的服务会推迟重启，pboard 缺席期间读写剪贴板的 App 会卡住（风火轮），
            // 所以两次结束 pboard 至少隔 10 秒。卸载后重装（alreadyEnabled）时缓存刚重建过，不需要第二次
            log.notice("已启用，等到距第一次结束 pboard 满 10 秒")
            try? await Task.sleep(until: firstKill + .seconds(10))
            // 重新保存：等待期间用户可能又复制了东西
            let latest = Clipboard.save()
            kill("pboard")
            try? await Task.sleep(for: .seconds(1))
            latest.restore()
        }
        log.notice("结束 TextInputMenuAgent，当前 \(currentSourceID, privacy: .public)")
        kill("TextInputMenuAgent")
        // 等 TextInputMenuAgent 重启完再选中（卸载后重装时它重启才把字游写进配置文件）
        try? await Task.sleep(for: .seconds(1))
        await select()
        return true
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

    static let checkEnabledArgument = "--check-enabled"
    static let selectArgument = "--select"

    /// 选中字游（切换到字游）。在新进程里做，原因见 `runFresh`
    @MainActor
    static func select() async {
        await runFresh(selectArgument)
    }

    @MainActor
    static func selectInThisProcess() -> Bool {
        guard let mode = inputSources().first(where: { isSelectCapable($0) }) else {
            log.notice("选中：找不到可选的字游输入源")
            return false
        }
        let status = TISSelectInputSource(mode)
        log.notice("选中：TISSelectInputSource = \(status)，启用 \(isEnabled(mode))，之后当前 \(currentSourceID, privacy: .public)")
        return status == noErr
    }

    static var currentSourceID: String {
        let source = TISCopyCurrentKeyboardInputSource().takeRetainedValue()
        guard let value = TISGetInputSourceProperty(source, kTISPropertyInputSourceID) else { return "?" }
        return Unmanaged<CFString>.fromOpaque(value).takeUnretainedValue() as String
    }

    /// 以给定参数在新进程里运行安装器自己（见 main.swift），返回是否成功。
    /// 本进程查过一次后 TIS 结果会缓存，只在系统发出启用列表变化通知时刷新；卸载后重装时
    /// 启用状态没有变化、不发通知，本进程一直报未启用，新进程则正常（2026-12-07 虚拟机）
    @discardableResult
    private static func runFresh(_ argument: String) async -> Bool {
        guard let executable = Bundle.main.executableURL else { return false }
        return await Task.detached {
            let process = Process()
            process.executableURL = executable
            process.arguments = [argument]
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            guard (try? process.run()) != nil else { return false }
            process.waitUntilExit()
            return process.terminationStatus == 0
        }.value
    }

    /// 直接读 HIToolbox 偏好文件：用户点允许后系统经 writeconfig 直接写这个文件，
    /// 不经 cfprefsd，所以不能用 UserDefaults 读
    private static var enabledInPreferences: Bool {
        let url = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Preferences/com.apple.HIToolbox.plist")
        guard let data = try? Data(contentsOf: url),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let sources = plist["AppleEnabledInputSources"] as? [[String: Any]]
        else { return false }
        return sources.contains { $0["Bundle ID"] as? String == bundleID }
    }

    private static func isEnabled(_ source: TISInputSource) -> Bool {
        boolProperty(source, kTISPropertyInputSourceIsEnabled)
    }

    private static func isSelectCapable(_ source: TISInputSource) -> Bool {
        boolProperty(source, kTISPropertyInputSourceIsSelectCapable)
    }

    private static func boolProperty(_ source: TISInputSource, _ key: CFString) -> Bool {
        guard let value = TISGetInputSourceProperty(source, key) else { return false }
        return CFBooleanGetValue(Unmanaged<CFBoolean>.fromOpaque(value).takeUnretainedValue())
    }

    /// 结束当前用户的系统进程，launchd 会按需重新拉起
    private static func kill(_ name: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/killall")
        process.arguments = ["-9", name]
        process.standardError = FileHandle.nullDevice
        try? process.run()
        process.waitUntilExit()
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
