import SwiftUI

struct NewsListView: View {
    @EnvironmentObject private var auth: AuthStore
    @State private var items: [NewsOut] = []
    @State private var isLoading = true
    @State private var errorMessage: String?

    private let api = NewsAPI()

    var body: some View {
        Group {
            APIStateViews.listContent(
                isLoading: isLoading,
                isEmpty: items.isEmpty,
                loadingMessage: "Загружаем новости…",
                emptyTitle: "Новостей пока нет",
                emptySubtitle: "Здесь появятся события и обновления.",
                errorMessage: errorMessage,
                retry: { Task { await load() } }
            ) {
                List(items) { item in
                    NavigationLink {
                        NewsDetailView(newsId: item.id)
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(item.categoryLabel)
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(DS.ColorToken.primaryBlue)
                            Text(item.title)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(DS.ColorToken.textPrimary)
                                .lineLimit(2)
                            Text(item.body)
                                .font(.system(size: 13))
                                .foregroundStyle(DS.ColorToken.textSecondary)
                                .lineLimit(2)
                        }
                        .padding(.vertical, 4)
                    }
                }
                .listStyle(.plain)
            }
        }
        .background(DS.ColorToken.fieldBG.ignoresSafeArea())
        .navigationTitle("Новости")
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
        if AppConfig.isAPIBaseURLPlaceholder {
            errorMessage = "API_BASE_URL не настроен. Укажите URL сервера в Info.plist."
            isLoading = false
            return
        }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let resp = try await api.list(accessToken: token, page: 1, pageSize: 50)
            items = resp.data
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Не удалось загрузить новости."
        }
    }
}

struct NewsDetailView: View {
    @EnvironmentObject private var auth: AuthStore
    let newsId: String

    @State private var article: NewsOut?
    @State private var isLoading = true
    @State private var errorMessage: String?

    private let api = NewsAPI()

    var body: some View {
        ScrollView {
            if isLoading, article == nil {
                APIStateViews.loading("Загружаем статью…")
            } else if let errorMessage, article == nil {
                APIStateViews.error(errorMessage) {
                    Task { await load() }
                }
                .padding(.horizontal, 20)
            } else if let article {
                VStack(alignment: .leading, spacing: 16) {
                    Text(article.categoryLabel)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(DS.ColorToken.primaryBlue)
                    Text(article.title)
                        .font(.system(size: 22, weight: .bold))
                    Text(article.body)
                        .font(.system(size: 15))
                        .foregroundStyle(DS.ColorToken.textPrimary.opacity(0.9))
                        .lineSpacing(4)
                }
                .padding(20)
            }
        }
        .background(DS.ColorToken.surface)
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
            article = try await api.detail(accessToken: token, newsId: newsId)
        } catch {
            article = nil
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Не удалось загрузить статью."
        }
    }
}
