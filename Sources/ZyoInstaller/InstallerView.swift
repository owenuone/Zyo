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
                Mascot(face: face)
                titles.padding(.top, 22)
                content.padding(.top, 26)
            }
            // 各页内容高度不同，整体居中；换页时平滑移动
            .animation(.easeInOut(duration: 0.25), value: model.phase)
        }
        .frame(width: 600, height: 500)
        .preferredColorScheme(.light)
    }

    /// 吉祥物表情随状态变化
    private var face: Mascot.Face {
        switch model.phase {
        case .ready: .happy
        case .installing, .awaitingApproval, .uninstalling, .failed: .thinking
        case .installed(let enabled): enabled ? .excited : .happy
        case .uninstalled: .sleeping
        }
    }

    private var titles: some View {
        let (title, subtitle): (String, String?) = switch model.phase {
        case .ready: ("字游输入法", "边打字边翻译的 macOS 输入法 · 完全离线")
        case .installing, .awaitingApproval: ("正在安装", "请稍候，不要关闭这个窗口")
        case .uninstalling: ("正在卸载", "请稍候")
        case .installed(let enabled): ("安装完成", enabled ? nil : "还差最后一步")
        case .uninstalled: ("字游已卸载", "词库和输入习惯保留在本机，重新安装后接着用")
        case .failed: ("没有完成", "可以重试一次")
        }
        return VStack(spacing: 8) {
            Text(title).font(.system(size: 28, weight: .semibold)).foregroundStyle(ink)
            if let subtitle {
                Text(subtitle).font(.system(size: 14)).foregroundStyle(ink.opacity(0.6))
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch model.phase {
        case .ready:
            VStack(spacing: 0) {
                VersionTag(text: model.versionText)
                Button(model.installTitle) { Task { await model.install() } }
                    .buttonStyle(PillButtonStyle())
                    .keyboardShortcut(.defaultAction)
                    .padding(.top, 22)
                if model.installedVersion != nil {
                    Button("卸载字游") { Task { await model.uninstall() } }
                        .buttonStyle(LinkButtonStyle())
                        .padding(.top, 16)
                }
            }
        case .installing(let step):
            VStack(spacing: 18) {
                StepsView(current: step)
                Text(step == .deploy ? "正在编译词库" : "")
                    .font(.system(size: 13)).foregroundStyle(ink.opacity(0.5))
            }
        case .awaitingApproval:
            VStack(spacing: 18) {
                StepsView(current: .enable)
                Notice(
                    symbol: "hand.tap.fill", tint: deepTeal,
                    title: "请在系统设置弹出的窗口中点「允许」",
                    detail: "允许后字游会自动启用，无需注销"
                )
                Button("跳过，稍后手动添加") { model.skipApproval() }
                    .buttonStyle(LinkButtonStyle())
            }
        case .uninstalling:
            ProgressView().controlSize(.regular)
        case .installed(let enabled):
            VStack(spacing: 0) {
                if !enabled {
                    Notice(
                        symbol: "exclamationmark.circle.fill", tint: .orange,
                        title: "注销并重新登录",
                        detail: "然后在「系统设置 → 键盘 → 输入法」中添加字游"
                    )
                    .padding(.bottom, 22)
                }
                doneButton
            }
        case .uninstalled:
            doneButton
        case .failed(let message):
            VStack(spacing: 22) {
                Notice(symbol: "xmark.octagon.fill", tint: .red, title: "出错了", detail: message)
                Button("重试") { model.phase = .ready }
                    .buttonStyle(PillButtonStyle())
            }
        }
    }

    private var doneButton: some View {
        Button("完成") { NSApp.terminate(nil) }
            .buttonStyle(PillButtonStyle())
            .keyboardShortcut(.defaultAction)
    }
}

/// 版本号小标签，如「0.1.3 → 0.1.4」
private struct VersionTag: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .medium).monospacedDigit())
            .foregroundStyle(deepTeal)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(teal.opacity(0.15), in: Capsule())
    }
}

