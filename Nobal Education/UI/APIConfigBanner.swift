import SwiftUI

/// `API_BASE_URL` дұрыс емес болса жоғарыда ескерту.
struct APIConfigBanner: View {
    var body: some View {
        if AppConfig.isAPIBaseURLPlaceholder {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                Text("API_BASE_URL не настроен. Укажите URL Docker/nginx в Info.plist.")
                    .font(.system(size: 12, weight: .medium))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.orange.opacity(0.92))
        }
    }
}
