import CoreGraphics

/// Every size, spacing and timing the PDF gives, in one place (PDF §3 "Touch targets and layout",
/// "Buttons" and "Motion"; §5 for per-screen sizes). Feature code uses these instead of number literals,
/// and `make design-check` catches numeric paddings outside `DesignSystem/`.
enum Metrics {
    // MARK: Touch targets and layout (PDF §3)

    /// Height of primary buttons: "at least 64 pt tall".
    static let primaryButtonHeight: CGFloat = 64
    /// Side margin for full-width buttons and content: "full width minus 24 pt margins".
    static let screenMargin: CGFloat = 24
    /// Space between tappable items and between paired buttons: "at least 12 pt".
    static let itemSpacing: CGFloat = 12
    /// Secondary buttons and icon buttons: "at least 56 × 56 pt" (also PDF §11 "Motor").
    static let secondaryButtonSize: CGFloat = 56
    /// Apple's minimum touch target. Nothing tappable may be smaller.
    static let minimumTouchTarget: CGFloat = 44
    /// Keep buttons out of "the bottom 20 pt, the home-indicator zone".
    static let homeIndicatorClearance: CGFloat = 20

    // MARK: Buttons (PDF §3)

    /// "20 pt corner radius".
    static let cornerRadius: CGFloat = 20
    /// "a darker 6 pt 3D bottom edge".
    static let buttonEdgeDepth: CGFloat = 6
    /// "On press: scale to 0.94 with a spring".
    static let pressedScale: CGFloat = 0.94

    // MARK: Component sizes (PDF §2, §5)

    /// iPad: "the content column is capped at 600 pt wide and centered" (§2).
    static let contentColumnMaxWidth: CGFloat = 600
    /// Category and tool buttons: "about 80 × 88 pt" (§5 Screen 4).
    static let categoryButtonSize = CGSize(width: 80, height: 88)
    /// The selected category button "scales to 1.08×" (§5 Screen 4).
    static let selectedCategoryScale: CGFloat = 1.08
    /// The camera button: "round, blue, 72 pt" (§5 Screen 7).
    static let cameraButtonSize: CGFloat = 72
    /// The avatar in the gallery header: "avatar (56 pt)" (§5 Screen 3).
    static let headerAvatarSize: CGFloat = 56
    /// The avatars to choose from: "about 104 pt each" (§5 Screen 2).
    static let pickerAvatarSize: CGFloat = 104
    /// The chosen avatar "grows to 1.2×" (§5 Screen 2).
    static let selectedAvatarScale: CGFloat = 1.2
    /// Width of the marigold ring around a chosen avatar, and the gap inside it.
    static let selectionRingWidth: CGFloat = 4
    /// The avatar choices shrink to this share of ``pickerAvatarSize`` when three don't fit across (iPhone SE).
    static let compactAvatarScale: CGFloat = 0.8
    /// Name fields: "cream pill, 64 pt tall" (§5 Screen 2).
    static let textFieldHeight: CGFloat = 64
    /// Height of the loading bar on Screen 1: "20 pt tall".
    static let loadingBarHeight: CGFloat = 20
    /// Width of the loading bar as a share of the screen width: "70% of the width".
    static let loadingBarWidthFraction: CGFloat = 0.7
    /// Side room around the gallery grid, so a selected tile can lift and grow without being cut.
    static let selectedTileRoom: CGFloat = 8
    /// Inside margin of a gallery tile, around the thumbnail and the name.
    static let tileInset: CGFloat = 6
    /// Side of the hero alebrije on Screen 1, at most.
    static let heroAlebrijeSize: CGFloat = 260
    /// Tallest the Screen 4 preview gets: about 40% of an iPad mini's height (PDF §5 Screen 4). On smaller
    /// screens it takes the room the other rows leave.
    static let builderPreviewMaxHeight: CGFloat = 440
    /// Tallest a part's drawing gets in a Screen 4 option card. With 2 cards on the iPhone, a square drawing
    /// as wide as the card took about 35 pt from the preview on the iPhone SE.
    static let partCardDrawingMaxHeight: CGFloat = 64
    /// Tallest the Screen 5 canvas gets: about 40% of an iPad mini's height (PDF §5 Screen 5). On smaller
    /// screens it takes the room the other rows leave.
    static let decoratorCanvasMaxHeight: CGFloat = 440
    /// Below this much height for its rows, Screen 5 leaves out the title's papel picado. The iPhone SE has about
    /// 480 pt; taller iPhones have 600 pt or more.
    static let decoratorShortHeight: CGFloat = 540
    /// Tallest a picture gets in a Screen 5 tray card (a paint pot, a pattern, a shine or a sticker).
    static let trayPictureMaxHeight: CGFloat = 56

    // MARK: Motion and feedback (PDF §3, §5)

    /// Spring animations "of 0.3 to 0.5 s"; we use the middle.
    static let springDuration: Double = 0.4
    /// Idle breathing: "a 2–3% scale pulse".
    static let breathingScale: CGFloat = 1.025
    /// Toasts disappear "after 3 s" (§5 Screen 7).
    static let toastDuration: Duration = .seconds(3)
}
