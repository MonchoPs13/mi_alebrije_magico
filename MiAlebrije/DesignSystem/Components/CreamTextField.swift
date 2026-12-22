import AlebrijeCore
import SwiftUI

/// The name field (PDF §5 Screen 2 "Pon tu nombre aquí", Screen 6 "Dale un nombre:"): a cream pill 64 pt tall
/// with a pencil, in the body font.
///
/// ```swift
/// CreamTextField("profile.namePrompt", text: $name, identifier: "profile.name")
///     .shake(trigger: emptyNameAttempts)
/// ```
///
/// The whole pill is the touch target: a tap anywhere on it starts typing, because the text line itself is
/// only about 26 pt tall (PDF §3 asks for at least 44 pt).
///
/// It turns off autocorrect, capitalizes each word and shows "Listo" on the return key (PDF §5 Screen 2).
/// Length limits and the word filter belong to `NameValidator`, not the field. What the child types is never
/// logged.
struct CreamTextField: View {
    private let promptKey: LocalizedStringKey
    @Binding private var text: String
    private let identifier: String
    private let onSubmit: () -> Void
    @FocusState private var isFocused: Bool

    /// Creates a field.
    /// - Parameters:
    ///   - promptKey: The prompt's key in `Localizable.xcstrings`, shown while the field is empty and read by
    ///     VoiceOver as the field's label.
    ///   - text: The text.
    ///   - identifier: The accessibility identifier, for UI tests.
    ///   - onSubmit: What happens when the child taps "Listo".
    init(
        _ promptKey: LocalizedStringKey,
        text: Binding<String>,
        identifier: String,
        onSubmit: @escaping () -> Void = {}
    ) {
        self.promptKey = promptKey
        _text = text
        self.identifier = identifier
        self.onSubmit = onSubmit
    }

    var body: some View {
        HStack(spacing: Metrics.itemSpacing) {
            Image(systemName: "pencil")
                .fontWeight(.bold)
                .accessibilityHidden(true)
            TextField(
                text: $text,
                prompt: Text(promptKey).foregroundStyle(Color.token(.bgNightDeep).opacity(0.6))
            ) {
                Text(promptKey)
            }
            .autocorrectionDisabled()
            .textInputAutocapitalization(.words)
            .submitLabel(.done)
            .onSubmit(onSubmit)
            .focused($isFocused)
            .accessibilityIdentifier(identifier)
        }
        .alebrijeFont(.body)
        .foregroundStyle(Color.token(.bgNightDeep))
        .tint(Color.token(.moradoJugar))
        .padding(.horizontal, Metrics.itemSpacing * 1.5)
        .frame(minHeight: Metrics.textFieldHeight)
        .background(Capsule().fill(Color.token(.crema)))
        .contentShape(Capsule())
        .onTapGesture { isFocused = true }
    }
}

#Preview("Name field") {
    @Previewable @State var name = ""
    @Previewable @State var shakes = 0
    VStack(spacing: Metrics.itemSpacing * 2) {
        CreamTextField("profile.namePrompt", text: $name, identifier: "name") { shakes += 1 }
            .shake(trigger: shakes)
    }
    .padding(.horizontal, Metrics.screenMargin)
    .contentColumn()
}
