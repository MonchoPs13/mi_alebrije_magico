import AlebrijeCore
import SwiftUI

extension View {
    /// Lays a screen out the way every screen is laid out (PDF §2): content at most 600 pt wide and centered, over
    /// the night background. On an iPhone the column is the whole width; on an iPad the sides show the night
    /// background with stars and a string of papel picado.
    ///
    /// ```swift
    /// VStack { … }.contentColumn(glowAt: .center)
    /// ```
    ///
    /// The column doesn't add side margins; content inside it uses `Metrics.screenMargin`.
    /// - Parameter glowCenter: Where the background's warm glow goes (see ``NightBackground``), or `nil`.
    /// - Returns: The screen.
    func contentColumn(glowAt glowCenter: UnitPoint? = nil) -> some View {
        frame(maxWidth: Metrics.contentColumnMaxWidth)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                ZStack {
                    NightBackground(glowAt: glowCenter)
                    ColumnSides().ignoresSafeArea()
                }
            }
    }
}

/// The decoration on both sides of the column, shown only when the screen is wider than the column (iPad):
/// scattered stars and a string of papel picado on each side.
private struct ColumnSides: View {
    var body: some View {
        GeometryReader { proxy in
            let sideWidth = (proxy.size.width - Metrics.contentColumnMaxWidth) / 2
            if sideWidth > Metrics.screenMargin {
                ZStack(alignment: .top) {
                    Canvas { context, size in
                        StarfieldDrawing.draw(in: &context, size: size, sideWidth: sideWidth)
                    }
                    HStack(spacing: 0) {
                        PapelPicadoView().frame(width: sideWidth)
                        Spacer(minLength: 0)
                        PapelPicadoView().frame(width: sideWidth)
                    }
                    .frame(height: TitleBanner.papelPicadoHeight)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

/// Scatters small cream stars over both sides of the column. Positions come from a fixed sequence, so they
/// don't move between redraws. Free of actor isolation, so `Canvas` can call it however it renders.
enum StarfieldDrawing {
    /// Number of stars on each side.
    static let starsPerSide = 26

    /// Draws the stars.
    /// - Parameters:
    ///   - context: The canvas.
    ///   - size: The canvas size.
    ///   - sideWidth: Width of each side band.
    static func draw(in context: inout GraphicsContext, size: CGSize, sideWidth: CGFloat) {
        let goldenRatio = 0.618_033_988_75
        for index in 0..<(starsPerSide * 2) {
            let fractionX = CGFloat((Double(index) * goldenRatio).truncatingRemainder(dividingBy: 1))
            let fractionY = CGFloat(
                (Double(index) * goldenRatio * goldenRatio + 0.31).truncatingRemainder(dividingBy: 1))
            let left = index.isMultiple(of: 2)
            let x = left ? fractionX * sideWidth : size.width - sideWidth + fractionX * sideWidth
            let radius = CGFloat(1 + index % 3)
            let star = CGRect(x: x - radius, y: fractionY * size.height - radius, width: radius * 2, height: radius * 2)
            let opacity = 0.25 + Double(index % 4) * 0.12
            context.fill(Path(ellipseIn: star), with: .color(Color.token(.crema).opacity(opacity)))
        }
    }
}
