import SwiftUI

enum BottomNavTab: Int, CaseIterable, Identifiable {
    case home
    case calendar
    case navigator
    case profile

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .home: "Главная"
        case .calendar: "Календарь"
        case .navigator: "Навигатор"
        case .profile: "Профиль"
        }
    }

    var systemImage: String {
        switch self {
        case .home: "house.fill"
        case .calendar: "calendar"
        case .navigator: "graduationcap.fill"
        case .profile: "person.fill"
        }
    }
}

struct BottomNavView: View {
    @Binding var selection: BottomNavTab
    /// Outer pill background (e.g. white chrome with shadow on the main shell).
    var chromeBackground: Color = DS.ColorToken.fieldBG

    private let barInset: CGFloat = 5
    private let slotHeight: CGFloat = 40
    private let inactiveIconOpacity = 0.42
    private let activeBackgroundOpacity = 0.86
    private let activeForegroundOpacity = 0.92

    var body: some View {
        HStack(spacing: 0) {
            ForEach(BottomNavTab.allCases) { tab in
                tabButton(tab)
            }
        }
        .padding(barInset)
        .background(chromeBackground)
        .clipShape(Capsule())
    }

    @ViewBuilder
    private func tabButton(_ tab: BottomNavTab) -> some View {
        let isSelected = selection == tab
        Button {
            selection = tab
        } label: {
            ZStack {
                if isSelected {
                    HStack(spacing: 4) {
                        Image(systemName: tab.systemImage)
                            .font(.system(size: 13, weight: .semibold))
                        Text(tab.title)
                            .font(.system(size: 11, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.55)
                            .frame(minWidth: 0)
                    }
                    .foregroundStyle(.white.opacity(activeForegroundOpacity))
                    .padding(.horizontal, 6)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(DS.ColorToken.primaryBlue.opacity(activeBackgroundOpacity))
                    .clipShape(Capsule())
                } else {
                    Image(systemName: tab.systemImage)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(DS.ColorToken.textPrimary.opacity(inactiveIconOpacity))
                }
            }
            .frame(maxWidth: .infinity, minHeight: slotHeight, maxHeight: slotHeight)
        }
        .buttonStyle(.plain)
    }
}

#Preview("BottomNav") {
    struct PreviewHost: View {
        @State private var tab = BottomNavTab.home

        var body: some View {
            VStack {
                Spacer()
                BottomNavView(selection: $tab)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
            }
            .background(Color(white: 0.92))
        }
    }
    return PreviewHost()
}
