import AlebrijeCore
import Foundation
import UIKit
import os

/// Region masks and line art as 256 × 256 alpha bitmaps, built once per image and kept in memory (PDF §8: "Precompute
/// region masks as CGImage once per part and cache them in NSCache. Hit-testing reads a small 256 × 256 bitmap").
///
/// `RegionHitTester` reads masks through ``mask(asset:layer:)``. Building a mask means drawing the image, so a
/// screen warms the cache with ``prepare(for:pose:)`` when it appears, off the main thread, and the first tap
/// doesn't wait.
///
/// ```swift
/// await MaskCache.shared.prepare(for: alebrije, pose: .standing)
/// let key = RegionHitTester.region(at: point, in: alebrije, pose: .standing) { asset, layer in
///     MaskCache.shared.mask(asset: asset, layer: layer)
/// }
/// ```
final class MaskCache: Sendable {
    /// The app's cache.
    static let shared = MaskCache(art: .app)

    private let art: ArtLibrary
    private let storage = Storage()
    private let buildCounter = OSAllocatedUnfairLock(initialState: 0)
    private let boundsByAsset = OSAllocatedUnfairLock<[String: MaskBounds?]>(initialState: [:])

    /// Creates a cache.
    /// - Parameter art: Where the images come from.
    init(art: ArtLibrary) {
        self.art = art
    }

    /// How many masks have been built (not served from the cache); for tests.
    var buildCount: Int {
        buildCounter.withLock { $0 }
    }

    /// A mask, built now if it isn't cached yet.
    /// - Parameters:
    ///   - asset: The part's asset for the pose (`PartDefinition.asset(for:)`).
    ///   - layer: A region or the line art.
    /// - Returns: The mask, or `nil` when the image is missing.
    func mask(asset: String, layer: MaskLayer) -> AlphaMask? {
        let name = Self.imageName(asset: asset, layer: layer)
        if let cached = storage.cache.object(forKey: name as NSString) {
            return cached.mask
        }
        guard let image = art.uiImage(name), let mask = Self.alphaMask(of: image) else { return nil }
        buildCounter.withLock { $0 += 1 }
        storage.cache.setObject(Box(mask), forKey: name as NSString)
        return mask
    }

    /// The box around a part's line art, worked out once per asset (Screen 4's cards zoom each part with it).
    /// - Parameter asset: The part's asset for the pose (`PartDefinition.asset(for:)`).
    /// - Returns: The box, or `nil` when the line art is missing or empty.
    func visibleBounds(asset: String) -> MaskBounds? {
        if let cached = boundsByAsset.withLock({ $0[asset] }) {
            return cached
        }
        let bounds = mask(asset: asset, layer: .lineArt)?.visibleBounds()
        boundsByAsset.withLock { $0[asset] = bounds }
        return bounds
    }

    /// Builds every mask one creature needs in one pose, away from the main thread.
    /// - Parameters:
    ///   - alebrije: The creature.
    ///   - pose: The pose it's shown in.
    func prepare(for alebrije: ResolvedAlebrije, pose: Pose) async {
        for part in alebrije.partsInDrawOrder {
            let asset = part.asset(for: pose)
            for layer in part.regions.map(MaskLayer.region) + [.lineArt] {
                _ = mask(asset: asset, layer: layer)
            }
        }
    }

    /// The image a mask layer comes from.
    static func imageName(asset: String, layer: MaskLayer) -> String {
        switch layer {
        case .region(let region): AssetNames.mask(asset, region: region)
        case .lineArt: AssetNames.lineArt(asset)
        }
    }

    /// Draws an image into a square bitmap and keeps only its alpha, row 0 at the top.
    /// - Parameters:
    ///   - image: Any image; vector images are drawn at the mask's size.
    ///   - size: The mask's width and height, 256 unless a test asks otherwise.
    /// - Returns: The mask, or `nil` if drawing failed.
    static func alphaMask(of image: UIImage, size: Int = AlphaMask.standardSize) -> AlphaMask? {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let rect = CGRect(x: 0, y: 0, width: size, height: size)
        let drawn = UIGraphicsImageRenderer(size: rect.size, format: format).image { _ in
            image.draw(in: rect)
        }
        guard let cgImage = drawn.cgImage else { return nil }
        var rgba = [UInt8](repeating: 0, count: size * size * 4)
        let didDraw = rgba.withUnsafeMutableBytes { buffer -> Bool in
            guard
                let context = CGContext(
                    data: buffer.baseAddress,
                    width: size,
                    height: size,
                    bitsPerComponent: 8,
                    bytesPerRow: size * 4,
                    space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                )
            else { return false }
            // A bitmap context's first row is the top of what's drawn in it.
            context.draw(cgImage, in: rect)
            return true
        }
        guard didDraw else { return nil }
        let alphas = stride(from: 3, to: rgba.count, by: 4).map { rgba[$0] }
        return AlphaMask(width: size, height: size, alphas: alphas)
    }

    /// `NSCache` is thread-safe but not marked `Sendable`.
    private final class Storage: @unchecked Sendable {
        let cache = NSCache<NSString, Box>()
    }

    /// `NSCache` stores objects.
    private final class Box: Sendable {
        let mask: AlphaMask

        init(_ mask: AlphaMask) {
            self.mask = mask
        }
    }
}
