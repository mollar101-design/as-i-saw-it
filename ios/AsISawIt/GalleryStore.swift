import UIKit

/// Persists gallery photos as JPEG files in the app's Documents folder,
/// with a small JSON index (mode + date for each photo).
@MainActor
final class GalleryStore: ObservableObject {
    @Published private(set) var photos: [SavedPhoto] = []

    private let fileManager = FileManager.default

    private var galleryDirectory: URL {
        let documents = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        return documents.appendingPathComponent("Gallery", isDirectory: true)
    }

    private var indexURL: URL {
        galleryDirectory.appendingPathComponent("index.json")
    }

    init() {
        load()
    }

    func load() {
        ensureDirectory()
        guard let data = try? Data(contentsOf: indexURL),
              let decoded = try? JSONDecoder().decode([SavedPhoto].self, from: data) else {
            photos = []
            return
        }
        // Drop index entries whose file is missing.
        photos = decoded
            .filter { fileManager.fileExists(atPath: url(for: $0).path) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    func url(for photo: SavedPhoto) -> URL {
        galleryDirectory.appendingPathComponent(photo.fileName)
    }

    func image(for photo: SavedPhoto) -> UIImage? {
        UIImage(contentsOfFile: url(for: photo).path)
    }

    @discardableResult
    func save(_ image: UIImage, mode: PhotoMode) -> Bool {
        ensureDirectory()
        guard let data = image.jpegData(compressionQuality: 0.9) else { return false }
        let id = UUID()
        let fileName = "\(id.uuidString).jpg"
        let destination = galleryDirectory.appendingPathComponent(fileName)
        do {
            try data.write(to: destination, options: .atomic)
        } catch {
            return false
        }
        let photo = SavedPhoto(id: id, fileName: fileName, mode: mode, createdAt: Date())
        photos.insert(photo, at: 0)
        persistIndex()
        return true
    }

    func delete(_ photo: SavedPhoto) {
        try? fileManager.removeItem(at: url(for: photo))
        photos.removeAll { $0.id == photo.id }
        persistIndex()
    }

    private func ensureDirectory() {
        try? fileManager.createDirectory(at: galleryDirectory,
                                         withIntermediateDirectories: true)
    }

    private func persistIndex() {
        guard let data = try? JSONEncoder().encode(photos) else { return }
        try? data.write(to: indexURL, options: .atomic)
    }
}
