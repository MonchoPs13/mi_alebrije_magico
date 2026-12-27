import Foundation
import Observation
import UIKit

/// Keeps decoded gallery thumbnails in memory, so tiles show at once and scrolling stays smooth with 100 alebrijes
/// (PDF §8). Tiles never draw the live `AlebrijeView`.
///
/// Files are read and decoded off the main actor. Screen 1 preloads one profile's thumbnails; tiles ask for the
/// rest as they appear. Everything is dropped when the system warns about memory, and tiles reload what they need.
///
/// ```swift
/// if let image = thumbnails.image(for: alebrije.thumbnailPath) { … }
/// .task(id: alebrije.thumbnailPath) { await thumbnails.load(alebrije.thumbnailPath) }
/// ```
@MainActor
@Observable
final class ThumbnailCache {
    /// Decodes an image file, or returns `nil` when it's missing or unreadable.
    typealias Decode = @Sendable (URL) async -> UIImage?

    /// Most images kept; the oldest loaded go first beyond this. 100 thumbnails at 512 × 512 is about 100 MB
    /// decoded, so the cap leaves room for a full gallery plus a little.
    static let capacity = 120

    private var images: [String: UIImage] = [:]
    @ObservationIgnored private var order: [String] = []
    @ObservationIgnored private var missing: Set<String> = []
    @ObservationIgnored private var inFlight: [String: Task<UIImage?, Never>] = [:]
    @ObservationIgnored private let decode: Decode
    @ObservationIgnored private var memoryWarnings: (any NSObjectProtocol)?

    /// Creates an empty cache.
    /// - Parameter decode: Reads and decodes a file; tests pass a fake.
    init(decode: @escaping Decode = ThumbnailCache.decodeFile) {
        self.decode = decode
        memoryWarnings = NotificationCenter.default.addObserver(
            // UIKit posts memory warnings on the main thread; with no queue the block runs right there.
            forName: UIApplication.didReceiveMemoryWarningNotification, object: nil, queue: nil
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.removeAll() }
        }
    }

    /// The decoded image, if it's in memory.
    /// - Parameter path: The file's path relative to Application Support, such as `Thumbnails/<id>.png`.
    /// - Returns: The image, or `nil` until ``load(_:from:)`` has finished.
    func image(for path: String) -> UIImage? {
        images[path]
    }

    /// Loads an image into memory unless it's there already, is loading, or was missing before.
    /// - Parameters:
    ///   - path: The relative path, the cache's key.
    ///   - files: Where the files live.
    /// - Returns: The image, or `nil` when the file is missing or unreadable.
    @discardableResult
    func load(_ path: String, from files: FileStore) async -> UIImage? {
        if let image = images[path] { return image }
        guard !missing.contains(path) else { return nil }
        if let task = inFlight[path] { return await task.value }
        let url = files.url(for: path)
        let decode = self.decode
        let task = Task.detached(priority: .userInitiated) { await decode(url) }
        inFlight[path] = task
        let image = await task.value
        inFlight[path] = nil
        if let image {
            store(image, for: path)
        } else {
            missing.insert(path)
        }
        return image
    }

    /// Loads several images, one after another, as Screen 1 does for the most recently used profile.
    /// - Parameters:
    ///   - paths: The relative paths, the first shown first.
    ///   - files: Where the files live.
    func preload(_ paths: [String], from files: FileStore) async {
        for path in paths.prefix(Self.capacity) {
            await load(path, from: files)
        }
    }

    /// Forgets an image, as when its alebrije is saved again or deleted.
    /// - Parameter path: The relative path.
    func remove(_ path: String) {
        images[path] = nil
        order.removeAll { $0 == path }
        missing.remove(path)
    }

    /// Forgets every image.
    func removeAll() {
        images = [:]
        order = []
        missing = []
    }

    /// How many images are in memory.
    var count: Int { images.count }

    private func store(_ image: UIImage, for path: String) {
        images[path] = image
        order.append(path)
        while order.count > Self.capacity {
            images[order.removeFirst()] = nil
        }
    }

    /// Reads a file and decodes it for display, off the main actor.
    /// - Parameter url: The file.
    /// - Returns: The image, or `nil` when the file is missing or isn't an image.
    nonisolated static func decodeFile(_ url: URL) async -> UIImage? {
        guard let image = UIImage(contentsOfFile: url.path(percentEncoded: false)) else { return nil }
        return await image.byPreparingForDisplay() ?? image
    }
}
