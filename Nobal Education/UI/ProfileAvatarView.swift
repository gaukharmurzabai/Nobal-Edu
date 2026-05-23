import SwiftUI

/// Profile photo: local cache → `avatarUrl` from API → placeholder.
struct ProfileAvatarView: View {
    let avatarUrl: String?
    let userId: String?
    var size: CGFloat = 52

    var body: some View {
        Group {
            if let local = ProfileAvatarStore.shared.image(for: userId) {
                Image(uiImage: local)
                    .resizable()
                    .scaledToFill()
            } else if let url = resolvedRemoteURL {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    case .failure:
                        placeholder
                    default:
                        placeholder.overlay { ProgressView() }
                    }
                }
            } else {
                placeholder
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }

    private var resolvedRemoteURL: URL? {
        guard let raw = avatarUrl?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
            return nil
        }
        if let absolute = URL(string: raw), absolute.scheme != nil {
            return absolute
        }
        return AppConfig.apiBaseURL.appending(path: raw.hasPrefix("/") ? String(raw.dropFirst()) : raw)
    }

    private var placeholder: some View {
        Circle()
            .fill(DS.ColorToken.fieldBG)
            .overlay {
                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: size * 0.58))
                    .foregroundStyle(DS.ColorToken.textSecondary)
            }
    }
}
