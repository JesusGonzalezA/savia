import SwiftUI

/// Chip informativo o de filtro interactivo con relieve sutil. Área táctil mínima de 44 pt.
public struct SaviaChip: View {
    private let label: String
    private let icon: String?
    private let isSelected: Bool
    private let action: (() -> Void)?

    public init(
        _ label: String,
        icon: String? = nil,
        isSelected: Bool = false,
        action: (() -> Void)? = nil
    ) {
        self.label = label
        self.icon = icon
        self.isSelected = isSelected
        self.action = action
    }

    public var body: some View {
        if let action {
            Button(action: action) {
                chipContent(showDepth: true)
                    .frame(minWidth: SaviaTouchTarget.minSize, minHeight: SaviaTouchTarget.minSize)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        } else {
            chipContent(showDepth: false)
                .accessibilityElement(children: .combine)
        }
    }

    private func chipContent(showDepth: Bool) -> some View {
        let depth: CGFloat = showDepth ? SaviaDepth.chip : 0
        return HStack(spacing: SaviaSpacing.xs) {
            if let icon {
                Image(systemName: icon)
                    .font(SaviaTypography.caption)
                    .accessibilityHidden(true)
            }
            Text(label)
                .font(SaviaTypography.caption)
        }
        .foregroundStyle(isSelected ? SaviaColor.onPrimary : SaviaColor.text)
        .padding(.horizontal, SaviaSpacing.md)
        .padding(.vertical, SaviaSpacing.sm)
        .background {
            if depth > 0 {
                Capsule()
                    .fill(isSelected ? SaviaColor.primaryDepth : SaviaColor.borderStrong)
                    .offset(y: depth)
            }
        }
        .background(
            isSelected ? SaviaColor.primary : SaviaColor.surface,
            in: Capsule()
        )
        .overlay {
            Capsule()
                .strokeBorder(
                    isSelected ? SaviaColor.primary : SaviaColor.borderStrong,
                    lineWidth: SaviaBorder.standard
                )
        }
        .padding(.bottom, depth)
    }
}
