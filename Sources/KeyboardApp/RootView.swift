import PhotosUI
import SwiftUI
import UIKit

struct RootView: View {
    @EnvironmentObject private var model: SettingsModel
    @Environment(\.colorScheme) private var colorScheme

    @State private var photoItem: PhotosPickerItem?
    @State private var demoText = ""
    @FocusState private var demoFocused: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    header
                    previewSection
                    demoCard
                    enableCard
                    appearanceCard
                    dictionaryCard
                    aboutCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 6)
                .padding(.bottom, 40)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("键盘")
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: photoItem) { _, newItem in
                guard let newItem else { return }
                Task {
                    guard
                        let data = try? await newItem.loadTransferable(type: Data.self),
                        let image = UIImage(data: data)
                    else { return }
                    await MainActor.run {
                        model.setBackgroundImage(image)
                    }
                }
            }
        }
    }

    // MARK: - Sections

    private var header: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.30, green: 0.38, blue: 0.66),
                            Color(red: 0.07, green: 0.08, blue: 0.12),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 62, height: 62)
                .overlay(
                    Image(systemName: "keyboard")
                        .font(.system(size: 27, weight: .regular))
                        .foregroundStyle(.white)
                )
            VStack(alignment: .leading, spacing: 4) {
                Text("IPA 键盘")
                    .font(.title2.weight(.bold))
                Text("原生布局 · 自定义背景 · 系统词典")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
    }

    private var previewSection: some View {
        VStack(spacing: 8) {
            HStack {
                Text("外观预览")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                if model.usesCustomBackground {
                    Text("高斯模糊 \(Int(model.settings.blurRadius.rounded()))")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(.horizontal, 18)

            KeyboardPreviewView(
                photo: model.usesCustomBackground ? model.backgroundImage : nil,
                blurRadius: model.settings.blurRadius,
                colorScheme: colorScheme
            )
            .frame(height: 260)
            .overlay(alignment: .top) {
                Rectangle().fill(Color.primary.opacity(0.06)).frame(height: 0.5)
            }
        }
        .padding(.horizontal, -18)
    }

    private var demoCard: some View {
        SettingsCard {
            SectionHeader("试一试")
            Text("启用键盘后，点按下方输入框即可看到它。")
                .font(.caption)
                .foregroundStyle(.secondary)
            ZStack(alignment: .topLeading) {
                if demoText.isEmpty {
                    Text("在这里输入…")
                        .foregroundStyle(.tertiary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 8)
                }
                TextEditor(text: $demoText)
                    .frame(height: 76)
                    .scrollContentBackground(.hidden)
                    .focused($demoFocused)
            }
            .padding(6)
            .background(Color(uiColor: .tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
    }

    private var enableCard: some View {
        SettingsCard {
            SectionHeader("启用键盘")
            StepRow(index: 1, text: "设置 › 通用 › 键盘 › 键盘 › 添加新键盘")
            StepRow(index: 2, text: "点按「键盘」，开启「允许完全访问」")
            StepRow(index: 3, text: "在输入框长按 🌐 即可切换到 IPA 键盘")
            Button {
                openKeyboardSettings()
            } label: {
                Label("打开键盘设置", systemImage: "gearshape")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .foregroundStyle(.white)
                    .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            }
            .buttonStyle(.plain)
            Text("「允许完全访问」只用于读取相册或剪贴板里的背景图；键盘不联网，也不收集任何输入内容。")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private var appearanceCard: some View {
        SettingsCard {
            SectionHeader("背景与模糊")
            shareStatusRow

            HStack(spacing: 12) {
                PhotosPicker(selection: $photoItem, matching: .images, photoLibrary: .shared()) {
                    Label(model.usesCustomBackground ? "更换照片" : "选择照片", systemImage: "photo.on.rectangle.angled")
                        .font(.subheadline.weight(.medium))
                }
                Spacer()
                if model.usesCustomBackground {
                    Button("恢复原生", role: .destructive) {
                        model.removeBackgroundImage()
                    }
                    .font(.subheadline)
                }
            }

            HStack(spacing: 10) {
                Text("高斯模糊")
                    .font(.subheadline)
                    .frame(width: 68, alignment: .leading)
                Slider(
                    value: Binding(
                        get: { model.settings.blurRadius },
                        set: { model.setBlurRadius($0) }
                    ),
                    in: 0...40
                )
                Text("\(Int(model.settings.blurRadius.rounded()))")
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(width: 24, alignment: .trailing)
            }

            Toggle(
                "按键震动",
                isOn: Binding(
                    get: { model.settings.hapticsEnabled },
                    set: { model.setHapticsEnabled($0) }
                )
            )
            .font(.subheadline)

            if !model.isShared {
                Divider()
                VStack(alignment: .leading, spacing: 8) {
                    Text("当前签名没有 App Group 共享。复制一张背景图，再在键盘里粘贴即可：")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Button {
                        model.copyBackgroundToPasteboard()
                    } label: {
                        Label("复制背景到剪贴板", systemImage: "doc.on.clipboard")
                            .font(.subheadline.weight(.medium))
                    }
                    .disabled(!model.usesCustomBackground)
                    Text("打开任意输入框 → 长按 🌐（无地球键时按住空格）→「键盘设置」→「粘贴」。高斯模糊在同一个面板里调整。")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }

            if let status = model.statusMessage {
                Text(status)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private var dictionaryCard: some View {
        SettingsCard {
            SectionHeader("词典 · UILexicon")
            Text("键盘通过 UILexicon 读取系统提供的补充词典：联系人姓名、文本替换快捷词，以及系统已知的个人词汇。候选栏按当前输入的字母前缀匹配这些词条，空格键会把快捷词展开为完整短语。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 8) {
                bullet("候选栏最多展示 3 条匹配词条，点按即插入。")
                bullet("在 设置 › 通用 › 键盘 › 文本替换 中添加的快捷词，输入后按空格自动展开。")
                bullet("UILexicon 由系统提供，内容随设备上的联系人与快捷词变化；键盘不下载也不上传任何词典。")
            }
        }
    }

    private var aboutCard: some View {
        SettingsCard {
            SectionHeader("关于")
            infoRow("版本", "1.0 (1)")
            infoRow("Bundle ID", "com.tipcyti.ipakeyboard")
            infoRow("安装方式", "未签名 IPA · 自签安装")
            Text("本作仅复刻 iOS 原生键盘的布局与配色，不包含 Apple 的任何资源文件。所有按键、图标由系统字体与 SF Symbols 绘制。")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Pieces

    private var shareStatusRow: some View {
        HStack(spacing: 7) {
            Circle()
                .fill(model.isShared ? Color.green : Color.orange)
                .frame(width: 7, height: 7)
            Text(model.isShared ? "App Group 已连接：设置会自动同步到键盘" : "App Group 未连接：请在键盘内设置")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func bullet(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Circle()
                .fill(Color.secondary.opacity(0.5))
                .frame(width: 4, height: 4)
                .padding(.top, 7)
            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline)
                .foregroundStyle(.primary)
        }
    }

    // MARK: - Helpers

    private func openKeyboardSettings() {
        if let url = URL(string: "App-prefs:root=General&path=Keyboard/KEYBOARDS") {
            UIApplication.shared.open(url, options: [:]) { success in
                if !success {
                    openAppSettings()
                }
            }
        } else {
            openAppSettings()
        }
    }

    private func openAppSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}

// MARK: - Building blocks

private struct SettingsCard<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color(uiColor: .secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 18, style: .continuous)
        )
    }
}

private struct SectionHeader: View {
    let title: String

    init(_ title: String) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.secondary)
    }
}

private struct StepRow: View {
    let index: Int
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(index)")
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 20, height: 20)
                .background(Color.accentColor, in: Circle())
            Text(text)
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }
}
