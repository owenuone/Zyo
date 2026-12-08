import AppKit
import Observation

@MainActor
@Observable
final class InstallerModel {
    enum Phase {
        case ready
        case working(String)
        /// 等用户在系统设置弹出的「允许"安装字游"启用"字游"？」里点允许
        case awaitingApproval
        /// enabled 为 false 时（超时、点了不允许或跳过）要注销后手动添加
        case installed(enabled: Bool)
        case uninstalled
        case failed(String)
    }

    var phase: Phase = .ready
    private var approvalSkipped = false
    private(set) var installedVersion = Installer.installedVersion
    let version = Installer.bundledApp.flatMap(Installer.version(of:)) ?? ""

    var installTitle: String {
        guard let installedVersion else { return "立即安装" }
        return installedVersion == version ? "重新安装" : "立即更新"
    }

    func install() async {
        guard let source = Installer.bundledApp else {
            phase = .failed(Installer.Failure.missingBundle.localizedDescription)
            return
        }
        phase = .working("正在安装…")
        // 让界面先刷新，再弹出会阻塞主线程的密码框
        try? await Task.sleep(for: .milliseconds(50))
        do {
            try Installer.copy(from: source)
            phase = .working("正在编译词库，约 10 秒…")
            // 编译失败也不影响使用，首次切换到字游时会自动重新编译
            await Installer.deploy()
            let enabled: Bool
            if Installer.isEnabled {
                try Installer.register()
                await Installer.select()
                enabled = true
            } else {
                approvalSkipped = false
                phase = .awaitingApproval
                enabled = await Installer.enable(timeout: .seconds(60)) { self.approvalSkipped }
                // 弹窗在系统设置里，结束后把安装器拿回前台
                NSApp.activate(ignoringOtherApps: true)
            }
            installedVersion = Installer.installedVersion
            phase = .installed(enabled: enabled)
        } catch Installer.Failure.cancelled {
            phase = .ready
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }

    func skipApproval() {
        approvalSkipped = true
    }

    func uninstall() async {
        phase = .working("正在卸载…")
        try? await Task.sleep(for: .milliseconds(50))
        do {
            try Installer.uninstall()
            installedVersion = Installer.installedVersion
            phase = .uninstalled
        } catch Installer.Failure.cancelled {
            phase = .ready
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }
}
