import PhotosUI
import SwiftUI

struct ProfilePersonalInfoView: View {
    @EnvironmentObject private var auth: AuthStore
    @EnvironmentObject private var mainDashboard: MainDashboardStore
    @AppStorage("profile.phone") private var phone = ""
    @State private var fullName = ""
    @State private var isSaving = false
    @State private var savedBanner = false
    @State private var errorMessage: String?
    @State private var photoItem: PhotosPickerItem?
    @State private var isUploadingPhoto = false
    @State private var avatarRefresh = UUID()

    private let profileAPI = ProfileAPI()

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                photoSection

                ProfileFormCard(title: "Основные данные") {
                    editableRow("ФИО", text: $fullName)
                    ProfileFormDivider()
                    ProfileFormRow(label: "Почта", value: displayEmail, showsChevron: false)
                }

                ProfileFormCard(title: "Контакты") {
                    editableRow("Телефон", text: $phone)
                }

                if let errorMessage, !errorMessage.isEmpty {
                    APIStateViews.error(errorMessage, retry: nil)
                }

                if savedBanner {
                    Text("Изменения сохранены")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color.green.opacity(0.9))
                }

                ProfileStickyButton(title: "Сохранить изменения", isLoading: isSaving) {
                    Task { await save() }
                }
            }
            .padding(.horizontal, ProfileLayout.horizontalPadding)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .background(DS.ColorToken.fieldBG.ignoresSafeArea())
        .navigationTitle("Личная информация")
        .navigationBarTitleDisplayMode(.inline)
        .navigationIconOnlyBack()
        .onAppear { syncFromProfile() }
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task { await handlePhotoSelection(item) }
        }
    }

    private var displayEmail: String {
        let raw = mainDashboard.profile?.email.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return raw.isEmpty ? "—" : raw
    }

    private func syncFromProfile() {
        let raw = mainDashboard.profile?.fullName.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !raw.isEmpty, fullName.isEmpty {
            fullName = raw
        }
    }

    private var photoSection: some View {
        VStack(spacing: 12) {
            ProfileAvatarView(
                avatarUrl: mainDashboard.profile?.avatarUrl,
                userId: mainDashboard.profile?.id,
                size: 112
            )
            .id(avatarRefresh)

            PhotosPicker(selection: $photoItem, matching: .images) {
                Text(isUploadingPhoto ? "Загрузка…" : "Изменить фото")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(DS.ColorToken.primaryBlue)
            }
            .disabled(isUploadingPhoto)

            Text("Фото синхронизируется с профилем")
                .font(.system(size: 12))
                .foregroundStyle(DS.ColorToken.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    private func handlePhotoSelection(_ item: PhotosPickerItem) async {
        guard let userId = auth.currentUserId,
              let token = auth.tokens?.accessToken else { return }

        isUploadingPhoto = true
        errorMessage = nil
        defer {
            isUploadingPhoto = false
            photoItem = nil
        }

        do {
            guard let data = try await item.loadTransferable(type: Data.self) else {
                errorMessage = "Не удалось прочитать фото."
                return
            }
            try await profileAPI.uploadAvatar(accessToken: token, userId: userId, imageData: data)
            await mainDashboard.refreshIfPossible(auth: auth)
            avatarRefresh = UUID()
            savedBanner = true
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            savedBanner = false
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Не удалось загрузить фото."
        }
    }

    private func editableRow(_ label: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(DS.ColorToken.textSecondary)
            TextField(label, text: text)
                .font(.system(size: 16, weight: .regular))
                .textInputAutocapitalization(.words)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    private func save() async {
        guard let token = auth.tokens?.accessToken else {
            errorMessage = "Сессия не найдена."
            return
        }

        let trimmedName = fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedName.count >= 2 else {
            errorMessage = "Укажите полное имя (минимум 2 символа)."
            return
        }

        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        do {
            try await profileAPI.updateUserMe(accessToken: token, fullName: trimmedName)
            await mainDashboard.refreshIfPossible(auth: auth)
            savedBanner = true
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            savedBanner = false
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Не удалось сохранить."
        }
    }
}
