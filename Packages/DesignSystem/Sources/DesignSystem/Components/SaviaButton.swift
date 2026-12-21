import SwiftUI

/// Estilo táctil con relieve 3D tipo Duolingo que se hunde al pulsar.
/// Respeta la preferencia de accesibilidad Reducir movimiento.
private struct SaviaTactileButtonStyle: ButtonStyle {
    let depth: CGFloat
    let depthColor: Color?
    let cornerRadius: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed && !reduceMotion
        return configuration.label
            .background {
                if let depthColor {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(depthColor)
                        .offset(y: pressed ? 0 : depth)
                }
            }
            .offset(y: pressed ? depth : 0)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.08), value: configuration.isPressed)
    }
}

/// Botón táctil de Savia con relieve inferior sólido, área táctil ≥ 44×44 pt y soporte Dynamic Type.
public struct SaviaButton: View {
    public enum Variant: Sendable {
        case primary
        case secondary
        case ghost
        case destructive
    }

    public enum Size: Sendable {
        case regular
        case compact

        var minHeight: CGFloat {
            switch self {
            case .regular: SaviaTouchTarget.buttonHeight
            case .compact: SaviaTouchTarget.minSize
            }
        }

        var horizontalPadding: CGFloat {
            switch self {
            case .regular: SaviaSpacing.lg
            case .compact: SaviaSpacing.md
            }
        }

        var font: Font {
            switch self {
            case .regular: SaviaTypography.bodyStrong
            case .compact: SaviaTypography.subhead.weight(.bold)
            }
        }
    }

    private let title: String
    private let variant: Variant
    private let size: Size
    private let icon: String?
    private let fullWidth: Bool
    private let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    public init(
        _ title: String,
        variant: Variant = .primary,
        size: Size = .regular,
        icon: String? = nil,
        fullWidth: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.variant = variant
        self.size = size
        self.icon = icon
        self.fullWidth = fullWidth
        self.action = action
    }

    public var body: some View {
        let depth: CGFloat = variant == .ghost ? 0 : SaviaDepth.button
        Button(action: action) {
            HStack(spacing: SaviaSpacing.sm) {
                if let icon {
                    Image(systemName: icon)
                        .font(size.font)
                        .accessibilityHidden(true)
                }
                Text(title)
                    .font(size.font)
                    .multilineTextAlignment(.center)
            }
            .foregroundStyle(foregroundColor)
            .padding(.horizontal, size.horizontalPadding)
            .padding(.vertical, SaviaSpacing.sm)
            .frame(
                minWidth: SaviaTouchTarget.minSize,
                maxWidth: fullWidth ? .infinity : nil,
                minHeight: size.minHeight
            )
            .background(backgroundColor, in: RoundedRectangle(cornerRadius: SaviaRadius.md, style: .continuous))
            .overlay {
                if let borderColor {
                    RoundedRectangle(cornerRadius: SaviaRadius.md, style: .continuous)
                        .strokeBorder(borderColor, lineWidth: SaviaBorder.emphasis)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: SaviaRadius.md, style: .continuous))
        }
        .buttonStyle(
            SaviaTactileButtonStyle(
                depth: depth,
                depthColor: depthColor,
                cornerRadius: SaviaRadius.md
            )
        )
        .padding(.bottom, depth)
        .opacity(isEnabled ? 1 : 0.45)
    }

    private var foregroundColor: Color {
        switch variant {
        case .primary: SaviaColor.onPrimary
        case .secondary: SaviaColor.text
        case .ghost: SaviaColor.primary
        case .destructive: SaviaColor.danger
        }
    }

    private var backgroundColor: Color {
        switch variant {
        case .primary: SaviaColor.primary
        case .secondary: SaviaColor.surface
        case .ghost: .clear
        case .destructive: SaviaColor.dangerTint
        }
    }

    private var depthColor: Color? {
        switch variant {
        case .primary: SaviaColor.primaryDepth
        case .secondary: SaviaColor.borderStrong
        case .ghost: nil
        case .destructive: SaviaColor.dangerDepth.opacity(0.45)
        }
    }

    private var borderColor: Color? {
        switch variant {
        case .primary: nil
        case .secondary: SaviaColor.borderStrong
        case .ghost: SaviaColor.primary
        case .destructive: SaviaColor.danger.opacity(0.35)
        }
    }
}
