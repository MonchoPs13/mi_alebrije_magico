import AlebrijeCore
import CoreGraphics
import SwiftUI

/// Renders the images the app saves: gallery thumbnails and photos (PDF §6 "Thumbnails", §8 "Images").
///
/// Rendering runs on the main actor, because SwiftUI's `ImageRenderer` does; encoding and writing then happen
/// off it with ``ImageEncoding`` (PDF §8).
///
/// ```swift
/// let image = try ImageExporter.thumbnail(for: config, catalog: catalog)
/// let png = try await Task.detached { try ImageEncoding.png(image) }.value
/// ```
@MainActor
enum ImageExporter {
    /// A thumbnail's width and height in pixels (PDF §6).
    static let thumbnailSide = 512

    /// Why an image couldn't be rendered.
    enum RenderError: Error {
        /// `ImageRenderer` produced nothing, for example for a zero size.
        case nothingRendered
    }

    /// An alebrije's gallery thumbnail: De pie, shine still, on a transparent background.
    /// - Parameters:
    ///   - config: The alebrije.
    ///   - catalog: The catalog to resolve it with.
    /// - Returns: A 512 × 512 image.
    /// - Throws: ``RenderError/nothingRendered``.
    static func thumbnail(for config: AlebrijeConfig, catalog: Catalog) throws(RenderError) -> RenderedImage {
        let side = CGFloat(thumbnailSide)
        let view = AlebrijeView(config: config, pose: .standing, animated: false)
            .frame(width: side, height: side)
            .environment(\.catalog, catalog)
        return try render(view, pixelSize: CGSize(width: side, height: side))
    }

    /// Any view at an exact size in pixels, whatever the screen's scale. The view is laid out at that size in
    /// points and rendered at scale 1, so a 1080 × 1440 photo is exactly 1080 × 1440.
    /// - Parameters:
    ///   - view: What to draw. It is given exactly `pixelSize` to lay out in.
    ///   - pixelSize: The image's size in pixels.
    /// - Returns: The image, transparent where the view draws nothing.
    /// - Throws: ``RenderError/nothingRendered``.
    static func render(_ view: some View, pixelSize: CGSize) throws(RenderError) -> RenderedImage {
        let renderer = ImageRenderer(content: view.frame(width: pixelSize.width, height: pixelSize.height))
        renderer.scale = 1
        renderer.isOpaque = false
        guard let image = renderer.cgImage else { throw .nothingRendered }
        return RenderedImage(cgImage: image)
    }
}

/// A finished image that can be handed to a background task for encoding and writing.
///
/// `@unchecked Sendable`: a `CGImage` never changes after it's made, so sharing it between threads is safe. The
/// wrapper says so to strict concurrency checking whether or not the SDK marks `CGImage` itself as `Sendable`.
struct RenderedImage: @unchecked Sendable {
    /// The pixels.
    let cgImage: CGImage

    /// Width in pixels.
    var width: Int { cgImage.width }
    /// Height in pixels.
    var height: Int { cgImage.height }
}
