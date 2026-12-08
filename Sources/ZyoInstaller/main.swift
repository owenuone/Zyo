import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var window: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let window = NSWindow(
            contentRect: .zero,
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.title = "安装字游"
        window.isMovableByWindowBackground = true
        window.standardWindowButton(.miniaturizeButton)?.isHidden = true
        window.standardWindowButton(.zoomButton)?.isHidden = true
        window.contentView = NSHostingView(rootView: InstallerView(model: InstallerModel()))
        window.center()
        window.makeKeyAndOrderFront(nil)
        self.window = window
        NSApp.activate()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

// 供 Installer.runFresh 调用：在新进程里查询启用状态 / 选中字游，退出码 0 = 成功
if CommandLine.arguments.contains(Installer.checkEnabledArgument) {
    exit(Installer.isEnabled ? 0 : 1)
}
if CommandLine.arguments.contains(Installer.selectArgument) {
    exit(Installer.selectInThisProcess() ? 0 : 1)
}

let app = NSApplication.shared
let menu = NSMenu()
let appItem = NSMenuItem()
appItem.submenu = NSMenu()
appItem.submenu?.addItem(withTitle: "退出安装字游", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
menu.addItem(appItem)
app.mainMenu = menu

let delegate = MainActor.assumeIsolated { AppDelegate() }
app.delegate = delegate
app.run()
