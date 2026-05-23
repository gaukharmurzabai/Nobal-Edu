import SwiftData
import SwiftUI

/// Быстрые заметки календаря: локально в SwiftData, новые сверху, до `maxNotes` штук.
struct QuickNotesSection: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \QuickNote.createdAt, order: .reverse) private var notes: [QuickNote]

    @State private var draft = ""
    @FocusState private var isDraftFocused: Bool

    private let maxNotes = 10

    private var trimmedDraft: String {
        draft.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSave: Bool {
        !trimmedDraft.isEmpty && notes.count < maxNotes
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Быстрые заметки")
                .font(.system(size: 18, weight: .medium))

            composer

            if notes.count >= maxNotes {
                Text("Достигнут лимит — \(maxNotes) заметок. Удалите одну, чтобы добавить новую.")
                    .font(.system(size: 12))
                    .foregroundStyle(DS.ColorToken.textSecondary)
            }

            if notes.isEmpty {
                Text("Заметки появятся здесь после сохранения.")
                    .font(.system(size: 13))
                    .foregroundStyle(DS.ColorToken.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 4)
            } else {
                VStack(spacing: 10) {
                    ForEach(notes) { note in
                        noteCard(note)
                    }
                }
            }
        }
    }

    private var composer: some View {
        ZStack(alignment: .bottomTrailing) {
            TextField(
                "Напишите что-нибудь важное на сегодня...",
                text: $draft,
                axis: .vertical
            )
            .font(.system(size: 15))
            .lineLimit(3...6)
            .focused($isDraftFocused)
            .submitLabel(.done)
            .onSubmit { saveNote() }
            .padding(14)
            .padding(.trailing, 44)
            .padding(.bottom, 8)

            Button(action: saveNote) {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 26, weight: .medium))
                    .foregroundStyle(canSave ? DS.ColorToken.primaryBlue : DS.ColorToken.textSecondary.opacity(0.35))
            }
            .buttonStyle(.plain)
            .disabled(!canSave)
            .padding(10)
            .accessibilityLabel("Сохранить заметку")
        }
        .background(DS.ColorToken.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(DS.ColorToken.cardStroke, lineWidth: 1)
        )
    }

    private func noteCard(_ note: QuickNote) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text(note.text)
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(DS.ColorToken.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Text(Self.relativeDate(note.createdAt))
                    .font(.system(size: 12))
                    .foregroundStyle(DS.ColorToken.textSecondary)
            }

            Button {
                deleteNote(note)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(DS.ColorToken.textSecondary)
                    .frame(width: 28, height: 28)
                    .background(DS.ColorToken.fieldBG)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Удалить заметку")
        }
        .padding(14)
        .background(DS.ColorToken.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(DS.ColorToken.cardStroke, lineWidth: 1)
        )
    }

    private func saveNote() {
        let text = trimmedDraft
        guard !text.isEmpty, notes.count < maxNotes else { return }

        modelContext.insert(QuickNote(text: text))
        draft = ""
        isDraftFocused = false
    }

    private func deleteNote(_ note: QuickNote) {
        modelContext.delete(note)
    }

    private static let relativeDateFormatter: RelativeDateTimeFormatter = {
        let f = RelativeDateTimeFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.unitsStyle = .short
        return f
    }()

    private static func relativeDate(_ date: Date) -> String {
        relativeDateFormatter.localizedString(for: date, relativeTo: .now)
    }
}

#Preview("QuickNotesSection") {
    ScrollView {
        QuickNotesSection()
            .padding()
    }
    .modelContainer(for: [QuickNote.self, CalendarTask.self], inMemory: true)
}
