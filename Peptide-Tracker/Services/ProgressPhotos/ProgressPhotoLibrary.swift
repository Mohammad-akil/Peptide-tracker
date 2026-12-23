import ImageIO
import Observation
import UIKit

/// A progress photo's date. The picture itself is a file named by `id`.
struct ProgressPhoto: Identifiable, Codable, Hashable {
    var id = UUID()
    var day: Date
}

/// Progress photos, kept only in the app's own folder: encrypted while the
/// iPhone is locked, left out of iCloud and computer backups, and with
/// location and camera details removed. Never uploaded.
@MainActor
@Observable
final class ProgressPhotoLibrary {
    static let shared = ProgressPhotoLibrary()

    /// Oldest first.
    private(set) var photos: [ProgressPhoto] = []
    /// False until the list has been read, so a failed read can never lead
    /// to an empty list being saved over it.
    private(set) var isLoaded = false

    private init() {}

    func load() {
        guard !isLoaded else { return }
        guard FileManager.default.fileExists(atPath: Self.indexURL.path(percentEncoded: false)) else {
            isLoaded = true
            return
        }
        guard let data = try? Data(contentsOf: Self.indexURL),
              let saved = try? JSONDecoder().decode([ProgressPhoto].self, from: data) else { return }
        photos = saved.sorted { $0.day < $1.day }
        isLoaded = true
    }

    /// Shrinks the picked photo and saves it. Returns whether it worked.
    func add(_ data: Data, day: Date) async -> Bool {
        load()
        guard isLoaded else { return false }
        let photo = ProgressPhoto(day: day.startOfDay)
        let url = Self.url(for: photo.id)
        let saved = await Task.detached(priority: .userInitiated) { () -> Bool in
            // Redrawn from pixels, which drops location and camera data.
            guard let source = CGImageSourceCreateWithData(data as CFData, nil),
                  let image = Self.downsample(source, maxPixels: 1600),
                  let jpeg = image.jpegData(compressionQuality: 0.85) else { return false }
            do {
                try Self.prepareFolder()
                try jpeg.write(to: url, options: [.atomic, .completeFileProtection])
                return true
            } catch {
                return false
            }
        }.value
        guard saved else { return false }
        let updated = (photos + [photo]).sorted { $0.day < $1.day }
        guard saveIndex(updated) else {
            try? FileManager.default.removeItem(at: url)
            return false
        }
        photos = updated
        return true
    }

    func delete(_ photo: ProgressPhoto) {
        let updated = photos.filter { $0.id != photo.id }
        guard saveIndex(updated) else { return }
        try? FileManager.default.removeItem(at: Self.url(for: photo.id))
        photos = updated
    }

    /// "Delete all data".
    func removeAll() {
        try? FileManager.default.removeItem(at: Self.folder)
        photos = []
        isLoaded = true
    }

    /// The picture, decoded off the main thread at about the size it's shown.
    func image(for photo: ProgressPhoto, maxPixels: Int) async -> UIImage? {
        let url = Self.url(for: photo.id)
        return await Task.detached(priority: .userInitiated) { () -> UIImage? in
            guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
            return Self.downsample(source, maxPixels: maxPixels)
        }.value
    }

    // MARK: Files

    nonisolated private static let folder = FileManager.default
        .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appending(path: "ProgressPhotos", directoryHint: .isDirectory)

    nonisolated private static var indexURL: URL { folder.appending(path: "index.json") }
    nonisolated private static func url(for id: UUID) -> URL { folder.appending(path: "\(id.uuidString).jpg") }

    nonisolated private static func prepareFolder() throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var url = folder
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try url.setResourceValues(values)
    }

    private func saveIndex(_ photos: [ProgressPhoto]) -> Bool {
        do {
            try Self.prepareFolder()
            try JSONEncoder().encode(photos).write(to: Self.indexURL, options: [.atomic, .completeFileProtection])
            return true
        } catch {
            return false
        }
    }

    nonisolated private static func downsample(_ source: CGImageSource, maxPixels: Int) -> UIImage? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixels,
        ]
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary).map { UIImage(cgImage: $0) }
    }
}
