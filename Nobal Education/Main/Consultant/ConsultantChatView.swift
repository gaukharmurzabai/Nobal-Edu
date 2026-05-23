import SwiftUI

struct ConsultantChatView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var auth: AuthStore
    @StateObject private var store = ConductorChatStore()

    let consultant: Consultant

    @State private var draft = ""
    @State private var isSending = false
    @State private var showAttachSoon = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        VStack(spacing: 0) {
            chatTopBar

            Group {
                if store.isLoading, store.messages.isEmpty {
                    Spacer()
                    APIStateViews.loading("Загружаем чат…")
                    Spacer()
                } else if let err = store.errorMessage, store.messages.isEmpty {
                    Spacer()
                    APIStateViews.error(err) {
                        Task { await store.load(auth: auth) }
                    }
                    .padding(.horizontal, 20)
                    Spacer()
                } else {
                    messageList
                }
            }

            MessageInputBar(
                text: $draft,
                onAttach: { showAttachSoon = true },
                onEmojiPicker: {},
                onSend: sendMessage
            )
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(DS.ColorToken.surface)
            .disabled(isSending)
        }
        .background(DS.ColorToken.fieldBG)
        .navigationBarHidden(true)
        .suppressesMainBottomBar()
        .task {
            await store.load(auth: auth)
            store.startPolling(auth: auth)
        }
        .onDisappear {
            store.stopPolling()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                store.startPolling(auth: auth)
                Task { await store.refreshSilently(auth: auth) }
            } else {
                store.stopPolling()
            }
        }
        .alert("Скоро", isPresented: $showAttachSoon) {
            Button("ОК", role: .cancel) {}
        } message: {
            Text("Отправка файлов появится в следующем обновлении.")
        }
    }

    private var messageList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(store.messages) { message in
                        if let separator = message.daySeparator {
                            daySeparatorPill(separator)
                                .padding(.vertical, 8)
                        }
                        messageRow(message)
                            .id(message.id)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .onChange(of: store.messages.count) { _, _ in
                if let last = store.messages.last {
                    withAnimation {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }
            }
            .onAppear {
                if let last = store.messages.last {
                    proxy.scrollTo(last.id, anchor: .bottom)
                }
            }
        }
    }

    private var chatTopBar: some View {
        HStack(spacing: 12) {
            NavGlassBackButton()

            ConsultantPortrait(consultant: consultant, contentMode: .fill)
                .frame(width: 40, height: 40)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(consultant.name)
                    .font(.system(size: 16, weight: .semibold))
                    .lineLimit(1)
                Text("Консультант")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color.green.opacity(0.85))
            }

            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(DS.ColorToken.surface)
        .overlay(alignment: .bottom) {
            Divider()
        }
    }

    private func daySeparatorPill(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(DS.ColorToken.textSecondary)
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(DS.ColorToken.separator.opacity(0.35))
            .clipShape(Capsule())
            .frame(maxWidth: .infinity)
    }

    private func messageRow(_ message: ChatMessage) -> some View {
        VStack(alignment: message.isOutgoing ? .trailing : .leading, spacing: 4) {
            Text(message.text)
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(message.isOutgoing ? Color.white : DS.ColorToken.textPrimary)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(message.isOutgoing ? DS.ColorToken.primaryBlue : DS.ColorToken.cardBackground)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .frame(maxWidth: 280, alignment: message.isOutgoing ? .trailing : .leading)

            Text(message.time)
                .font(.system(size: 11, weight: .regular))
                .foregroundStyle(DS.ColorToken.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: message.isOutgoing ? .trailing : .leading)
    }

    private func sendMessage() {
        let trimmed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isSending else { return }

        isSending = true
        let text = trimmed
        draft = ""

        Task {
            let ok = await store.send(auth: auth, text: text)
            if !ok {
                draft = text
            }
            isSending = false
        }
    }
}

#Preview {
    NavigationStack {
        ConsultantChatView(consultant: .nazken)
            .environmentObject(AuthStore())
    }
}
