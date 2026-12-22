import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// PNG and JPEG encoding, safe to run off the main actor (PDF §8: "PNG/JPEG encoding and writing in a background
/// task"). Thumbnails are PNG (they keep transparency); photos are JPEG (PDF §7).
///
/// Uses ImageIO directly rather than `UIImage`, so nothing here needs the main thread.
nonisolated enum ImageEncoding {
    /// The JPEG quality photos are saved with: small files without visible blocks.
    static let photoQuality = 0.85

    /// Why an image couldn't be encoded.
    enum EncodingError: Error {
        /// ImageIO refused to encode it.
        case failed
    }

    /// Encodes an image as PNG, keeping transparency.
    /// - Parameter image: The image.
    /// - Returns: The PNG file's bytes.
    /// - Throws: ``EncodingError/failed``.
    static func png(_ image: RenderedImage) throws(EncodingError) -> Data {
        try encode(image.cgImage, type: .png, properties: [:])
    }

    /// Encodes an image as JPEG. Transparent pixels come out black, so photos are rendered opaque.
    /// - Parameters:
    ///   - image: The image.
    ///   - quality: 0 (smallest) to 1 (best).
    /// - Returns: The JPEG file's bytes.
    /// - Throws: ``EncodingError/failed``.
    static func jpeg(_ image: RenderedImage, quality: Double = photoQuality) throws(EncodingError) -> Data {
        try encode(image.cgImage, type: .jpeg, properties: [kCGImageDestinationLossyCompressionQuality: quality])
    }

    private static func encode(_ image: CGImage, type: UTType, properties: [CFString: Any]) throws(EncodingError)
        -> Data
    {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, type.identifier as CFString, 1, nil) else {
            throw .failed
        }
        CGImageDestinationAddImage(destination, image, properties as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { throw .failed }
        return data as Data
    }
}
