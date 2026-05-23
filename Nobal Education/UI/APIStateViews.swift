import SwiftUI

/// Reusable loading / error / empty blocks for API-driven screens.
enum APIStateViews {
    static func loading(_ message: String = "Загрузка…") -> some View {
        VStack(spacing: 12) {
            ProgressView()
            Text(message)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(DS.ColorToken.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
    }

    /// Бөлім refresh — толық экранды блогтамайды.
    static func sectionLoading(_ message: String = "Обновляем…") -> some View {
        HStack(spacing: 10) {
            ProgressView()
                .controlSize(.small)
            Text(message)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(DS.ColorToken.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 12)
    }

    static func error(_ message: String, retry: (() -> Void)? = nil) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(message)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(DS.ColorToken.urgentRed.opacity(0.95))
            if let retry {
                Button("Повторить", action: retry)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(DS.ColorToken.primaryBlue)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(DS.ColorToken.urgentRed.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .padding(.vertical, 8)
    }

    static func empty(title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(DS.ColorToken.textPrimary)
            Text(subtitle)
                .font(.system(size: 14))
                .foregroundStyle(DS.ColorToken.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 20)
    }

    /// Каталог / тізім: loading | empty | content
    @ViewBuilder
    static func listContent<Row: View>(
        isLoading: Bool,
        isEmpty: Bool,
        loadingMessage: String = "Загрузка…",
        emptyTitle: String,
        emptySubtitle: String,
        errorMessage: String? = nil,
        retry: (() -> Void)? = nil,
        @ViewBuilder content: () -> Row
    ) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if let errorMessage, !errorMessage.isEmpty {
                error(errorMessage, retry: retry)
            }
            if isLoading, isEmpty {
                loading(loadingMessage)
            } else if isEmpty {
                empty(title: emptyTitle, subtitle: emptySubtitle)
            } else {
                content()
            }
        }
    }
}
