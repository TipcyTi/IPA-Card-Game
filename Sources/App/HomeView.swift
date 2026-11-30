import SwiftUI
import UIKit

// MARK: - Home

struct HomeView: View {
    @ObservedObject var session: GameSession

    var body: some View {
        ZStack {
            Ink.base.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer(minLength: 0)

                Emblem()
                    .frame(width: 150, height: 168)

                Spacer().frame(height: 42)

                Text("悠悠牌")
                    .font(Typo.display(44, weight: .ultraLight))
                    .foregroundStyle(Ink.text)
                    .tracking(12)

                Spacer().frame(height: 12)

                Text("Y O U Y O U")
                    .font(Typo.numeral(9, weight: .regular))
                    .foregroundStyle(Ink.faint)
                    .tracking(4)

                Spacer().frame(height: 70)

                Button {
                    session.startGame()
                } label: {
                    PrimaryButton(symbol: "play.fill", size: 22)
                }
                .buttonStyle(.plain)

                Spacer(minLength: 0)

                HStack {
                    Spacer()
                    Button {
                        session.showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                            .font(.system(size: 16, weight: .regular))
                            .foregroundStyle(Ink.dim)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
            }
        }
    }
}

// MARK: - Emblem

struct Emblem: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .stroke(Ink.faint, lineWidth: 0.9)
                .frame(width: 94, height: 130)
                .rotationEffect(.degrees(-10))
                .offset(x: -14, y: 2)

            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(Ink.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .stroke(Ink.strong, lineWidth: 0.9)
                )
                .frame(width: 94, height: 130)
                .rotationEffect(.degrees(7))
                .offset(x: 12, y: -2)

            VStack(spacing: 6) {
                Text("悠")
                    .font(.system(size: 34, weight: .ultraLight))
                    .foregroundStyle(Ink.text)
                Rectangle()
                    .fill(Ink.faint)
                    .frame(width: 22, height: 0.7)
                Text("I")
                    .font(Typo.numeral(8, weight: .medium))
                    .foregroundStyle(Ink.faint)
            }
            .rotationEffect(.degrees(7))
            .offset(x: 12, y: -2)
        }
        .frame(width: 140, height: 150)
    }
}

// MARK: - Settings

struct SettingsPanel: View {
    @ObservedObject var advisor: AIAdvisor
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Ink.deep.ignoresSafeArea()

            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 7) {
                    Circle()
                        .fill(advisor.online ? Ink.text : Ink.faint)
                        .frame(width: 5, height: 5)
                    Text("A I")
                        .font(Typo.numeral(9, weight: .medium))
                        .foregroundStyle(Ink.dim)
                        .tracking(3)
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Ink.dim)
                            .frame(width: 32, height: 32)
                    }
                    .buttonStyle(.plain)
                }

                field(label: "BASE URL", text: $advisor.settings.baseURL, secure: false, keyboard: .URL)
                field(label: "MODEL", text: $advisor.settings.model, secure: false, keyboard: .default)
                field(label: "API KEY", text: $advisor.settings.apiKey, secure: true, keyboard: .default)

                HStack(spacing: 10) {
                    Toggle(isOn: $advisor.settings.enabled) {
                        Text("在线对手")
                            .font(Typo.label(12, weight: .regular))
                            .foregroundStyle(Ink.dim)
                    }
                    .tint(Ink.text)

                    Spacer()
                }

                Spacer(minLength: 0)
            }
            .padding(22)
        }
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
        .preferredColorScheme(.dark)
    }

    private func field(label: String, text: Binding<String>, secure: Bool, keyboard: UIKeyboardType) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(Typo.numeral(8, weight: .medium))
                .foregroundStyle(Ink.faint)
                .tracking(1.6)

            Group {
                if secure {
                    SecureField("", text: text)
                } else {
                    TextField("", text: text)
                }
            }
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .keyboardType(keyboard)
            .font(Typo.numeral(13, weight: .regular))
            .foregroundStyle(Ink.text)
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Ink.base)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(Ink.line, lineWidth: 0.7)
            )
        }
    }
}

// MARK: - Root

struct RootView: View {
    @StateObject private var session = GameSession()
    private let demoMode = AppLaunch.demoMode

    var body: some View {
        ZStack {
            switch session.screen {
            case .home:
                HomeView(session: session)
            case .game:
                GameScreen(session: session)
            }
        }
        .sheet(isPresented: $session.showSettings) {
            SettingsPanel(advisor: session.advisor)
        }
        .onAppear {
            if !demoMode.isEmpty {
                session.loadDemo(demoMode)
                if demoMode == "settings" {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                        session.showSettings = true
                    }
                }
            }
        }
    }
}

enum AppLaunch {
    static var demoMode: String {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-demo"), arguments.count > index + 1 else {
            return ""
        }
        return arguments[index + 1]
    }

    static var selfTest: Bool {
        ProcessInfo.processInfo.arguments.contains("-selftest")
    }
}
