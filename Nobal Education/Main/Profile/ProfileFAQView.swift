import SwiftUI

private struct FAQEntry: Identifiable {
    let id = UUID()
    let category: String
    let question: String
    let answer: String
}

struct ProfileFAQView: View {
    @EnvironmentObject private var mainDashboard: MainDashboardStore
    var initialCategory: String?

    @State private var searchText = ""
    @State private var selectedFilter = "Все"
    @State private var expandedIDs: Set<UUID> = []

    private let filters = ["Все", "Поступление", "Документы", "Приложение"]

    private var localEntries: [FAQEntry] {
        [
            .init(category: "Поступление", question: "Когда открывается приём документов?", answer: "Сроки зависят от университета. Обычно заявки принимают за 6–12 месяцев до семестра."),
            .init(category: "Поступление", question: "Нужен ли IELTS для поступления?", answer: "Для большинства программ на английском требуется IELTS или TOEFL. Уточните требования вуза."),
            .init(category: "Документы", question: "Какие форматы файлов поддерживаются?", answer: "PDF, JPG и PNG до 10 МБ на один файл."),
            .init(category: "Документы", question: "Как получить статус «Проверено»?", answer: "После загрузки документ проходит модерацию в течение 1–3 рабочих дней."),
            .init(category: "Приложение", question: "Как включить Face ID?", answer: "Откройте Профиль → Конфиденциальность → Face ID / Touch ID."),
        ]
    }

    private var entries: [FAQEntry] {
        if mainDashboard.faqItems.isEmpty {
            return localEntries
        }
        return mainDashboard.faqItems.map {
            FAQEntry(category: "Поступление", question: $0.question, answer: $0.answer)
        }
    }

    private var filtered: [FAQEntry] {
        var list = entries
        if selectedFilter != "Все" {
            list = list.filter { $0.category == selectedFilter }
        }
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !q.isEmpty {
            list = list.filter {
                $0.question.lowercased().contains(q) || $0.answer.lowercased().contains(q)
            }
        }
        return list
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ProfileSearchBar(text: $searchText, placeholder: "Поиск по вопросам...")

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(filters, id: \.self) { filter in
                            ProfileFilterChip(title: filter, isSelected: selectedFilter == filter) {
                                selectedFilter = filter
                            }
                        }
                    }
                }

                ForEach(groupedKeys, id: \.self) { category in
                    Text(category)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(DS.ColorToken.textSecondary)
                        .padding(.top, 4)

                    VStack(spacing: 0) {
                        ForEach(grouped[category] ?? []) { entry in
                            faqRow(entry)
                            if entry.id != grouped[category]?.last?.id {
                                ProfileMenuDivider()
                            }
                        }
                    }
                    .profileCardSurface()
                }

                ctaCard
            }
            .padding(.horizontal, ProfileLayout.horizontalPadding)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .background(DS.ColorToken.fieldBG.ignoresSafeArea())
        .navigationTitle("Часто задаваемые вопросы")
        .navigationBarTitleDisplayMode(.inline)
        .navigationIconOnlyBack()
        .onAppear {
            if let initialCategory, filters.contains(initialCategory) {
                selectedFilter = initialCategory
            }
        }
    }

    private var grouped: [String: [FAQEntry]] {
        Dictionary(grouping: filtered, by: \.category)
    }

    private var groupedKeys: [String] {
        Array(grouped.keys).sorted()
    }

    private func faqRow(_ entry: FAQEntry) -> some View {
        let expanded = expandedIDs.contains(entry.id)
        return Button {
            if expanded { expandedIDs.remove(entry.id) } else { expandedIDs.insert(entry.id) }
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    Text(entry.question)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(DS.ColorToken.textPrimary)
                        .multilineTextAlignment(.leading)
                    Spacer()
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(DS.ColorToken.textSecondary)
                }
                if expanded {
                    Text(entry.answer)
                        .font(.system(size: 14, weight: .regular))
                        .foregroundStyle(DS.ColorToken.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 10)
                }
            }
            .padding(16)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var ctaCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Не нашли ответ?")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
            Text("Напишите в поддержку — ответим в течение часа.")
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(.white.opacity(0.9))

            NavigationLink {
                ProfileSupportChatView()
            } label: {
                Text("Написать нам")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(DS.ColorToken.primaryBlue)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .contentShape(Rectangle())
            }
        }
        .padding(20)
        .background(DS.ColorToken.primaryBlue)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .padding(.top, 8)
    }
}
