import SwiftUI

// MARK: - Layout

enum ProfileLayout {
    static let horizontalPadding: CGFloat = 20
    static let cardRadius: CGFloat = 16
    static let bottomScrollPadding: CGFloat = 120
}

extension View {
    /// Адаптивті карточка (dark mode: `Color.white` + `.label` → оқылмайды).
    func profileCardSurface(cornerRadius: CGFloat = ProfileLayout.cardRadius) -> some View {
        background(DS.ColorToken.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(DS.ColorToken.cardStroke, lineWidth: 1)
            )
    }
}

// MARK: - Menu card

struct ProfileMenuCard<Content: View>: View {
    @ViewBuilder private var content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            content
        }
        .background(DS.ColorToken.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: ProfileLayout.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: ProfileLayout.cardRadius, style: .continuous)
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
        )
    }
}

struct ProfileMenuDivider: View {
    var body: some View {
        Rectangle()
            .fill(Color.black.opacity(0.08))
            .frame(height: 1)
            .padding(.leading, 52)
    }
}

struct ProfileMenuRow: View {
    let icon: String
    let title: String
    var subtitle: String? = nil
    var iconColor: Color = DS.ColorToken.textPrimary.opacity(0.45)

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(iconColor)
                .frame(width: 24, alignment: .center)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 16, weight: .regular))
                    .foregroundStyle(DS.ColorToken.textPrimary)

                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(DS.ColorToken.textSecondary)
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color.black.opacity(0.22))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, subtitle == nil ? 16 : 14)
        .contentShape(Rectangle())
    }
}

/// Кнопка меню — сенімді басу аймағы (ScrollView ішінде NavigationLink+plain жиі істемейді).
struct ProfileMenuButton: View {
    let icon: String
    let title: String
    var subtitle: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ProfileMenuRow(icon: icon, title: title, subtitle: subtitle)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.plain)
    }
}

struct ProfileMenuLink<Destination: View>: View {
    let icon: String
    let title: String
    var subtitle: String? = nil
    @ViewBuilder let destination: () -> Destination

    var body: some View {
        NavigationLink {
            destination()
        } label: {
            ProfileMenuRow(icon: icon, title: title, subtitle: subtitle)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
        }
    }
}

// MARK: - Section title

struct ProfileSectionTitle: View {
    let title: String

    var body: some View {
        Text(title.uppercased())
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(DS.ColorToken.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)
    }
}

// MARK: - Search

struct ProfileSearchBar: View {
    @Binding var text: String
    var placeholder: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(DS.ColorToken.textSecondary)

            TextField(
                "",
                text: $text,
                prompt: Text(placeholder).foregroundStyle(DS.ColorToken.textSecondary)
            )
            .font(.system(size: 16, weight: .regular))
            .foregroundStyle(DS.ColorToken.textPrimary)
            .tint(DS.ColorToken.primaryBlue)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(DS.ColorToken.fieldBG)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
        )
    }
}

// MARK: - Toggle row

struct ProfileToggleRow: View {
    let icon: String
    let title: String
    @Binding var isOn: Bool
    var iconTint: Color = DS.ColorToken.primaryBlue

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(iconTint)
                .frame(width: 28, alignment: .center)

            Text(title)
                .font(.system(size: 16, weight: .regular))
                .foregroundStyle(DS.ColorToken.textPrimary)

            Spacer()

            Toggle("", isOn: $isOn)
                .labelsHidden()
                .tint(DS.ColorToken.primaryBlue)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }
}

// MARK: - Info row (form)

struct ProfileFormRow: View {
    let label: String
    let value: String
    var showsChevron: Bool = true

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(label)
                    .font(.system(size: 12, weight: .regular))
                    .foregroundStyle(DS.ColorToken.textSecondary)
                Text(value)
                    .font(.system(size: 16, weight: .regular))
                    .foregroundStyle(DS.ColorToken.textPrimary)
            }
            Spacer()
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Color.black.opacity(0.22))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }
}

struct ProfileFormCard<Content: View>: View {
    let title: String
    @ViewBuilder private var content: Content

    init(title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(DS.ColorToken.textSecondary)
                .padding(.horizontal, 4)

            VStack(spacing: 0) {
                content
            }
            .background(DS.ColorToken.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: ProfileLayout.cardRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: ProfileLayout.cardRadius, style: .continuous)
                    .stroke(Color.black.opacity(0.06), lineWidth: 1)
            )
        }
    }
}

struct ProfileFormDivider: View {
    var body: some View {
        Rectangle()
            .fill(Color.black.opacity(0.08))
            .frame(height: 1)
            .padding(.leading, 16)
    }
}

// MARK: - Primary footer button

struct ProfileStickyButton: View {
    let title: String
    var isLoading: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Group {
                if isLoading {
                    ProgressView()
                        .tint(.white)
                } else {
                    Text(title)
                }
            }
            .font(.system(size: 16, weight: .semibold))
            .frame(maxWidth: .infinity, minHeight: 52)
            .foregroundStyle(.white)
            .background(DS.ColorToken.primaryBlue)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(isLoading)
        .opacity(isLoading ? 0.85 : 1)
    }
}

// MARK: - Filter chip

struct ProfileFilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? .white : DS.ColorToken.textPrimary)
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .background(isSelected ? DS.ColorToken.primaryBlue : DS.ColorToken.cardBackground)
                .clipShape(Capsule())
                .overlay(
                    Capsule()
                        .stroke(isSelected ? Color.clear : Color.black.opacity(0.1), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - App version

enum ProfileAppInfo {
    static var marketingVersion: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "2.4.0"
    }

    static var buildNumber: String {
        (Bundle.main.infoDictionary?["CFBundleVersion"] as? String) ?? "1"
    }

    static var versionLine: String {
        "Version \(marketingVersion) (Premium)"
    }

    static var copyrightLine: String {
        "Nobal Education v\(marketingVersion) © 2024 EduAdmission Inc."
    }
}
