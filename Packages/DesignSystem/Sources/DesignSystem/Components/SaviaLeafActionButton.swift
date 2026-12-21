import SwiftUI

/// Botón táctil con silueta asimétrica de hoja botánica, brillo de nervio central
/// y relieve 3D sólido que se hunde al pulsar. Área táctil ≥ 44×44 pt y alto contraste AA.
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

    private var leafShape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: 6,
            bottomLeadingRadius: 22,
            bottomTrailingRadius: 6,
            topTrailingRadius: 22,
            style: .continuous
        )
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
            .padding(.horizontal, SaviaSpacing.md + 4)
            .padding(.vertical, SaviaSpacing.sm)
            .frame(minWidth: SaviaTouchTarget.minSize, minHeight: SaviaTouchTarget.minSize)
            .background {
                ZStack {
                    LinearGradient(
                        colors: isSecondary
                            ? [SaviaColor.surface, SaviaColor.surfaceSubtle]
                            : [SaviaColor.leafHighlight, SaviaColor.primary],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )

                    if showLeafAccent && !isSecondary {
                        // Nervio central sutil que sugiere la hoja sin restar legibilidad al texto
                        LinearGradient(
                            colors: [
                                Color.clear,
                                Color.white.opacity(0.20),
                                Color.clear,
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        .frame(height: 2)
                        .rotationEffect(.degrees(-8))
                        .allowsHitTesting(false)
                    }
                }
                .clipShape(leafShape)
            }
            .overlay {
                leafShape
                    .strokeBorder(
                        isSecondary ? SaviaColor.borderStrong : SaviaColor.primaryDepth,
                        lineWidth: SaviaBorder.standard
                    )
            }
            .contentShape(leafShape)
        }
        .buttonStyle(SaviaLeafPressStyle(
            shape: leafShape,
            depthColor: isSecondary ? SaviaColor.borderStrong : SaviaColor.primaryDepth,
            reduceMotion: reduceMotion
        ))
        .padding(.bottom, 3)
    }
}

private struct SaviaLeafPressStyle: ButtonStyle {
    let shape: UnevenRoundedRectangle
    let depthColor: Color
    let reduceMotion: Bool

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed && !reduceMotion
        return configuration.label
            .background {
                shape
                    .fill(depthColor)
                    .offset(y: pressed ? 0 : 3)
            }
            .offset(y: pressed ? 3 : 0)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.08), value: configuration.isPressed)
    }
}
