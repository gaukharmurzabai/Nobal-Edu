import SwiftUI

struct ProfileAboutView: View {
    private let stats: [(value: String, label: String)] = [
        ("1000+", "студентов поступили"),
        ("50+", "стран-партнёров"),
        ("98%", "удовлетворённость"),
        ("24/7", "поддержка абитуриентов"),
    ]

    private let values: [(icon: String, title: String, subtitle: String)] = [
        ("eye.fill", "Прозрачность", "Честные сроки и понятные шаги поступления."),
        ("heart.fill", "Поддержка", "Кураторы рядом на каждом этапе."),
        ("star.fill", "Экспертиза", "Опытные консультанты и проверенные вузы."),
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                brandHeader
                statsGrid
                valuesSection
                partnersRow
                footerLinks
            }
            .padding(.horizontal, ProfileLayout.horizontalPadding)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .background(DS.ColorToken.fieldBG.ignoresSafeArea())
        .navigationTitle("О нас")
        .navigationBarTitleDisplayMode(.inline)
        .navigationIconOnlyBack()
    }

    private var brandHeader: some View {
        VStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(DS.ColorToken.primaryBlue)
                .frame(width: 72, height: 72)
                .overlay {
                    Image(systemName: "graduationcap.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(.white)
                }

            Text("О Nobal Education")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(DS.ColorToken.textPrimary)

            Text("Платформа для поступления за рубеж: от выбора вуза до подачи документов и сопровождения.")
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(DS.ColorToken.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    private var statsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            ForEach(stats, id: \.label) { stat in
                VStack(spacing: 6) {
                    Text(stat.value)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(DS.ColorToken.primaryBlue)
                    Text(stat.label)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundStyle(DS.ColorToken.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .profileCardSurface(cornerRadius: 14)
            }
        }
    }

    private var valuesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Наши ценности")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(DS.ColorToken.textPrimary)

            VStack(spacing: 0) {
                ForEach(values, id: \.title) { item in
                    HStack(alignment: .top, spacing: 14) {
                        Image(systemName: item.icon)
                            .font(.system(size: 20))
                            .foregroundStyle(DS.ColorToken.primaryBlue)
                            .frame(width: 28)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.title)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(DS.ColorToken.textPrimary)
                            Text(item.subtitle)
                                .font(.system(size: 13, weight: .regular))
                                .foregroundStyle(DS.ColorToken.textSecondary)
                        }
                        Spacer()
                    }
                    .padding(16)
                    if item.title != values.last?.title {
                        ProfileMenuDivider()
                    }
                }
            }
            .profileCardSurface()
        }
    }

    private var partnersRow: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Партнёры")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(DS.ColorToken.textSecondary)

            HStack(spacing: 16) {
                ForEach(["Harvard", "MIT", "Oxford", "Stanford"], id: \.self) { name in
                    Text(String(name.prefix(3)).uppercased())
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(DS.ColorToken.textSecondary.opacity(0.6))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(DS.ColorToken.cardBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(DS.ColorToken.cardStroke, lineWidth: 1)
                        )
                }
            }
        }
    }

    private var footerLinks: some View {
        VStack(spacing: 10) {
            Text(ProfileAppInfo.versionLine)
                .font(.system(size: 12, weight: .regular))
                .foregroundStyle(DS.ColorToken.textSecondary)

            HStack(spacing: 20) {
                Button("Политика конфиденциальности") {}
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(DS.ColorToken.primaryBlue)
                Button("Условия использования") {}
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(DS.ColorToken.primaryBlue)
            }
            .buttonStyle(.plain)

            Text(ProfileAppInfo.copyrightLine)
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(DS.ColorToken.textSecondary.opacity(0.8))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 8)
    }
}
