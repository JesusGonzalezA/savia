import SwiftUI

/// Tarjeta contenedora estándar y en estado seleccionado de Savia.
public struct SaviaCard<Content: View>: View {
    private let isSelected: Bool
    private let isCompact: Bool
    private let isSubtle: Bool
    private let content: Content

    @Environment(\.colorScheme) private var colorScheme

    public init(
        isSelected: Bool = false,
        isCompact: Bool = false,
        isSubtle: Bool = false,
        @ViewBuilder content: () -> Content
    ) {
        self.isSelected = isSelected
        self.isCompact = isCompact
        self.isSubtle = isSubtle
        self.content = content()
    }

    public var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(isCompact ? SaviaSpacing.md : SaviaSpacing.lg)
            .background(backgroundColor, in: RoundedRectangle(cornerRadius: SaviaRadius.lg, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: SaviaRadius.lg, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: borderWidth)
            }
            .shadow(
                color: shouldShowShadow ? SaviaColor.text.opacity(0.06) : .clear,
                radius: shouldShowShadow ? 10 : 0,
                x: 0,
                y: shouldShowShadow ? 4 : 0
            )
    }

    private var backgroundColor: Color {
        if isSelected {
            return SaviaColor.primaryTint
        }
        return isSubtle ? SaviaColor.surfaceSubtle : SaviaColor.surface
    }

    private var borderColor: Color {
        isSelected ? SaviaColor.primary : SaviaColor.border
    }

    private var borderWidth: CGFloat {
        isSelected ? SaviaBorder.focus : SaviaBorder.standard
    }

    private var shouldShowShadow: Bool {
        colorScheme == .light && !isSubtle
    }
}

#Preview("Claro y Oscuro") {
    VStack(spacing: SaviaSpacing.md) {
        SaviaCard {
            Text("Tarjeta estándar")
                .font(SaviaTypography.bodyStrong)
                .foregroundStyle(SaviaColor.text)
        }
        SaviaCard(isSelected: true) {
            Text("Tarjeta seleccionada")
                .font(SaviaTypography.bodyStrong)
                .foregroundStyle(SaviaColor.text)
        }
        SaviaCard(isCompact: true, isSubtle: true) {
            Text("Tarjeta sutil compacta")
                .font(SaviaTypography.subhead)
                .foregroundStyle(SaviaColor.textMuted)
        }
    }
    .padding()
    .background(SaviaColor.bg)
}
