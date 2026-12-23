import AlebrijeCore
import SwiftUI

/// A developer screen to try the renderer by hand and from UI tests (SPEC-rendering §2.8).
///
/// A large ``AlebrijeView`` on top; below it, choices for each part (plus "Sin alas"), the pose, a color, pattern
/// and shine, and switches for animation and stickers. Tapping the creature paints the tapped region with the
/// chosen style and shows its key (for example `body.belly`) in the caption `lab.lastRegion`, which
/// `RenderingLabTests` reads. Labels are developer notes, so they aren't localized; part names come from the
/// catalog's strings.
struct RenderingLabScreen: View {
    /// What the caption shows when a tap found no region.
    static let noRegion = "none"
    /// The fixed stickers "Stickers" places: a flower on the torso and a calaverita on the head.
    static let labStickers = [
        Sticker(stickerID: "sticker_cempasuchil", part: .body, position: NormalizedPoint(x: 0.47, y: 0.6)),
        Sticker(stickerID: "sticker_calaverita", part: .head, position: NormalizedPoint(x: 0.62, y: 0.45), scale: 0.8),
    ]

    @Environment(\.catalog) private var catalog
    @State private var config: AlebrijeConfig?
    @State private var pose = Pose.standing
    @State private var colorID: String?
    @State private var patternID: String?
    @State private var shineID: String?
    @State private var animated = true
    @State private var showsStickers = false
    @State private var lastRegion = "—"
    @State private var side: CGFloat = 0

    var body: some View {
        let config = config ?? defaultConfig
        let alebrije = catalog.resolve(config)
        VStack(spacing: Metrics.itemSpacing) {
            // No identifier here: every element under an identifier set on the whole view got the union of the parts'
            // moved squares as its frame (506 × 405 pt for a 272 pt drawing). The UI test finds it by its label.
            AlebrijeView(config: config, pose: pose, animated: animated, showsStickers: showsStickers)
                // Taps go to a plain overlay exactly the size of the artboard. UI tests tap through it
                // (`lab.touchArea`), so their points are fractions of the artboard.
                .overlay {
                    Color.clear
                        .contentShape(Rectangle())
                        .onGeometryChange(for: CGFloat.self) {
                            $0.size.width
                        } action: {
                            side = $0
                        }
                        .onTapGesture(coordinateSpace: .local) { location in paint(at: location, alebrije: alebrije) }
                        .accessibilityElement()
                        .accessibilityLabel(Text(verbatim: "Touch area"))
                        .accessibilityIdentifier("lab.touchArea")
                }
                .frame(maxHeight: 320)
            Text(verbatim: lastRegion)
                .alebrijeFont(.body)
                .foregroundStyle(Color.token(.crema))
                .accessibilityIdentifier("lab.lastRegion")
            ScrollView {
                controls
                    .padding(.horizontal, Metrics.screenMargin)
                    .padding(.bottom, Metrics.screenMargin)
            }
        }
        .contentColumn()
        .task(id: PrepareKey(config: config, pose: pose)) {
            await MaskCache.shared.prepare(for: alebrije, pose: pose)
        }
    }

    private var defaultConfig: AlebrijeConfig {
        AlebrijeConfig(
            headID: catalog.defaultPartID(for: .head), bodyID: catalog.defaultPartID(for: .body),
            wingsID: catalog.defaultPartID(for: .wings), tailID: catalog.defaultPartID(for: .tail))
    }

    // MARK: - Controls

    private var controls: some View {
        VStack(alignment: .leading, spacing: Metrics.itemSpacing) {
            row("Pose") {
                ForEach(Pose.allCases, id: \.self) { option in
                    LabChip(
                        Self.poseName(option), isSelected: pose == option, identifier: "lab.pose.\(option.rawValue)"
                    ) {
                        pose = option
                    }
                }
            }
            row("Color") {
                choices(catalog.colors.map(\.id), selection: $colorID, prefix: "lab.color")
            }
            row("Pattern") {
                choices(catalog.patterns.map(\.id), selection: $patternID, prefix: "lab.pattern")
            }
            row("Shine") {
                choices(catalog.shines.map(\.id), selection: $shineID, prefix: "lab.shine")
            }
            row("Show") {
                LabChip("Animate", isSelected: animated, identifier: "lab.animate") { animated.toggle() }
                LabChip("Stickers", isSelected: showsStickers, identifier: "lab.stickers") { toggleStickers() }
                LabChip("Clear paint", isSelected: false, identifier: "lab.clear") {
                    edit { $0.clearDecoration() }
                    if showsStickers { edit { $0.stickers = Self.labStickers } }
                }
            }
            ForEach(PartSlot.allCases, id: \.self) { slot in
                row(slot.rawValue.capitalized) {
                    ForEach(catalog.parts(in: slot), id: \.id) { part in
                        let current = (config ?? defaultConfig).partID(for: slot)
                        LabChip(
                            Self.name(part.nameKey), isSelected: current == part.id,
                            identifier: "lab.\(slot.rawValue).\(part.id)"
                        ) {
                            edit { $0.replacePart(slot, with: part.id) }
                        }
                    }
                    if slot == .wings {
                        LabChip(
                            "Sin alas", isSelected: (config ?? defaultConfig).wingsID == nil,
                            identifier: "lab.wings.none"
                        ) {
                            edit { $0.replacePart(.wings, with: nil) }
                        }
                    }
                }
            }
        }
    }

