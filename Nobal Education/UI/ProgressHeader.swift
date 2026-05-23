import SwiftUI

struct ProgressHeader: View {
    let step: Int
    let totalSteps: Int
    var onBack: (() -> Void)?

    private var progress: CGFloat {
        guard totalSteps > 0 else { return 0 }
        return CGFloat(step) / CGFloat(totalSteps)
    }

    private var stepLabel: String {
        "Шаг \(step)/\(totalSteps)"
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                if let onBack {
                    NavGlassBackButton(action: onBack)
                } else {
                    Color.clear.frame(width: 42, height: 42)
                }

                Spacer()

                Text(stepLabel)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.black.opacity(0.5))
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.black.opacity(0.08))
                        .frame(height: 4)

                    Capsule()
                        .fill(DS.ColorToken.primaryBlue)
                        .frame(width: geo.size.width * min(max(progress, 0), 1), height: 4)
                }
            }
            .frame(height: 4)
            .padding(.horizontal, 20)
            .padding(.bottom, 4)
        }
    }
}

/// Back + optional title (login, forgot password, unlock).
struct AuthNavHeader: View {
    var title: String? = nil
    var onBack: (() -> Void)?

    var body: some View {
        HStack(spacing: 12) {
            if let onBack {
                NavGlassBackButton(action: onBack)
            } else {
                Color.clear.frame(width: 42, height: 42)
            }

            Spacer()

            if let title {
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.black.opacity(0.5))
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 8)
    }
}

#Preview {
    VStack {
        ProgressHeader(step: 1, totalSteps: 4, onBack: {})
        AuthNavHeader(title: "Восстановление", onBack: {})
    }
}
