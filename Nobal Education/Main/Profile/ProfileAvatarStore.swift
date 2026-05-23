import UIKit

/// Local avatar cache until `POST /users/me/avatar` is available on the backend.
final class ProfileAvatarStore: @unchecked Sendable {
    static let shared = ProfileAvatarStore()

    private let fileManager = FileManager.default

    private var directory: URL {
        let base =
            fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
        let dir = base.appendingPathComponent("ProfileAvatars", isDirectory: true)
        if !fileManager.fileExists(atPath: dir.path) {
            try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    func image(for userId: String?) -> UIImage? {
        guard let userId, !userId.isEmpty else { return nil }
        let url = directory.appendingPathComponent("\(userId).jpg")
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    func save(_ image: UIImage, userId: String) {
        let url = directory.appendingPathComponent("\(userId).jpg")
        guard let data = image.jpegData(compressionQuality: 0.85) else { return }
        try? data.write(to: url, options: .atomic)
    }

    func remove(userId: String) {
        let url = directory.appendingPathComponent("\(userId).jpg")
        try? fileManager.removeItem(at: url)
    }
}