    private func row<Chips: View>(_ title: String, @ViewBuilder chips: () -> Chips) -> some View {
        VStack(alignment: .leading, spacing: Metrics.itemSpacing / 2) {
            Text(verbatim: title)
                .alebrijeFont(.caption)
                .foregroundStyle(Color.token(.crema))
            ChipFlow(spacing: Metrics.itemSpacing / 2) {
                chips()
            }
        }
    }

    /// "None" plus one chip per catalog ID, named from the catalog's strings.
    @ViewBuilder
    private func choices(_ ids: [String], selection: Binding<String?>, prefix: String) -> some View {
        LabChip("None", isSelected: selection.wrappedValue == nil, identifier: "\(prefix).none") {
            selection.wrappedValue = nil
        }
        ForEach(ids, id: \.self) { id in
            LabChip(Self.name("catalog.\(id)"), isSelected: selection.wrappedValue == id, identifier: "\(prefix).\(id)")
            {
                selection.wrappedValue = id
            }
        }
    }

    // MARK: - Actions

    private func paint(at location: CGPoint, alebrije: ResolvedAlebrije) {
        guard let key = RegionHitTester.region(at: location, side: side, in: alebrije, pose: pose) else {
            lastRegion = Self.noRegion
            return
        }
        lastRegion = "\(key.part.rawValue).\(key.region)"
        edit { config in
            config.regions[key] = RegionStyle(colorID: colorID, patternID: patternID, shineID: shineID)
        }
    }

    private func toggleStickers() {
        showsStickers.toggle()
        edit { $0.stickers = showsStickers ? Self.labStickers : [] }
    }

    private func edit(_ change: (inout AlebrijeConfig) -> Void) {
        var next = config ?? defaultConfig
        change(&next)
        config = next
    }

    private static func name(_ key: String) -> String {
        Bundle.main.localizedString(forKey: key, value: nil, table: nil)
    }

    private static func poseName(_ pose: Pose) -> String {
        switch pose {
        case .standing: "De pie"
        case .sitting: "Sentado"
        case .flying: "Volar"
        }
    }
}

/// What the mask cache must be ready for.
private struct PrepareKey: Equatable {
    let config: AlebrijeConfig
    let pose: Pose
}

/// A small choice button: marigold when selected (with the selected trait for VoiceOver), night blue otherwise.
private struct LabChip: View {
    let title: String
    let isSelected: Bool
    let identifier: String
    let action: () -> Void

    init(_ title: String, isSelected: Bool, identifier: String, action: @escaping () -> Void) {
        self.title = title
        self.isSelected = isSelected
        self.identifier = identifier
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(verbatim: title)
                .alebrijeFont(.caption)
                .lineLimit(1)
                .padding(.horizontal, Metrics.itemSpacing)
                .frame(minHeight: Metrics.minimumTouchTarget)
        }
        .buttonStyle(AlebrijeButtonStyle(fill: isSelected ? .marigold : .bgNightDeep))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }
}

/// Lays chips out left to right, wrapping to a new line when the width runs out.
private struct ChipFlow: Layout {
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(subviews, width: proposal.width ?? .infinity)
        let width = rows.map(\.width).max() ?? 0
        let height = rows.map(\.height).reduce(0, +) + spacing * CGFloat(max(0, rows.count - 1))
        return CGSize(width: proposal.width ?? width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(subviews, width: bounds.width) {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row {
        var indices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> [Row] {
        var rows: [Row] = []
        var current = Row()
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let needed = current.indices.isEmpty ? size.width : current.width + spacing + size.width
            if needed > width, !current.indices.isEmpty {
                rows.append(current)
                current = Row()
            }
            current.width = current.indices.isEmpty ? size.width : current.width + spacing + size.width
            current.height = max(current.height, size.height)
            current.indices.append(index)
        }
        if !current.indices.isEmpty { rows.append(current) }
        return rows
    }
}
