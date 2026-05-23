import SwiftUI
import UIKit

enum UniversityBundleImage {
    /// Xcode sync copies `Resources/Universities/*` into the bundle root; also try catalog-style names.
    private static let searchSubdirectories: [String?] = [
        UniversityNavigatorData.subfolder,
        "Resources",
        nil,
    ]

    static func uiImage(named filename: String) -> UIImage? {
        let base = (filename as NSString).deletingPathExtension
        let ext = (filename as NSString).pathExtension
        let extensions: [String?] = ext.isEmpty
            ? ["png", "jpg", "jpeg", "webp", nil]
            : [ext]

        for sub in searchSubdirectories {
            for fileExt in extensions {
                if let url = Bundle.main.url(forResource: base, withExtension: fileExt, subdirectory: sub),
                   let img = UIImage(contentsOfFile: url.path), img.size.width > 1 {
                    return img
                }
            }
        }
        if let img = UIImage(named: base), img.size.width > 1 { return img }
        return UIImage(named: filename)
    }
}

/// Bundled asset and/or remote URL (API `logo_url`, `cover_image_url`).
struct UniversityMediaImage: View {
    var bundledFilename: String?
    var remoteURL: String?
    var contentMode: ContentMode = .fill

    var body: some View {
        Group {
            if let url = resolvedRemoteURL {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().aspectRatio(contentMode: contentMode)
                    case .failure:
                        bundledOrPlaceholder
                    default:
                        ZStack {
                            bundledOrPlaceholder
                            ProgressView()
                        }
                    }
                }
            } else {
                bundledOrPlaceholder
            }
        }
    }

    private var resolvedRemoteURL: URL? {
        guard let raw = remoteURL?.trimmingCharacters(in: .whitespacesAndNewlines),
              !raw.isEmpty else { return nil }
        if let absolute = URL(string: raw), absolute.scheme != nil {
            return absolute
        }
        let path = raw.hasPrefix("/") ? String(raw.dropFirst()) : raw
        return URL(string: path, relativeTo: AppConfig.apiBaseURL)?.absoluteURL
    }

    @ViewBuilder
    private var bundledOrPlaceholder: some View {
        if let name = bundledFilename, !name.isEmpty,
           let ui = UniversityBundleImage.uiImage(named: name) {
            Image(uiImage: ui)
                .resizable()
                .aspectRatio(contentMode: contentMode)
        } else {
            Rectangle()
                .fill(DS.ColorToken.fieldBG)
                .overlay {
                    Image(systemName: "building.2")
                        .font(.system(size: 32))
                        .foregroundStyle(DS.ColorToken.textSecondary.opacity(0.4))
                }
        }
    }
}

struct UniversityResourceImage: View {
    let filename: String
    var contentMode: ContentMode = .fill

    var body: some View {
        UniversityMediaImage(bundledFilename: filename, contentMode: contentMode)
    }
}
