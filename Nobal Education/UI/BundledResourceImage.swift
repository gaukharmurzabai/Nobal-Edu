import SwiftUI
import UIKit

struct BundledResourceImage: View {
    let name: String
    var contentMode: ContentMode = .fill

    var body: some View {
        Group {
            if let ui = UIImage(named: name) {
                Image(uiImage: ui)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
            } else if let ui = loadFromResourcesFolder() {
                Image(uiImage: ui)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
            } else {
                Color.gray.opacity(0.2)
            }
        }
    }

    private func loadFromResourcesFolder() -> UIImage? {
        let extensions = ["png", "jpg", "jpeg"]
        let subdirs: [String?] = [nil, "Resources"]
        for sub in subdirs {
            for ext in extensions {
                if let url = Bundle.main.url(forResource: name, withExtension: ext, subdirectory: sub),
                   let data = try? Data(contentsOf: url),
                   let image = UIImage(data: data), image.size.width > 1 {
                    return image
                }
            }
        }
        return nil
    }
}
