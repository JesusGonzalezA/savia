import SwiftUI

/// Botón táctil 100 % sólido decorado en su esquina exterior con la hoja de Monstera ilustrada.
/// Mantiene área táctil ≥ 44×44 pt, alto contraste y nunca tapa el texto con la hoja.
public struct SaviaLeafActionButton: View {
    private let title: String
    private let icon: String?
    private let isSecondary: Bool
    private let showLeafAccent: Bool
    private let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        _ title: String,
        icon: String? = "drop.fill",
        isSecondary: Bool = false,
        showLeafAccent: Bool = true,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.icon = icon
        self.isSecondary = isSecondary
        self.showLeafAccent = showLeafAccent
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: SaviaSpacing.xs + 2) {
                if let icon {
                    Image(systemName: icon)
                        .font(SaviaTypography.caption)
                        .accessibilityHidden(true)
                }
                Text(title)
                    .font(SaviaTypography.subhead.weight(.bold))
                    .lineLimit(1)
            }
            .foregroundStyle(isSecondary ? SaviaColor.text : SaviaColor.onPrimary)
            .padding(.horizontal, SaviaSpacing.md + 2)
            .padding(.vertical, SaviaSpacing.sm)
            .frame(minWidth: SaviaTouchTarget.minSize, minHeight: SaviaTouchTarget.minSize)
            .background(
                LinearGradient(
                    colors: isSecondary
                        ? [SaviaColor.surface, SaviaColor.surfaceSubtle]
                        : [SaviaColor.leafHighlight, SaviaColor.primary],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                in: Capsule()
            )
            .overlay {
                Capsule()
                    .strokeBorder(
                        isSecondary ? SaviaColor.borderStrong : SaviaColor.primaryDepth,
                        lineWidth: SaviaBorder.standard
                    )
            }
            .overlay(alignment: .topTrailing) {
                if showLeafAccent {
                    Image("monstera_leaf", bundle: .module)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 26, height: 18)
                        .rotationEffect(.degrees(-24))
                        .offset(x: 9, y: -7)
                        .shadow(color: .black.opacity(0.24), radius: 2, x: 0, y: 1)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(SaviaLeafPressStyle(
            depthColor: isSecondary ? SaviaColor.borderStrong : SaviaColor.primaryDepth,
            reduceMotion: reduceMotion
        ))
        .padding(.bottom, 3)
        .padding(.trailing, showLeafAccent ? 6 : 0)
    }
}

private struct SaviaLeafPressStyle: ButtonStyle {
    let depthColor: Color
    let reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed && !reduceMotion
        return configuration.label
            .background {
                Capsule()
                    .fill(depthColor)
                    .offset(y: pressed ? 0 : 3)
            }
            .offset(y: pressed ? 3 : 0)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.08), value: configuration.isPressed)
    }
}
