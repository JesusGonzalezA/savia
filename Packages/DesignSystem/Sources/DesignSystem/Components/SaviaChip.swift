import SwiftUI

/// Chip informativo o de filtro interactivo. Cuando es interactivo garantiza un área táctil mínima de 44 pt.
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
                chipContent
                    .frame(minWidth: SaviaTouchTarget.minSize, minHeight: SaviaTouchTarget.minSize)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        } else {
            chipContent
                .accessibilityElement(children: .combine)
        }
    }

    private var chipContent: some View {
        HStack(spacing: SaviaSpacing.xs) {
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
        .background(
            isSelected ? SaviaColor.primary : SaviaColor.surfaceSubtle,
            in: Capsule()
        )
        .overlay {
            Capsule()
                .strokeBorder(
                    isSelected ? SaviaColor.primary : SaviaColor.border,
                    lineWidth: SaviaBorder.standard
                )
        }
    }
}

#Preview {
    HStack(spacing: SaviaSpacing.sm) {
        SaviaChip("Todas", isSelected: true) {}
        SaviaChip("Salón", icon: "house") {}
        SaviaChip("Sur", icon: "safari")
    }
    .padding()
    .background(SaviaColor.bg)
}
