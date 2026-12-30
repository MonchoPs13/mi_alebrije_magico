import AlebrijeCore
import SwiftUI

/// The title at the top of each screen (PDF §5): a string of papel picado above, then the title in the display
/// font, marigold with a cream outline, optionally between two calaveritas.
///
/// ```swift
/// TitleBanner("builder.title", decorations: .calaveritas, identifier: "builder.title")
/// ```
///
/// VoiceOver reads the title once, as a heading; the papel picado and calaveritas are hidden from it.
///
/// A screen short on height (Screen 5 on the iPhone SE) can leave the papel picado out with
/// `showsPapelPicado: false`.
struct TitleBanner: View {
    /// What sits beside the title.
    enum Decorations: Sendable {
        /// Just the title.
        case none
        /// A sugar skull on each side (PDF: "with papel picado and calaveritas").
        case calaveritas
    }

    private let titleKey: LocalizedStringKey
    private let decorations: Decorations
    private let showsPapelPicado: Bool
    private let identifier: String?

    /// Height of the papel picado string.
    static var papelPicadoHeight: CGFloat { 52 }
    /// Size of each calaverita.
    private static var calaveritaSize: CGFloat { 34 }

    /// Creates a banner.
    /// - Parameters:
    ///   - titleKey: The title's key in `Localizable.xcstrings`.
    ///   - decorations: What sits beside the title.
    ///   - showsPapelPicado: Whether the papel picado string sits above the title.
    ///   - identifier: The title's accessibility identifier, for UI tests.
    init(
        _ titleKey: LocalizedStringKey, decorations: Decorations = .none, showsPapelPicado: Bool = true,
        identifier: String? = nil
    ) {
        self.titleKey = titleKey
        self.decorations = decorations
        self.showsPapelPicado = showsPapelPicado
        self.identifier = identifier
    }

    var body: some View {
        VStack(spacing: Metrics.itemSpacing) {
            if showsPapelPicado {
                PapelPicadoView()
                    .frame(height: Self.papelPicadoHeight)
            }
            HStack(spacing: Metrics.itemSpacing) {
                if decorations == .calaveritas {
                    CalaveritaView().frame(width: Self.calaveritaSize, height: Self.calaveritaSize)
                }
                OutlinedTitle(titleKey: titleKey, identifier: identifier)
                if decorations == .calaveritas {
                    CalaveritaView().frame(width: Self.calaveritaSize, height: Self.calaveritaSize)
                }
            }
        }
    }
}

/// The title text: marigold with a cream outline. SwiftUI can't stroke text, so the outline is the same text in
/// cream drawn eight times, nudged in each direction, behind the marigold copy. The copies are hidden from
/// VoiceOver, which reads the title once, as a heading.
private struct OutlinedTitle: View {
    let titleKey: LocalizedStringKey
    let identifier: String?

    /// Outline width, in points.
    private static var outlineWidth: CGFloat { 2 }

    var body: some View {
        ZStack {
            ForEach(0..<8, id: \.self) { index in
                let angle = CGFloat(index) * .pi / 4
                text
                    .foregroundStyle(Color.token(.crema))
                    .offset(x: cos(angle) * Self.outlineWidth, y: sin(angle) * Self.outlineWidth)
                    .accessibilityHidden(true)
            }
            text
                .foregroundStyle(Color.token(.marigold))
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier(identifier ?? "")
        }
    }

    /// One line, shrinking to 60% (about 26 pt from the 44 pt display size, well above the 17 pt minimum)
    /// rather than wrapping. A two-line title took a quarter of the iPhone SE's height on Screen 4.
    private var text: some View {
        Text(titleKey)
            .alebrijeFont(.display)
            .multilineTextAlignment(.center)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
    }
}

/// A small sugar skull drawn with shapes, for title banners. Decoration, hidden from VoiceOver.
struct CalaveritaView: View {
    var body: some View {
        Canvas { context, size in
            CalaveritaDrawing.draw(in: &context, unit: min(size.width, size.height))
        }
        .accessibilityHidden(true)
    }
}

/// Draws a calaverita. Free of actor isolation, so `Canvas` can call it however it renders.
enum CalaveritaDrawing {
    /// Draws the skull in the top-left square of side `unit`.
    /// - Parameters:
    ///   - context: The canvas.
    ///   - unit: The square's side.
    static func draw(in context: inout GraphicsContext, unit: CGFloat) {
        let bone = GraphicsContext.Shading.color(Color.token(.crema))
        let dark = GraphicsContext.Shading.color(Color.token(.bgNightDeep))
        let skull = CGRect(x: unit * 0.1, y: 0, width: unit * 0.8, height: unit * 0.72)
        let jaw = CGRect(x: unit * 0.28, y: unit * 0.55, width: unit * 0.44, height: unit * 0.38)
        context.fill(Path(ellipseIn: skull), with: bone)
        context.fill(Path(roundedRect: jaw, cornerRadius: unit * 0.1), with: bone)
        for eyeX: CGFloat in [0.36, 0.64] {
            let eye = CGRect(x: unit * (eyeX - 0.12), y: unit * 0.26, width: unit * 0.24, height: unit * 0.24)
            context.fill(Path(ellipseIn: eye), with: dark)
            let flower = eye.insetBy(dx: unit * 0.07, dy: unit * 0.07)
            context.fill(Path(ellipseIn: flower), with: .color(Color.token(.rosaMexicano)))
        }
        var nose = Path()
        nose.move(to: CGPoint(x: unit * 0.5, y: unit * 0.52))
        nose.addLine(to: CGPoint(x: unit * 0.45, y: unit * 0.62))
        nose.addLine(to: CGPoint(x: unit * 0.55, y: unit * 0.62))
        nose.closeSubpath()
        context.fill(nose, with: dark)
        for index in 0..<4 {
            let toothX = unit * (0.36 + CGFloat(index) * 0.093)
            var tooth = Path()
            tooth.move(to: CGPoint(x: toothX, y: unit * 0.74))
            tooth.addLine(to: CGPoint(x: toothX, y: unit * 0.88))
            context.stroke(tooth, with: dark, lineWidth: max(1, unit * 0.03))
        }
    }
}

#Preview {
    VStack {
        TitleBanner("app.name", decorations: .calaveritas)
        Spacer()
    }
    .padding(.horizontal, Metrics.screenMargin)
    .background(NightBackground())
}
