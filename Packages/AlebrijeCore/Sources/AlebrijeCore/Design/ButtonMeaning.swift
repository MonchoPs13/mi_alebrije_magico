import Foundation

/// What a button does, which decides its color.
///
/// PDF §3: "Each button color always means the same thing, so children learn the app without reading."
/// Screens pick a meaning, never a color.
public enum ButtonMeaning: CaseIterable, Sendable {
    /// Move forward or finish: "+ Crear Alebrije", "Siguiente", "Terminar", "¡A crear!".
    case advance
    /// Go back, leave, or destroy: "Anterior", "Atrás", "Salir", "Borrar".
    case back
    /// Play: "¡A Jugar!".
    case play
    /// Save: "¡Guardar!".
    case save
    /// Photos: "Mis Fotos", "Tomar nueva foto", the camera button.
    case photos

    /// The button's fill color.
    public var fill: ColorToken {
        switch self {
        case .advance: .verdeAvanzar
        case .back: .rojoRegresar
        case .play: .moradoJugar
        case .save: .coralGuardar
        case .photos: .azulFotos
        }
    }

    /// The color of the button's label and icon.
    public var label: ColorToken { fill.label }
}
