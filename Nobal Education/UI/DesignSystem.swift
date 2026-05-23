import SwiftUI
import UIKit

enum DS {
    enum ColorToken {
        // #0B77FE — Figma accent
        static let primaryBlue = Color(red: 11/255, green: 119/255, blue: 254/255)
        static let primaryBlueDark = Color(red: 0.02, green: 0.33, blue: 0.93)
        /// `nobal-edu-logo` asset ішіндегі фон көгі — splash/welcome үстінде градиентпен салыстырғанда «қорап» көрінбесін.
        static let splashLogoHarmonyBlue = Color(red: 0/255, green: 102/255, blue: 204/255)
        /// Адаптивті: `preferredColorScheme` + жүйелік темаға сәйкес өзгереді.
        static let surface = Color(uiColor: .systemBackground)
        static let groupedCanvas = Color(uiColor: .systemGroupedBackground)
        static let textPrimary = Color(uiColor: .label)
        static let textSecondary = Color(uiColor: .secondaryLabel)
        static let separator = Color(uiColor: .separator)
        static let fieldBG = Color(uiColor: .secondarySystemBackground)
        static let keypadFill = Color(uiColor: .tertiarySystemGroupedBackground)
        static let validationGreen = Color(red: 0.18, green: 0.78, blue: 0.44)
        static let successGreen = Color(red: 34 / 255, green: 197 / 255, blue: 94 / 255)
        static let urgentRed = Color(red: 239 / 255, green: 68 / 255, blue: 68 / 255)
        /// Карта / модал сияқты көтерілген беттер.
        static let elevatedSurface = Color(uiColor: .secondarySystemGroupedBackground)
        /// Карточкалар — light/dark адаптивті (`Color.white` орнына).
        static let cardBackground = Color(uiColor: .secondarySystemGroupedBackground)
        static let cardStroke = Color(uiColor: .separator)
        static let progressTrack = Color(uiColor: .systemFill)
        /// Hero overlay (university catalog / detail).
        static let heroScrim = Color.black.opacity(0.55)
        /// Мәтін primary кнопка / tab indicator үстінде.
        static let onPrimary = Color.white
    }

    enum Metrics {
        static let corner: CGFloat = 14
        static let fieldHeight: CGFloat = 52
        static let cardRadius: CGFloat = 20
        static let catalogImageHeight: CGFloat = 176
    }

    /// Карточка көлеңкесі — dark mode-та төменірек.
    static func cardShadowColor(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.black.opacity(0.35) : Color.black.opacity(0.06)
    }
}

extension View {
    /// Карточка/панель фоны (`Color.white` орнына).
    func elevatedCardBackground(cornerRadius: CGFloat = DS.Metrics.corner) -> some View {
        background(DS.ColorToken.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .frame(maxWidth: .infinity, minHeight: 52)
            .foregroundColor(.white)
            .background(DS.ColorToken.primaryBlue)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}

struct OutlineButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .frame(maxWidth: .infinity, minHeight: 52)
            .foregroundColor(DS.ColorToken.primaryBlue)
            .background(DS.ColorToken.surface)
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(DS.ColorToken.primaryBlue.opacity(0.4), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .opacity(configuration.isPressed ? 0.9 : 1)
    }
}

enum AuthFieldValidation {
    case none
    case valid
    case invalid
}

struct AuthField: View {
    let title: String
    @Binding var text: String
    var isSecure: Bool = false
    var validation: AuthFieldValidation = .none
    var rightIconSystemName: String? = nil
    var onRightIconTap: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 10) {
                if isSecure {
                    SecureField(
                        title,
                        text: $text,
                        prompt: Text(title).foregroundColor(DS.ColorToken.textSecondary)
                    )
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .foregroundColor(DS.ColorToken.textPrimary)
                    .tint(DS.ColorToken.primaryBlue)
                } else {
                    TextField(
                        title,
                        text: $text,
                        prompt: Text(title).foregroundColor(DS.ColorToken.textSecondary)
                    )
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(title.lowercased().contains("почта") || title.lowercased().contains("email") ? .emailAddress : .default)
                    .foregroundColor(DS.ColorToken.textPrimary)
                    .tint(DS.ColorToken.primaryBlue)
                }

                trailingAccessory
            }
            .padding(.horizontal, 2)
            .padding(.vertical, 10)

            Rectangle()
                .fill(DS.ColorToken.separator)
                .frame(height: 1)
        }
    }

    @ViewBuilder
    private var trailingAccessory: some View {
        HStack(spacing: 8) {
            if validation == .valid {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(DS.ColorToken.validationGreen)
                    .font(.system(size: 18))
            }
            if let rightIconSystemName {
                Button { onRightIconTap?() } label: {
                    Image(systemName: rightIconSystemName)
                        .foregroundColor(Color(uiColor: .tertiaryLabel))
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct TermsAgreementView: View {
    @Binding var agreed: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Button { agreed.toggle() } label: {
                Image(systemName: agreed ? "checkmark.square.fill" : "square")
                    .foregroundColor(agreed ? DS.ColorToken.primaryBlue : Color(uiColor: .tertiaryLabel))
                    .font(.system(size: 20, weight: .regular))
                    .padding(.top, 1)
            }
            .buttonStyle(.plain)

            (Text("Я прочитал(а) и понимаю ")
                + Text("Условия и положения").foregroundColor(DS.ColorToken.primaryBlue)
                + Text(" и ").foregroundColor(DS.ColorToken.textSecondary)
                + Text("Политику конфиденциальности").foregroundColor(DS.ColorToken.primaryBlue)
                + Text(" Nobal Education.").foregroundColor(DS.ColorToken.textSecondary))
            .font(.system(size: 12, weight: .regular))
            .foregroundColor(DS.ColorToken.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}
