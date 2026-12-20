import SwiftUI

/// Botón principal de Savia con área táctil mínima de 44×44 pt y soporte completo de Dynamic Type.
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
            case .compact: SaviaTypography.subhead.weight(.semibold)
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
            .background(backgroundColor, in: Capsule())
            .overlay {
                if let borderColor {
                    Capsule()
                        .strokeBorder(borderColor, lineWidth: SaviaBorder.emphasis)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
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
        case .secondary: SaviaColor.surfaceSubtle
        case .ghost: .clear
        case .destructive: SaviaColor.dangerTint
        }
    }

    private var borderColor: Color? {
        switch variant {
        case .primary, .destructive: nil
        case .secondary: SaviaColor.border
        case .ghost: SaviaColor.primary
        }
    }
}

#Preview("Claro") {
    VStack(spacing: SaviaSpacing.md) {
        SaviaButton("Continuar", icon: "checkmark", fullWidth: true) {}
        SaviaButton("Secundario", variant: .secondary, fullWidth: true) {}
        SaviaButton("Historial", variant: .ghost, fullWidth: true) {}
        SaviaButton("Eliminar planta", variant: .destructive, icon: "trash", fullWidth: true) {}
        SaviaButton("Hecho", size: .compact, icon: "checkmark") {}
    }
    .padding()
    .background(SaviaColor.bg)
}

#Preview("Oscuro + Accesibilidad") {
    VStack(spacing: SaviaSpacing.md) {
        SaviaButton("Continuar a fotos", icon: "camera", fullWidth: true) {}
        SaviaButton("Atrás", variant: .ghost, size: .compact) {}
    }
    .padding()
    .background(SaviaColor.bg)
    .preferredColorScheme(.dark)
    .environment(\.dynamicTypeSize, .accessibility2)
}
