/// The four places a part can go on an alebrije (PDF §5 Screen 4: Cabeza, Cuerpo, Alas, Cola).
///
/// Raw values appear in saved designs and in `catalog.json` (also as dictionary keys, e.g. a body's `anchors`);
/// don't rename them.
public enum PartSlot: String, Codable, CodingKeyRepresentable, CaseIterable, Hashable, Sendable {
    /// Cabeza.
    case head
    /// Cuerpo. The root part: every other part attaches to one of its anchors (PDF §6).
    case body
    /// Alas. The only optional slot ("Sin alas").
    case wings
    /// Cola.
    case tail
}

/// A pose for ¡A Jugar! (PDF §5 Screen 7). Each body has one art variant per pose (PDF §6).
///
/// Raw values appear in `catalog.json` as the keys of a body's `variants`; don't rename them.
public enum Pose: String, Codable, CodingKeyRepresentable, CaseIterable, Hashable, Sendable {
    /// De pie ("a patitas"), the default pose and the pose stickers are stored in.
    case standing
    /// Sentado.
    case sitting
    /// Volar. Only available when the alebrije has wings.
    case flying
}
