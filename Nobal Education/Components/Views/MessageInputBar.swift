import SwiftUI

/// Нижняя панель ввода: «+», поле с плейсхолдером и эмодзи, круглая отправка.
struct MessageInputBar: View {
    @Binding var text: String
    var placeholder: String = "Сообщение..."
    var onAttach: () -> Void
    var onEmojiPicker: () -> Void
    var onSend: () -> Void

    private let circleSize: CGFloat = 44

    private var fieldBackground: Color {
        DS.ColorToken.fieldBG
    }

    private var attachBackground: Color {
        DS.ColorToken.keypadFill
    }

    private var trimmed: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            Button(action: onAttach) {
                Image(systemName: "plus")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(DS.ColorToken.primaryBlue)
                    .frame(width: circleSize, height: circleSize)
                    .background(attachBackground)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)

            HStack(spacing: 6) {
                TextField(
                    "",
                    text: $text,
                    prompt: Text(placeholder).foregroundStyle(DS.ColorToken.textSecondary)
                )
                .font(.system(size: 16, weight: .regular))
                .foregroundStyle(DS.ColorToken.textPrimary)
                .tint(DS.ColorToken.primaryBlue)

                Button(action: onEmojiPicker) {
                    Image(systemName: "face.smiling")
                        .font(.system(size: 22, weight: .regular))
                        .foregroundStyle(DS.ColorToken.primaryBlue)
                }
                .buttonStyle(.plain)
            }
            .padding(.leading, 16)
            .padding(.trailing, 12)
            .frame(minHeight: circleSize)
            .background(fieldBackground)
            .clipShape(Capsule())

            Button(action: onSend) {
                Image(systemName: "paperplane")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.white)
                    .frame(width: circleSize, height: circleSize)
                    .background(DS.ColorToken.primaryBlue)
                    .clipShape(Circle())
                    .shadow(color: DS.ColorToken.primaryBlue.opacity(0.35), radius: 8, x: 0, y: 3)
            }
            .buttonStyle(.plain)
            .opacity(trimmed.isEmpty ? 0.45 : 1)
            .disabled(trimmed.isEmpty)
        }
    }
}

#Preview("MessageInputBar") {
    struct Host: View {
        @State private var text = ""
        var body: some View {
            MessageInputBar(
                text: $text,
                onAttach: {},
                onEmojiPicker: {},
                onSend: {}
            )
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(DS.ColorToken.surface)
        }
    }
    return Host()
}
