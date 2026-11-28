import PhotosUI
import SwiftUI
import UIKit

struct RootView: View {
    @EnvironmentObject private var model: SettingsModel
    @Environment(\.colorScheme) private var colorScheme

    @State private var photoItem: PhotosPickerItem?
    @State private var typed = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Text(typed.isEmpty ? " " : typed)
                    .font(.system(size: 17))
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 28)
                    .padding(.bottom, 10)

                KeyboardPreviewView(
                    photo: model.usesCustomBackground ? model.backgroundImage : nil,
                    blurRadius: model.settings.blurRadius,
                    colorScheme: colorScheme,
                    onTextChanged: { typed = $0 }
                )
                .frame(height: 260)

                Divider()

                controls

                Spacer(minLength: 0)
            }
            .background(Color(uiColor: .systemBackground))
            .navigationTitle("IPA 键盘")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        openKeyboardSettings()
                    } label: {
                        Image(systemName: "keyboard")
                            .font(.system(size: 17, weight: .regular))
                    }
                }
            }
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

    private var controls: some View {
        VStack(spacing: 24) {
            HStack(spacing: 32) {
                PhotosPicker(selection: $photoItem, matching: .images, photoLibrary: .shared()) {
                    Image(systemName: "photo")
                        .font(.system(size: 20, weight: .regular))
                }

                Button {
                    model.copyBackgroundToPasteboard()
                } label: {
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 19, weight: .regular))
                }
                .disabled(!model.usesCustomBackground)

                Button {
                    model.removeBackgroundImage()
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 19, weight: .regular))
                }
                .disabled(!model.usesCustomBackground)

                Spacer(minLength: 0)

                Toggle(
                    "按键震动",
                    isOn: Binding(
                        get: { model.settings.hapticsEnabled },
                        set: { model.setHapticsEnabled($0) }
                    )
                )
                .labelsHidden()
                .toggleStyle(SwitchToggleStyle(tint: Color(uiColor: .systemGray)))
            }
            .buttonStyle(.plain)

            HStack(spacing: 16) {
                Slider(
                    value: Binding(
                        get: { model.settings.blurRadius },
                        set: { model.setBlurRadius($0) }
                    ),
                    in: 0...40
                )
                .tint(.primary)
                .disabled(!model.usesCustomBackground)

                Text("\(Int(model.settings.blurRadius.rounded()))")
                    .font(.system(size: 13).monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(width: 22, alignment: .trailing)
            }
        }
        .padding(.horizontal, 28)
        .padding(.top, 26)
        .foregroundStyle(.primary)
    }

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
