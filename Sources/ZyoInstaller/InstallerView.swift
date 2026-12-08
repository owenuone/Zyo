import AppKit
import SwiftUI

private let teal = Color(red: 0.37, green: 0.83, blue: 0.77)       // #5ED3C5，吉祥物主色
private let deepTeal = Color(red: 0.18, green: 0.65, blue: 0.59)   // #2FA596
private let ink = Color(red: 0.14, green: 0.19, blue: 0.25)        // #233040，吉祥物描边

struct InstallerView: View {
    let model: InstallerModel

    var body: some View {
        ZStack {
            Background()
            VStack(spacing: 0) {
                Mascot()
                    .padding(.top, 52)
                content
                    .frame(maxHeight: .infinity, alignment: .top)
                    .padding(.top, 28)
            }
        }
        .frame(width: 600, height: 560)
        .preferredColorScheme(.light)
    }

    @ViewBuilder
    private var content: some View {
        switch model.phase {
        case .ready:
            VStack(spacing: 0) {
                Header()
                Button(model.installTitle) { Task { await model.install() } }
                    .buttonStyle(PillButtonStyle())
                    .keyboardShortcut(.defaultAction)
                    .padding(.top, 44)
                if model.installedVersion != nil {
                    Button("直接卸载") { Task { await model.uninstall() } }
                        .buttonStyle(LinkButtonStyle())
                        .padding(.top, 22)
                }
            }
        case .working(let step):
            VStack(spacing: 0) {
                Header()
                VStack(spacing: 14) {
                    ProgressView().controlSize(.regular)
                    Text(step).font(.system(size: 14)).foregroundStyle(.secondary)
                }
                .frame(height: 96)
                .padding(.top, 34)
            }
        case .awaitingApproval:
            VStack(spacing: 0) {
                Header()
                VStack(spacing: 14) {
                    ProgressView().controlSize(.regular)
                    Text("请在系统设置弹出的窗口中点「允许」，启用字游")
                        .font(.system(size: 14)).foregroundStyle(.secondary)
                }
                .frame(height: 96)
                .padding(.top, 34)
                Button("跳过，稍后手动添加") { model.skipApproval() }
                    .buttonStyle(LinkButtonStyle())
                    .padding(.top, 8)
            }
        case .installed(let enabled):
            VStack(spacing: 0) {
                Text("安装完成").font(.system(size: 28, weight: .semibold)).foregroundStyle(ink)
                if enabled {
                    Text("字游已启用，现在就可以打字")
                        .font(.system(size: 15)).foregroundStyle(ink.opacity(0.8)).padding(.top, 14)
                } else {
                    NextStep().padding(.top, 20)
                }
                Button("完成") { NSApp.terminate(nil) }
                    .buttonStyle(PillButtonStyle())
                    .keyboardShortcut(.defaultAction)
                    .padding(.top, 44)
            }
        case .uninstalled:
            VStack(spacing: 0) {
                Text("字游已卸载").font(.system(size: 28, weight: .semibold)).foregroundStyle(ink)
                Text("词库和输入习惯保留在本机，重新安装后接着用")
                    .font(.system(size: 13)).foregroundStyle(.secondary).padding(.top, 10)
                Button("完成") { NSApp.terminate(nil) }
                    .buttonStyle(PillButtonStyle())
                    .keyboardShortcut(.defaultAction)
                    .padding(.top, 44)
            }
        case .failed(let message):
            VStack(spacing: 0) {
                Header()
                Text(message)
                    .font(.system(size: 13)).foregroundStyle(.red)
                    .multilineTextAlignment(.center).frame(maxWidth: 420).padding(.top, 18)
                Button("重试") { model.phase = .ready }
                    .buttonStyle(PillButtonStyle())
                    .padding(.top, 22)
            }
        }
    }
}

private struct Header: View {
    var body: some View {
        VStack(spacing: 10) {
            Text("字游输入法").font(.system(size: 30, weight: .semibold))
                .foregroundStyle(ink)
            Text("边打字边翻译 · 适用于 macOS 26 或更高版本")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
        }
    }
}

/// 安装完成后还要用户自己做的事，用色块突出，免得被当成普通说明略过
private struct NextStep: View {
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.circle.fill")
                .font(.system(size: 22))
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 6) {
                Text("还差一步：注销并重新登录")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(ink)
                Text("然后在「系统设置 → 键盘 → 输入法」中添加字游")
                    .font(.system(size: 14))
                    .foregroundStyle(ink.opacity(0.8))
            }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 16)
        .background(Color(red: 1.0, green: 0.95, blue: 0.88), in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.orange.opacity(0.35)))
    }
}

private struct Mascot: View {
    @State private var floating = false

    var body: some View {
        Group {
            if let url = Bundle.main.url(forResource: "head", withExtension: "png"),
               let image = NSImage(contentsOf: url) {
                Image(nsImage: image).resizable().interpolation(.high)
            } else {
                Image(nsImage: NSApp.applicationIconImage).resizable()
            }
        }
        .frame(width: 168, height: 168)
        .shadow(color: deepTeal.opacity(0.18), radius: 16, y: 10)
        .offset(y: floating ? -4 : 4)
        .animation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true), value: floating)
        .onAppear { floating = true }
        .background(Sparkles())
    }
}

private struct Sparkles: View {
    private let items: [(x: CGFloat, y: CGFloat, size: CGFloat, color: Color)] = [
        (-150, -30, 12, Color(red: 0.98, green: 0.75, blue: 0.82)),
        (-125, 70, 18, Color(red: 0.80, green: 0.73, blue: 0.98)),
        (140, -60, 11, Color(red: 0.55, green: 0.90, blue: 0.80)),
        (165, 20, 13, Color(red: 0.98, green: 0.80, blue: 0.62)),
        (120, 85, 22, Color(red: 0.98, green: 0.82, blue: 0.66)),
    ]

    var body: some View {
        ZStack {
            ForEach(items.indices, id: \.self) { index in
                let item = items[index]
                Image(systemName: "sparkle")
                    .font(.system(size: item.size, weight: .bold))
                    .foregroundStyle(item.color)
                    .offset(x: item.x, y: item.y)
            }
        }
    }
}

private struct Background: View {
    var body: some View {
        ZStack {
            Color.white
            RadialGradient(colors: [Color(red: 1.0, green: 0.88, blue: 0.90), .clear],
                           center: .topLeading, startRadius: 0, endRadius: 420)
            RadialGradient(colors: [Color(red: 0.82, green: 0.97, blue: 0.93), .clear],
                           center: .topTrailing, startRadius: 0, endRadius: 440)
            LinearGradient(colors: [.clear, .white], startPoint: .center, endPoint: .bottom)
        }
        .ignoresSafeArea()
    }
}

private struct PillButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 22, weight: .medium))
            .foregroundStyle(.white)
            .frame(width: 300, height: 64)
            .background(
                LinearGradient(colors: [teal, deepTeal], startPoint: .topLeading, endPoint: .bottomTrailing),
                in: Capsule()
            )
            .shadow(color: deepTeal.opacity(0.35), radius: 12, y: 6)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .brightness(configuration.isPressed ? -0.05 : 0)
            .contentShape(Capsule())
    }
}

private struct LinkButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15))
            .foregroundStyle(Color.secondary.opacity(configuration.isPressed ? 0.6 : 1))
            .contentShape(Rectangle())
    }
}
