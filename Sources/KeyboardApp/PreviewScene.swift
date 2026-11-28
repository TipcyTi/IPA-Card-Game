import SwiftUI

/// Screenshot / review scene: a messages-like screen with the real keyboard
/// pinned to the bottom. Driven by `-previewKeyboard` launch arguments so CI can
/// capture light, dark and photo-background states deterministically.
struct PreviewScene: View {
    let options: LaunchOptions
    @State private var text = "Mic"

    private var photo: UIImage? {
        switch options.appearance {
        case .image, .darkImage:
            return SampleImage.make()
        case .native, .dark:
            return nil
        }
    }

    private var scheme: ColorScheme {
        switch options.appearance {
        case .dark, .darkImage:
            return .dark
        case .native, .image:
            return .light
        }
    }

    private var mockCandidates: [String] {
        options.showsMockCandidates ? ["Michael", "Michelle", "Mike"] : []
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Spacer(minLength: 0)
            bubble
                .padding(.horizontal, 16)
            composer
                .padding(.horizontal, 14)
                .padding(.top, 8)
                .padding(.bottom, 8)
            if options.showsSettingsPanel {
                SettingsPanelPreview(colorScheme: scheme)
                    .frame(height: 294)
            } else {
                KeyboardPreviewView(
                    photo: photo,
                    blurRadius: photo == nil ? 0 : 22,
                    colorScheme: scheme,
                    mockCandidates: mockCandidates,
                    onTextChanged: { text = $0 }
                )
                .frame(height: 294)
            }
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .preferredColorScheme(scheme)
        .ignoresSafeArea(edges: .bottom)
    }

    private var header: some View {
        HStack {
            Image(systemName: "chevron.left")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.tint)
            Spacer()
            VStack(spacing: 1) {
                Text("信息")
                    .font(.system(size: 17, weight: .semibold))
                Text("IPA 键盘")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "person.crop.circle")
                .font(.system(size: 22))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 10)
        .background(.bar)
    }

    private var bubble: some View {
        HStack {
            Text("试着输入几个字母，候选栏会显示系统词典里的匹配项。")
                .font(.system(size: 16))
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(
                    Color(uiColor: .secondarySystemBackground),
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                )
            Spacer(minLength: 40)
        }
    }

    private var composer: some View {
        HStack(spacing: 10) {
            HStack(spacing: 2) {
                Text(text.isEmpty ? " " : text)
                    .font(.system(size: 17))
                    .lineLimit(1)
                Rectangle()
                    .fill(Color.accentColor)
                    .frame(width: 2, height: 20)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                Color(uiColor: .secondarySystemBackground),
                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08))
            )

            Image(systemName: "arrow.up.circle.fill")
                .font(.system(size: 28))
                .foregroundStyle(.tint)
        }
    }
}
