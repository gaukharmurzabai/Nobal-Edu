import SwiftUI

/// Applies appearance from Profile → Settings (`profile.appearance`, `profile.autoThemeSwitch`).
struct AppThemeModifier: ViewModifier {
    /// Figma dark-first; жаңа орнату → тёмная.
    @AppStorage("profile.appearance") private var appearanceRaw = ProfileAppearance.dark.rawValue
    @AppStorage("profile.autoThemeSwitch") private var autoThemeSwitch = false
    @AppStorage("profile.highContrast") private var highContrast = false

    private var appearance: ProfileAppearance {
        ProfileAppearance(rawValue: appearanceRaw) ?? .dark
    }

    func body(content: Content) -> some View {
        content
            .preferredColorScheme(colorScheme)
            .environment(\.legibilityWeight, highContrast ? .bold : .regular)
    }

    /// «Автоматическое переключение» — жүйе түс схемасын қолдану (iOS сияқты).
    private var colorScheme: ColorScheme? {
        if autoThemeSwitch {
            return nil
        }
        switch appearance {
        case .light: return .light
        case .dark: return .dark
        case .system: return nil
        }
    }
}

extension View {
    func appTheme() -> some View {
        modifier(AppThemeModifier())
    }
}
