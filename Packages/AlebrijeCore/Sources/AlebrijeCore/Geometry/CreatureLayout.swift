/// Where every part of an alebrije sits on the shared artboard in one pose (PDF §6 "Parts and anchors").
///
/// The body is drawn as is. Each other part is moved so its `attach` point lands on the body's anchor for
/// that slot, then turned around that point and nudged by the pose's optional ``AttachmentAdjust``.
/// The renderer applies these transforms when drawing, and inverts them to turn a touch into a point on a
/// part's own artboard for hit-testing.
public struct CreatureLayout: Hashable, Sendable {
    /// The pose this layout is for.
    public let pose: Pose
    /// The parts present, back to front.
    public let drawOrder: [PartSlot]
    private let transforms: [PartSlot: Affine2D]

    /// Lays out an alebrije in a pose.
    /// - Parameters:
    ///   - alebrije: A design resolved against the catalog.
    ///   - pose: The pose to draw.
    public init(_ alebrije: ResolvedAlebrije, pose: Pose) {
        self.pose = pose
        let variant = alebrije.body.variants?[pose]
        var transforms: [PartSlot: Affine2D] = [.body: .identity]
        for slot in [PartSlot.head, .wings, .tail] {
            guard let part = alebrije.part(for: slot) else { continue }
            let attach = part.attach ?? .center
            let anchor = variant?.anchors[slot] ?? attach
            let adjust = variant?.attachments[slot] ?? AttachmentAdjust()
            transforms[slot] = Affine2D.translation(x: anchor.x - attach.x, y: anchor.y - attach.y)
                .concatenating(.rotation(adjust.rotation, around: anchor))
                .concatenating(.translation(x: adjust.offset.x, y: adjust.offset.y))
        }
        self.transforms = transforms
        self.drawOrder = alebrije.body.drawOrder.filter { transforms[$0] != nil }
    }

    /// The parts present, front to back: the order to hit-test a touch in (PDF §6: "from the top part down").
    public var hitTestOrder: [PartSlot] {
        drawOrder.reversed()
    }

    /// The transform from a part's own artboard to the creature's artboard.
    /// - Parameter slot: The part.
    /// - Returns: The transform, or `nil` if the part isn't present ("Sin alas").
    public func transform(for slot: PartSlot) -> Affine2D? {
        transforms[slot]
    }

    /// Converts a point on the creature's artboard, such as a touch, into a part's own artboard.
    /// - Parameters:
    ///   - point: A point on the creature artboard.
    ///   - slot: The part.
    /// - Returns: The point on the part's artboard, or `nil` if the part isn't present.
    public func pointInPart(_ point: NormalizedPoint, slot: PartSlot) -> NormalizedPoint? {
        transforms[slot]?.inverted()?.applying(to: point)
    }
}
