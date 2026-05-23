import SwiftUI

// MARK: - Hero (сурет үстінде — blur, скриншоттағыдай)

/// Дөңгелек frosted glass батырма: университет detail, консультант hero.
struct HeroGlassIconButton: View {
    let icon: String
    var iconColor: Color = DS.ColorToken.textPrimary
    var photoOverlay: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(iconColor)
                .frame(width: 42, height: 42)
                .background { HeroGlassCircleBackground(photoOverlay: photoOverlay) }
                .shadow(color: .black.opacity(0.14), radius: 8, y: 2)
        }
        .buttonStyle(.plain)
    }
}

struct HeroGlassCircleBackground: View {
    /// Меньше белой заливки — цвет фото (hero) лучше просвечивает через blur.
    var photoOverlay: Bool = false

    var body: some View {
        Circle()
            .fill(.ultraThinMaterial)
            .overlay {
                Circle()
                    .fill(Color.white.opacity(photoOverlay ? 0.18 : 0.42))
            }
            .overlay {
                Circle()
                    .stroke(Color.white.opacity(photoOverlay ? 0.4 : 0.55), lineWidth: 0.5)
            }
    }
}

// MARK: - Back / close (blur)

/// «Назад» — frosted glass, барлық pushed экрандар.
struct NavGlassBackButton: View {
    @Environment(\.dismiss) private var dismiss
    var iconColor: Color = DS.ColorToken.textPrimary
    var action: (() -> Void)? = nil

    var body: some View {
        Button {
            if let action { action() } else { dismiss() }
        } label: {
            Image(systemName: "chevron.left")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(iconColor)
                .frame(width: 42, height: 42)
                .background { HeroGlassCircleBackground() }
                .shadow(color: .black.opacity(0.1), radius: 6, y: 2)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Назад")
    }
}

/// Жабу (xmark) — сол glass стиль.
struct NavGlassCloseButton: View {
    @Environment(\.dismiss) private var dismiss
    var iconColor: Color = DS.ColorToken.textPrimary
    var action: (() -> Void)? = nil

    var body: some View {
        Button {
            if let action { action() } else { dismiss() }
        } label: {
            Image(systemName: "xmark")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(iconColor)
                .frame(width: 42, height: 42)
                .background { HeroGlassCircleBackground() }
                .shadow(color: .black.opacity(0.1), radius: 6, y: 2)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Закрыть")
    }
}

/// Ескі атау — `navigationIconOnlyBack()` үшін.
typealias InlineNavBackButton = NavGlassBackButton

extension View {
    /// Жүйелік «Back» мәтінін жасырып, glass chevron (профиль, жаңалықтар, т.б.).
    func navigationIconOnlyBack() -> some View {
        navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    NavGlassBackButton()
                }
            }
    }
}
