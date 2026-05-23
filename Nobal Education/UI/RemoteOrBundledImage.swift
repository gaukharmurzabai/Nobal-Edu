import SwiftUI

/// API `photo_url` немесе bundled asset.
struct RemoteOrBundledImage: View {
    var remoteURLString: String?
    var bundledName: String
    var contentMode: ContentMode = .fill

    var body: some View {
        Group {
            if let url = resolvedURL {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    case .failure:
                        bundled
                    default:
                        bundled.overlay { ProgressView().tint(.white) }
                    }
                }
            } else if !bundledName.isEmpty {
                bundled
            } else {
                placeholder
            }
        }
    }

    private var bundled: some View {
        BundledResourceImage(name: bundledName, contentMode: contentMode)
    }

    private var placeholder: some View {
        Rectangle()
            .fill(DS.ColorToken.fieldBG)
            .overlay {
                Image(systemName: "photo")
                    .foregroundStyle(DS.ColorToken.textSecondary)
            }
    }

    private var resolvedURL: URL? {
        guard let raw = remoteURLString?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
            return nil
        }
        if let absolute = URL(string: raw), absolute.scheme != nil {
            return absolute
        }
        return AppConfig.apiBaseURL.appending(path: raw.hasPrefix("/") ? String(raw.dropFirst()) : raw)
    }
}
