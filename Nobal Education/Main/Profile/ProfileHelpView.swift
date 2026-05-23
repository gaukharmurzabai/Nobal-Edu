import SwiftUI

struct ProfileHelpView: View {
    @EnvironmentObject private var mainDashboard: MainDashboardStore
    @State private var searchText = ""

    private let categoryMeta: [(icon: String, title: String)] = [
        ("graduationcap.fill", "Поступление"),
        ("doc.fill", "Документы"),
        ("wrench.and.screwdriver.fill", "Техподдержка"),
        ("creditcard.fill", "Оплата"),
    ]

    private var frequentQuestions: [String] {
        let fromAPI = mainDashboard.faqItems.prefix(3).map(\.question)
        if fromAPI.isEmpty {
            return [
                "Как подать документы онлайн?",
                "Сколько стоит консультация?",
                "Как связаться с куратором?",
            ]
        }
        return Array(fromAPI)
    }

    private func articleCount(for category: String) -> Int {
        let total = mainDashboard.faqItems.count
        if total > 0 {
            return max(1, total / max(1, categoryMeta.count))
        }
        switch category {
        case "Поступление": return 11
        case "Документы": return 8
        case "Техподдержка": return 15
        default: return 6
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                ProfileSearchBar(text: $searchText, placeholder: "Поиск статей...")

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(categoryMeta, id: \.title) { cat in
                        NavigationLink {
                            ProfileFAQView(initialCategory: cat.title)
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                Image(systemName: cat.icon)
                                    .font(.system(size: 22))
                                    .foregroundStyle(DS.ColorToken.primaryBlue)
                                Text(cat.title)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(DS.ColorToken.textPrimary)
                                Text("\(articleCount(for: cat.title)) статей")
                                    .font(.system(size: 12, weight: .regular))
                                    .foregroundStyle(DS.ColorToken.textSecondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16)
                            .profileCardSurface(cornerRadius: 14)
                            .contentShape(Rectangle())
                        }
                    }
                }

                Text("Частые вопросы")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(DS.ColorToken.textPrimary)

                ProfileMenuCard {
                    ForEach(frequentQuestions, id: \.self) { q in
                        NavigationLink {
                            ProfileFAQView(initialCategory: nil)
                        } label: {
                            ProfileMenuRow(icon: "questionmark.circle", title: q)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                        }
                        if q != frequentQuestions.last {
                            ProfileMenuDivider()
                        }
                    }
                }

                contactSection
            }
            .padding(.horizontal, ProfileLayout.horizontalPadding)
            .padding(.top, 8)
            .mainTabBottomPadding()
        }
        .scrollIndicators(.hidden)
        .background(DS.ColorToken.fieldBG.ignoresSafeArea())
        .navigationTitle("Помощь")
        .navigationBarTitleDisplayMode(.inline)
        .navigationIconOnlyBack()
    }

    private var contactSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Связаться с нами")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(DS.ColorToken.textPrimary)

            NavigationLink {
                ProfileSupportChatView()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "message.fill")
                    Text("Написать в чат")
                }
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(DS.ColorToken.primaryBlue)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .contentShape(Rectangle())
            }

            HStack(spacing: 12) {
                secondaryContactButton(icon: "envelope.fill", title: "Почта")
                secondaryContactButton(icon: "phone.fill", title: "Звонок")
            }
        }
        .padding(.top, 8)
    }

    private func secondaryContactButton(icon: String, title: String) -> some View {
        Button(action: {}) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                Text(title)
            }
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(DS.ColorToken.primaryBlue)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(DS.ColorToken.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(DS.ColorToken.primaryBlue.opacity(0.25), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
