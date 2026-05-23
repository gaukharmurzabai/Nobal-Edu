import SwiftUI

// MARK: - Search

struct NavigatorSearchBar: View {
    @Binding var text: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(DS.ColorToken.textSecondary)
            TextField("Поиск вузов...", text: $text)
                .font(.system(size: 16))
                .foregroundStyle(DS.ColorToken.textPrimary)
        }
        .padding(.horizontal, 16)
        .frame(height: 50)
        .background(NavigatorTheme.chipBackground)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - Filter chips

struct NavigatorFilterChips: View {
    @Binding var selection: UniversityCatalogFilter

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(UniversityCatalogFilter.allCases) { filter in
                    chip(for: filter)
                }
            }
        }
    }

    private func chip(for filter: UniversityCatalogFilter) -> some View {
        let selected = selection == filter
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                selection = filter
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: filter.icon)
                    .font(.system(size: 13, weight: .semibold))
                Text(filter.title)
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundStyle(selected ? DS.ColorToken.primaryBlue : DS.ColorToken.textPrimary.opacity(0.75))
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .background(selected ? DS.ColorToken.primaryBlue.opacity(0.12) : NavigatorTheme.chipBackground)
            .overlay {
                if selected {
                    Capsule()
                        .stroke(DS.ColorToken.primaryBlue.opacity(0.35), lineWidth: 1)
                }
            }
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Progress bars

struct NavigatorProgressBar: View {
    let value: Int
    var color: Color = DS.ColorToken.primaryBlue
    var height: CGFloat = 6

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(NavigatorTheme.chipBackground)
                Capsule()
                    .fill(color)
                    .frame(width: max(0, geo.size.width * CGFloat(min(value, 100)) / 100))
            }
        }
        .frame(height: height)
    }
}

struct NavigatorDualMetrics: View {
    let leftTitle: String
    let leftValue: Int
    let rightTitle: String
    let rightValue: Int

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            metricColumn(title: leftTitle, value: leftValue, color: DS.ColorToken.primaryBlue)
            metricColumn(title: rightTitle, value: rightValue, color: NavigatorTheme.successGreen)
        }
    }

    private func metricColumn(title: String, value: Int, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.system(size: 12))
                    .foregroundStyle(DS.ColorToken.textSecondary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 4)
                Text("\(value)%")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(color)
            }
            NavigatorProgressBar(value: value, color: color, height: 5)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct NavigatorStatBox: View {
    let title: String
    let value: Int
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(DS.ColorToken.textSecondary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 2)
                Text("\(value)%")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(color)
            }
            NavigatorProgressBar(value: value, color: color, height: 5)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(NavigatorTheme.cardSurface)
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(NavigatorTheme.cardBorder, lineWidth: 1)
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - Hero controls

/// Hero үстіндегі icon (blur). Кәдімгі экрандарға `InlineNavBackButton` қолданыңыз.
struct NavigatorHeroIconButton: View {
    let icon: String
    var style: Style = .frosted
    let action: () -> Void

    enum Style {
        /// Frosted glass — университет cover (скриншот).
        case frosted
        /// Ақ icon — қараңғы/көк cover (консультант).
        case frostedLightIcon
    }

    var body: some View {
        HeroGlassIconButton(
            icon: icon,
            iconColor: style == .frostedLightIcon ? .white : DS.ColorToken.textPrimary,
            photoOverlay: style == .frostedLightIcon,
            action: action
        )
    }
}

struct NavigatorRankBadge: View {
    let rank: Int
    var style: Style = .catalog

    enum Style {
        case catalog
        case detail
    }

    private var rankLabel: String {
        switch style {
        case .detail: return "ТОП №\(rank)"
        case .catalog: return rank <= 100 ? "Рейтинг №\(rank)" : "ТОП №\(rank)"
        }
    }

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: style == .detail ? "star.fill" : "trophy.fill")
                .font(.system(size: 11, weight: .bold))
            Text(rankLabel)
                .font(.system(size: 12, weight: .bold))
        }
        .foregroundStyle(style == .detail ? .white : DS.ColorToken.primaryBlue)
        .padding(.horizontal, 11)
        .padding(.vertical, 7)
        .background(style == .detail ? DS.ColorToken.primaryBlue : DS.ColorToken.primaryBlue.opacity(0.1))
        .clipShape(Capsule())
    }
}

struct NavigatorPrimaryCTA: View {
    let title: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(DS.ColorToken.primaryBlue)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