/// 安装 → 编译词库 → 启用，已完成的打勾，当前步骤转圈
private struct StepsView: View {
    let current: InstallerModel.Step

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(InstallerModel.Step.allCases, id: \.self) { step in
                if step != .copy {
                    Capsule()
                        .fill(step.rawValue <= current.rawValue ? deepTeal : ink.opacity(0.12))
                        .frame(width: 56, height: 2)
                        .padding(.top, 13)
                }
                VStack(spacing: 8) {
                    StepDot(step: step, current: current)
                    Text(step.title)
                        .font(.system(size: 13, weight: step == current ? .semibold : .regular))
                        .foregroundStyle(step.rawValue <= current.rawValue ? ink : ink.opacity(0.4))
                }
                .frame(width: 72)
            }
        }
    }
}

private struct StepDot: View {
    let step: InstallerModel.Step
    let current: InstallerModel.Step
    @State private var spinning = false

    var body: some View {
        ZStack {
            if step.rawValue < current.rawValue {
                Circle().fill(deepTeal)
                Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)).foregroundStyle(.white)
            } else if step == current {
                Circle().fill(teal.opacity(0.15))
                Circle()
                    .trim(from: 0, to: 0.7)
                    .stroke(deepTeal, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .rotationEffect(.degrees(spinning ? 360 : 0))
                    .animation(.linear(duration: 1).repeatForever(autoreverses: false), value: spinning)
                    .onAppear { spinning = true }
                Text("\(step.rawValue + 1)").font(.system(size: 12, weight: .semibold)).foregroundStyle(deepTeal)
            } else {
                Circle().strokeBorder(ink.opacity(0.15), lineWidth: 1.5)
                Text("\(step.rawValue + 1)").font(.system(size: 12, weight: .medium)).foregroundStyle(ink.opacity(0.35))
            }
        }
        .frame(width: 28, height: 28)
    }
}

/// 需要用户留意的提示：等待允许、还差一步、出错
private struct Notice: View {
    let symbol: String
    let tint: Color
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 20))
                .foregroundStyle(tint)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(ink)
                Text(detail)
                    .font(.system(size: 13))
                    .foregroundStyle(ink.opacity(0.7))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .frame(width: 400)
        .background(tint.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(tint.opacity(0.25)))
    }
}

private struct Mascot: View {
    enum Face: String {
        case happy, thinking, sleeping, excited
    }

    let face: Face
    @State private var floating = false

    var body: some View {
        Group {
            if let url = Bundle.main.url(forResource: "face-\(face.rawValue)", withExtension: "png"),
               let image = NSImage(contentsOf: url) {
                Image(nsImage: image).resizable().interpolation(.high)
            } else {
                Image(nsImage: NSApp.applicationIconImage).resizable()
            }
        }
        .frame(width: 140, height: 140)
        .shadow(color: deepTeal.opacity(0.18), radius: 16, y: 10)
        .offset(y: floating ? -4 : 4)
        .animation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true), value: floating)
        .onAppear { floating = true }
        .background(Sparkles())
    }
}

private struct Sparkles: View {
    private let items: [(x: CGFloat, y: CGFloat, size: CGFloat, color: Color)] = [
        (-140, -20, 12, Color(red: 0.98, green: 0.75, blue: 0.82)),
        (-115, 60, 16, Color(red: 0.80, green: 0.73, blue: 0.98)),
        (130, -50, 11, Color(red: 0.55, green: 0.90, blue: 0.80)),
        (150, 20, 13, Color(red: 0.98, green: 0.80, blue: 0.62)),
        (110, 70, 18, Color(red: 0.98, green: 0.82, blue: 0.66)),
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
            .font(.system(size: 18, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 240, height: 50)
            .background(
                LinearGradient(colors: [teal, deepTeal], startPoint: .topLeading, endPoint: .bottomTrailing),
                in: Capsule()
            )
            .shadow(color: deepTeal.opacity(0.3), radius: 10, y: 5)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .brightness(configuration.isPressed ? -0.05 : 0)
            .contentShape(Capsule())
    }
}

private struct LinkButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14))
            .foregroundStyle(ink.opacity(configuration.isPressed ? 0.35 : 0.55))
            .contentShape(Rectangle())
    }
}
