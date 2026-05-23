import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class DocumentsStore: ObservableObject {
    @Published private(set) var documents: [StudentDocumentOut] = []
    @Published private(set) var isLoading = false
    @Published private(set) var isUploading = false
    @Published var errorMessage: String?

    private let api = DocumentsAPI()

    func load(auth: AuthStore) async {
        guard let token = auth.tokens?.accessToken,
              let studentId = auth.currentUserId else {
            errorMessage = "Войдите в аккаунт."
            return
        }
        if AppConfig.isAPIBaseURLPlaceholder {
            errorMessage = "API_BASE_URL не настроен. Укажите URL сервера в Info.plist."
            return
        }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            documents = try await api.list(accessToken: token, studentId: studentId)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Не удалось загрузить документы."
        }
    }

    func upload(
        auth: AuthStore,
        data: Data,
        fileName: String,
        mimeType: String,
        docType: DocumentTypeOption
    ) async -> Bool {
        guard let token = auth.tokens?.accessToken,
              let studentId = auth.currentUserId else { return false }

        isUploading = true
        errorMessage = nil
        defer { isUploading = false }

        do {
            _ = try await api.upload(
                accessToken: token,
                studentId: studentId,
                fileData: data,
                fileName: fileName,
                mimeType: mimeType,
                docType: docType.rawValue
            )
            await load(auth: auth)
            return true
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Не удалось загрузить файл."
            return false
        }
    }

    func delete(auth: AuthStore, docType: String) async {
        guard let token = auth.tokens?.accessToken,
              let studentId = auth.currentUserId else { return }
        do {
            try await api.delete(accessToken: token, studentId: studentId, docType: docType)
            await load(auth: auth)
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Не удалось удалить документ."
        }
    }
}

struct ProfileDocumentStorageView: View {
    @EnvironmentObject private var auth: AuthStore
    @StateObject private var store = DocumentsStore()
    @State private var searchText = ""
    @State private var showFilePicker = false
    @State private var pendingUpload: (data: Data, name: String, mime: String)?
    @State private var selectedDocType: DocumentTypeOption = .cv
    @State private var showDocTypeSheet = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                ProfileSearchBar(text: $searchText, placeholder: "Поиск документов...")

                if let err = store.errorMessage, !err.isEmpty {
                    APIStateViews.error(err) {
                        Task { await store.load(auth: auth) }
                    }
                }

                if store.isLoading, store.documents.isEmpty {
                    APIStateViews.loading("Загружаем документы…")
                } else if filteredDocuments.isEmpty {
                    Text("Документов пока нет. Загрузите PDF, JPG или PNG до 10 МБ.")
                        .font(.system(size: 14))
                        .foregroundStyle(DS.ColorToken.textSecondary)
                } else {
                    VStack(spacing: 0) {
                        ForEach(filteredDocuments) { doc in
                            documentRow(doc)
                            if doc.id != filteredDocuments.last?.id {
                                ProfileMenuDivider()
                            }
                        }
                    }
                    .profileCardSurface()
                }

                uploadArea
            }
            .padding(.horizontal, ProfileLayout.horizontalPadding)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .background(DS.ColorToken.fieldBG.ignoresSafeArea())
        .navigationTitle("Хранилище документов")
        .navigationBarTitleDisplayMode(.inline)
        .navigationIconOnlyBack()
        .task { await store.load(auth: auth) }
        .refreshable { await store.load(auth: auth) }
        .fileImporter(
            isPresented: $showFilePicker,
            allowedContentTypes: [.pdf, .jpeg, .png],
            allowsMultipleSelection: false
        ) { result in
            handleFileImport(result)
        }
        .confirmationDialog("Тип документа", isPresented: $showDocTypeSheet, titleVisibility: .visible) {
            ForEach(DocumentTypeOption.allCases) { type in
                Button(type.title) {
                    selectedDocType = type
                    confirmUpload()
                }
            }
            Button("Отмена", role: .cancel) {
                pendingUpload = nil
            }
        }
    }

    private var filteredDocuments: [StudentDocumentOut] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return store.documents }
        return store.documents.filter {
            $0.displayName.lowercased().contains(q) || $0.docType.lowercased().contains(q)
        }
    }

    private func documentRow(_ doc: StudentDocumentOut) -> some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.red.opacity(0.1))
                .frame(width: 44, height: 44)
                .overlay {
                    Text(doc.contentType.contains("pdf") ? "PDF" : "IMG")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Color.red.opacity(0.85))
                }

            VStack(alignment: .leading, spacing: 6) {
                Text(doc.displayName)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(DS.ColorToken.textPrimary)
                    .lineLimit(1)

                Text(formattedDate(doc.createdAt))
                    .font(.system(size: 12))
                    .foregroundStyle(DS.ColorToken.textSecondary)
            }

            Spacer()

            Button(role: .destructive) {
                Task { await store.delete(auth: auth, docType: doc.docType) }
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 15))
                    .foregroundStyle(.red.opacity(0.8))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    private var uploadArea: some View {
        Button {
            showFilePicker = true
        } label: {
            VStack(spacing: 12) {
                if store.isUploading {
                    ProgressView()
                } else {
                    Image(systemName: "plus")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 52, height: 52)
                        .background(DS.ColorToken.primaryBlue)
                        .clipShape(Circle())
                }

                Text("Загрузить документ")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(DS.ColorToken.textPrimary)

                Text("PDF, JPG, PNG до 10 МБ")
                    .font(.system(size: 13))
                    .foregroundStyle(DS.ColorToken.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 28)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(style: StrokeStyle(lineWidth: 1.5, dash: [8, 6]))
                    .foregroundStyle(DS.ColorToken.primaryBlue.opacity(0.35))
            )
        }
        .buttonStyle(.plain)
        .disabled(store.isUploading)
        .padding(.top, 8)
    }

    private func handleFileImport(_ result: Result<[URL], Error>) {
        guard case .success(let urls) = result, let url = urls.first else { return }
        guard url.startAccessingSecurityScopedResource() else { return }
        defer { url.stopAccessingSecurityScopedResource() }

        do {
            let data = try Data(contentsOf: url)
            let name = url.lastPathComponent
            let mime = mimeType(for: url)
            pendingUpload = (data, name, mime)
            showDocTypeSheet = true
        } catch {
            store.errorMessage = "Не удалось прочитать файл."
        }
    }

    private func confirmUpload() {
        guard let pending = pendingUpload else { return }
        Task {
            _ = await store.upload(
                auth: auth,
                data: pending.data,
                fileName: pending.name,
                mimeType: pending.mime,
                docType: selectedDocType
            )
            pendingUpload = nil
        }
    }

    private func mimeType(for url: URL) -> String {
        if let type = UTType(filenameExtension: url.pathExtension),
           let mime = type.preferredMIMEType {
            return mime
        }
        return "application/octet-stream"
    }

    private func formattedDate(_ raw: String) -> String {
        guard let date = CalendarEventDateParser.parse(raw) else { return raw }
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.dateFormat = "d MMM yyyy"
        return f.string(from: date)
    }
}
