import Foundation
import Observation

@MainActor
@Observable
final class InstallerModel {
    enum Phase {
        case ready
        case working(String)
        case installed
        case uninstalled
        case failed(String)
    }

    var phase: Phase = .ready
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
            try Installer.register()
            installedVersion = Installer.installedVersion
            phase = .installed
        } catch Installer.Failure.cancelled {
            phase = .ready
        } catch {
            phase = .failed(error.localizedDescription)
        }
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
