import AlebrijeCore
import CoreGraphics
import Foundation

/// The pixels of a rendered image, for probe tests: 8-bit sRGB, row 0 at the top.
struct RenderedPixels {
    let width: Int
    let height: Int
    private let rgba: [UInt8]

    /// Copies an image's pixels.
    /// - Parameter image: The rendered image.
    init?(_ image: CGImage) {
        width = image.width
        height = image.height
        var buffer = [UInt8](repeating: 0, count: width * height * 4)
        let didDraw = buffer.withUnsafeMutableBytes { bytes -> Bool in
            guard
                let space = CGColorSpace(name: CGColorSpace.sRGB),
                let context = CGContext(
                    data: bytes.baseAddress,
                    width: image.width,
                    height: image.height,
                    bitsPerComponent: 8,
                    bytesPerRow: image.width * 4,
                    space: space,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                )
            else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            return true
        }
        guard didDraw else { return nil }
        rgba = buffer
    }

    /// The pixel at a column and row.
    func pixel(column: Int, row: Int) -> Pixel {
        let index = (row * width + column) * 4
        return Pixel(
            red: Double(rgba[index]), green: Double(rgba[index + 1]), blue: Double(rgba[index + 2]),
            alpha: Double(rgba[index + 3]))
    }

    /// The pixel under an artboard point.
    func pixel(at point: NormalizedPoint) -> Pixel {
        let column = min(width - 1, max(0, Int(point.x * Double(width))))
        let row = min(height - 1, max(0, Int(point.y * Double(height))))
        return pixel(column: column, row: row)
    }

    /// The artboard point at a pixel's center.
    func point(column: Int, row: Int) -> NormalizedPoint {
        NormalizedPoint(x: (Double(column) + 0.5) / Double(width), y: (Double(row) + 0.5) / Double(height))
    }
}

/// One pixel, channels 0…255, alpha premultiplied.
struct Pixel: CustomStringConvertible {
    let red: Double
    let green: Double
    let blue: Double
    let alpha: Double

    /// Whether this is a catalog color seen through the shading: the color times one darkening factor between
    /// 0.7 and 1 (shading multiplies at 20%; the edges of line art darken a little more), within 14 per channel.
    func shows(_ color: RGBA) -> Bool {
        guard alpha > 240 else { return false }
        let expected = [color.red * 255, color.green * 255, color.blue * 255]
        let actual = [red, green, blue]
        let dot = zip(expected, actual).map(*).reduce(0, +)
        let factor = dot / expected.map { $0 * $0 }.reduce(0, +)
        guard (0.7...1.02).contains(factor) else { return false }
        return zip(expected, actual).allSatisfy { abs($0 * factor - $1) <= 14 }
    }

    /// Whether this is white, or white under the shading: opaque, light and gray.
    var isUnpaintedWhite: Bool {
        alpha > 240 && min(red, green, blue) >= 0.75 * 255 && max(red, green, blue) - min(red, green, blue) <= 12
    }

    /// Whether every channel is within `tolerance` of a color.
    func isClose(to color: RGBA, tolerance: Double = 16) -> Bool {
        alpha > 240 && abs(red - color.red * 255) <= tolerance && abs(green - color.green * 255) <= tolerance
            && abs(blue - color.blue * 255) <= tolerance
    }

    var description: String {
        "rgba(\(Int(red)), \(Int(green)), \(Int(blue)), \(Int(alpha)))"
    }
}
