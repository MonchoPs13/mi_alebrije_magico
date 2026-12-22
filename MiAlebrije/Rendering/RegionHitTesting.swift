import AlebrijeCore
import CoreGraphics

extension RegionHitTester {
    /// The region under a touch on an ``AlebrijeView``, in the view's own coordinates (PDF §6 "On tap").
    ///
    /// ```swift
    /// AlebrijeView(config: config, pose: pose)
    ///     .onTapGesture { location in
    ///         let key = RegionHitTester.region(at: location, side: side, in: alebrije, pose: pose)
    ///     }
    /// ```
    ///
    /// Masks come from the cache; call `MaskCache.prepare(for:pose:)` when the screen appears so the first tap
    /// doesn't build them.
    /// - Parameters:
    ///   - location: The touch, top-left origin, in the view's coordinates.
    ///   - side: The view's width and height in points.
    ///   - alebrije: The resolved design the view draws.
    ///   - pose: The pose it's drawn in.
    ///   - masks: Where masks come from.
    /// - Returns: The region, or `nil` for empty space, a bare outline or an empty view.
    static func region(
        at location: CGPoint,
        side: CGFloat,
        in alebrije: ResolvedAlebrije,
        pose: Pose,
        masks: MaskCache = .shared
    ) -> RegionKey? {
        guard side > 0 else { return nil }
        return region(at: NormalizedPoint(location, side: side), in: alebrije, pose: pose) { asset, layer in
            masks.mask(asset: asset, layer: layer)
        }
    }
}
