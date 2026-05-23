import SwiftUI

struct ConsultantProfileView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var auth: AuthStore
    @StateObject private var bookingStore = ConsultantBookingStore()

    let consultant: Consultant

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                heroHeader
                contentCard
            }
        }
        .scrollIndicators(.hidden)
        .background(DS.ColorToken.surface)
        .preferredColorScheme(.light)
        .navigationBarHidden(true)
        .overlay(alignment: .top) { topBar }
        .task {
            guard let token = auth.tokens?.accessToken else { return }
            await bookingStore.load(accessToken: token)
        }
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack {
            NavigatorHeroIconButton(icon: "chevron.left", style: .frostedLightIcon) { dismiss() }
            Spacer()
            HeroGlassIconButton(icon: "square.and.arrow.up", iconColor: .white, action: {})
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    // MARK: - Hero

    private var heroHeader: some View {
        ZStack(alignment: .bottomLeading) {
            ConsultantPortrait(consultant: consultant, contentMode: .fill)
                .frame(height: 340)
                .frame(maxWidth: .infinity)
                .clipped()

            LinearGradient(
                colors: [Color.clear, Color.black.opacity(0.55)],
                startPoint: .center,
                endPoint: .bottom
            )
            .frame(height: 340)

            HStack(spacing: 8) {
                HStack(spacing: 4) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color.orange)
                    Text(String(format: "%.1f", consultant.rating))
                        .font(.system(size: 14, weight: .semibold))
                    Text("(\(consultant.reviewCount) отзывов)")
                        .font(.system(size: 13, weight: .regular))
                        .foregroundStyle(DS.ColorToken.textSecondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(DS.ColorToken.cardBackground)
                .clipShape(Capsule())

                Text(consultant.levelTag)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(DS.ColorToken.primaryBlue)
                    .clipShape(Capsule())
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
    }

    // MARK: - Content

    private var contentCard: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 6) {
                Text(consultant.name)
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(DS.ColorToken.textPrimary)
                Text(consultant.title)
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(DS.ColorToken.textSecondary)
            }

            actionButtons

            Text(bookingStore.nextSlotLabel ?? consultant.nextSlotLabel)
                .font(.system(size: 13, weight: .regular))
                .foregroundStyle(DS.ColorToken.textSecondary)
                .frame(maxWidth: .infinity, alignment: .center)

            biographySection
            skillsSection
            statsSection
        }
        .padding(.horizontal, 20)
        .padding(.top, 22)
        .padding(.bottom, 40)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(DS.ColorToken.cardBackground)
                .offset(y: -16)
        )
    }

    private var actionButtons: some View {
        HStack(spacing: 12) {
            NavigationLink {
                ConsultantChatView(consultant: consultant)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "message")
                        .font(.system(size: 16, weight: .medium))
                    Text("Написать")
                }
            }
            .buttonStyle(OutlineButtonStyle())

            NavigationLink {
                ConsultantBookingView(consultant: consultant)
            } label: {
                Text("Записаться")
            }
            .buttonStyle(PrimaryButtonStyle())
        }
    }

    private var biographySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Биография")
                .font(.system(size: 17, weight: .semibold))
            Text(consultant.biography)
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(DS.ColorToken.textPrimary.opacity(0.88))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var skillsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Навыки и экспертиза")
                .font(.system(size: 17, weight: .semibold))

            VStack(spacing: 0) {
                ForEach(Array(consultant.skills.enumerated()), id: \.element.id) { index, skill in
                    HStack(spacing: 14) {
                        Image(systemName: skill.icon)
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(DS.ColorToken.primaryBlue)
                            .frame(width: 36, height: 36)
                            .background(DS.ColorToken.primaryBlue.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                        Text(skill.title)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(DS.ColorToken.textPrimary)

                        Spacer()
                    }
                    .padding(.vertical, 14)

                    if index < consultant.skills.count - 1 {
                        Divider()
                    }
                }
            }
        }
    }

    private var statsSection: some View {
        HStack(spacing: 0) {
            statBlock(title: "ПРИНЯТО В ВУЗЫ", value: consultant.admittedLabel)
            Rectangle()
                .fill(DS.ColorToken.separator)
                .frame(width: 1, height: 44)
            statBlock(title: "ГРАНТЫ", value: consultant.grantsLabel)
        }
        .padding(.vertical, 18)
        .frame(maxWidth: .infinity)
        .background(DS.ColorToken.fieldBG)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func statBlock(title: String, value: String) -> some View {
        VStack(spacing: 6) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(DS.ColorToken.textSecondary)
                .multilineTextAlignment(.center)
            Text(value)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(DS.ColorToken.primaryBlue)
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    NavigationStack {
        ConsultantProfileView(consultant: .nazken)
            .environmentObject(AuthStore())
    }
}
