import SwiftUI

struct RoadmapsListView: View {
    @EnvironmentObject private var auth: AuthStore
    @State private var roadmaps: [RoadmapOut] = []
    @State private var studentRoadmaps: [StudentRoadmapOut] = []
    @State private var isLoading = true
    @State private var errorMessage: String?

    private let api = RoadmapsAPI()

    private var isEmpty: Bool {
        roadmaps.isEmpty && studentRoadmaps.isEmpty
    }

    var body: some View {
        APIStateViews.listContent(
            isLoading: isLoading,
            isEmpty: isEmpty,
            loadingMessage: "Загружаем роудмапы…",
            emptyTitle: "Роудмапы пока недоступны",
            emptySubtitle: "Попробуйте обновить позже.",
            errorMessage: errorMessage,
            retry: { Task { await load() } }
        ) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if !studentRoadmaps.isEmpty {
                        sectionTitle("Мои роудмапы")
                        ForEach(studentRoadmaps) { item in
                            NavigationLink {
                                StudentRoadmapDetailView(studentRoadmap: item)
                            } label: {
                                roadmapCard(title: item.title, subtitle: item.isActive ? "Активный" : "Архив")
                            }
                        }
                    }

                    sectionTitle("Каталог роудмапов")
                    ForEach(roadmaps) { item in
                        NavigationLink {
                            RoadmapCatalogDetailView(roadmapId: item.id, title: item.title)
                        } label: {
                            roadmapCard(
                                title: item.title,
                                subtitle: item.targetType ?? item.description ?? "Шаблон поступления"
                            )
                        }
                    }
                }
                .padding(.horizontal, ProfileLayout.horizontalPadding)
                .padding(.vertical, 12)
            }
        }
        .background(DS.ColorToken.fieldBG.ignoresSafeArea())
        .navigationTitle("Роудмапы")
        .navigationBarTitleDisplayMode(.inline)
        .navigationIconOnlyBack()
        .task { await load() }
        .refreshable { await load() }
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(DS.ColorToken.textPrimary)
    }

    private func roadmapCard(title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(DS.ColorToken.textPrimary)
            Text(subtitle)
                .font(.system(size: 13))
                .foregroundStyle(DS.ColorToken.textSecondary)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: ProfileLayout.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: ProfileLayout.cardRadius, style: .continuous)
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
        )
    }

    private func load() async {
        guard let token = auth.tokens?.accessToken,
              let userId = auth.currentUserId else {
            errorMessage = "Войдите в аккаунт."
            isLoading = false
            return
        }
        if AppConfig.isAPIBaseURLPlaceholder {
            errorMessage = "API_BASE_URL не настроен. Укажите URL сервера в Info.plist."
            isLoading = false
            return
        }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            async let catalog = api.list(accessToken: token)
            async let mine = api.studentRoadmaps(accessToken: token, studentId: userId)
            roadmaps = try await catalog.data
            studentRoadmaps = try await mine
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Не удалось загрузить роудмапы."
        }
    }
}

private struct RoadmapCatalogDetailView: View {
    @EnvironmentObject private var auth: AuthStore
    let roadmapId: String
    let title: String

    @State private var tasks: [RoadmapTemplateTaskOut] = []
    @State private var isLoading = true
    @State private var errorMessage: String?

    private let api = RoadmapsAPI()

    var body: some View {
        Group {
            if isLoading, tasks.isEmpty {
                APIStateViews.loading("Загружаем этапы…")
            } else if let errorMessage, tasks.isEmpty {
                APIStateViews.error(errorMessage) {
                    Task { await load() }
                }
                .padding(.horizontal, 20)
            } else if tasks.isEmpty {
                APIStateViews.empty(
                    title: "Этапы пока не добавлены",
                    subtitle: "Шаблон роудмапа будет дополнен позже."
                )
                .padding(.horizontal, 20)
            } else {
                List {
                    ForEach(tasks.sorted(by: { $0.orderIndex < $1.orderIndex })) { task in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(task.title)
                                .font(.system(size: 16, weight: .medium))
                            if let d = task.description, !d.isEmpty {
                                Text(d)
                                    .font(.system(size: 13))
                                    .foregroundStyle(DS.ColorToken.textSecondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .navigationIconOnlyBack()
        .task { await load() }
        .refreshable { await load() }
    }

    private func load() async {
        guard let token = auth.tokens?.accessToken else {
            errorMessage = "Войдите в аккаунт."
            isLoading = false
            return
        }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let detail = try await api.detail(accessToken: token, roadmapId: roadmapId).data
            tasks = detail?.templateTasks ?? []
        } catch {
            tasks = []
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Не удалось загрузить этапы."
        }
    }
}

private struct StudentRoadmapDetailView: View {
    @EnvironmentObject private var auth: AuthStore
    let studentRoadmap: StudentRoadmapOut

    @State private var tasks: [RoadmapTemplateTaskOut] = []
    @State private var isLoading = true
    @State private var errorMessage: String?

    private let api = RoadmapsAPI()

    var body: some View {
        Group {
            if isLoading, tasks.isEmpty {
                APIStateViews.loading("Загружаем этапы…")
            } else if let errorMessage, tasks.isEmpty {
                APIStateViews.error(errorMessage) {
                    Task { await load() }
                }
                .padding(.horizontal, 20)
            } else if tasks.isEmpty {
                APIStateViews.empty(
                    title: "Этапы не найдены",
                    subtitle: "Проверьте подключение и попробуйте снова."
                )
                .padding(.horizontal, 20)
            } else {
                List {
                    ForEach(tasks.sorted(by: { $0.orderIndex < $1.orderIndex })) { task in
                        Text(task.title)
                    }
                }
            }
        }
        .navigationTitle(studentRoadmap.title)
        .navigationBarTitleDisplayMode(.inline)
        .navigationIconOnlyBack()
        .task { await load() }
        .refreshable { await load() }
    }

    private func load() async {
        guard let token = auth.tokens?.accessToken,
              let roadmapId = studentRoadmap.roadmapId else {
            errorMessage = "Роудмап недоступен."
            isLoading = false
            return
        }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let detail = try await api.detail(accessToken: token, roadmapId: roadmapId).data
            tasks = detail?.templateTasks ?? []
        } catch {
            tasks = []
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Не удалось загрузить этапы."
        }
    }
}
