import SwiftUI

/// Tarjeta contenedora con borde nítido y relieve sólido inferior tipo Duolingo.
public struct SaviaCard<Content: View>: View {
    private let isSelected: Bool
    private let isCompact: Bool
    private let isSubtle: Bool
    private let content: Content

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
        let depth: CGFloat = isSubtle ? 0 : SaviaDepth.card
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(isCompact ? SaviaSpacing.md : SaviaSpacing.lg)
            .background {
                if depth > 0 {
                    RoundedRectangle(cornerRadius: SaviaRadius.lg, style: .continuous)
                        .fill(depthColor)
                        .offset(y: depth)
                }
            }
            .background(backgroundColor, in: RoundedRectangle(cornerRadius: SaviaRadius.lg, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: SaviaRadius.lg, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: borderWidth)
            }
            .padding(.bottom, depth)
    }

    private var backgroundColor: Color {
        if isSelected { return SaviaColor.primaryTint }
        return isSubtle ? SaviaColor.surfaceSubtle : SaviaColor.surface
    }

    private var borderColor: Color {
        isSelected ? SaviaColor.primary : SaviaColor.border
    }

    private var depthColor: Color {
        isSelected ? SaviaColor.primary : SaviaColor.borderStrong
    }

    private var borderWidth: CGFloat {
        isSelected ? SaviaBorder.focus : SaviaBorder.emphasis
    }
}
