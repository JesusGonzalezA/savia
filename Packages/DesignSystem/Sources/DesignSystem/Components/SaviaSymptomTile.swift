import SwiftUI

/// Tarjeta seleccionable de síntoma para el paso 1 del flujo Doctor.
/// Comunica selección con icono de verificación, borde y tinte (nunca solo color).
public struct SaviaSymptomTile: View {
    private let title: String
    private let hint: String
    private let icon: String
    private let isSelected: Bool
    private let action: () -> Void

    public init(
        title: String,
        hint: String,
        icon: String,
        isSelected: Bool,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.hint = hint
        self.icon = icon
        self.isSelected = isSelected
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: SaviaSpacing.xs + 1) {
                HStack {
                    Image(systemName: icon)
                        .font(SaviaTypography.bodyStrong)
                        .foregroundStyle(isSelected ? SaviaColor.onPrimary : SaviaColor.primary)
                        .frame(width: 34, height: 34)
                        .background(
                            isSelected ? SaviaColor.primary : SaviaColor.surfaceSubtle,
                            in: RoundedRectangle(cornerRadius: SaviaRadius.xs, style: .continuous)
                        )
                        .accessibilityHidden(true)

                    Spacer()

                    ZStack {
                        Circle()
                            .fill(isSelected ? SaviaColor.primary : .clear)
                        Circle()
                            .strokeBorder(
                                isSelected ? SaviaColor.primary : SaviaColor.borderStrong,
                                lineWidth: SaviaBorder.emphasis
                            )
                        if isSelected {
                            Image(systemName: "checkmark")
                                .font(SaviaTypography.micro.weight(.bold))
                                .foregroundStyle(SaviaColor.onPrimary)
                        }
                    }
                    .frame(width: 22, height: 22)
                    .accessibilityHidden(true)
                }

                Text(title)
                    .font(SaviaTypography.subhead.weight(.semibold))
                    .foregroundStyle(SaviaColor.text)
                    .multilineTextAlignment(.leading)

                Text(hint)
                    .font(SaviaTypography.caption.weight(.regular))
                    .foregroundStyle(SaviaColor.textMuted)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, minHeight: 80, alignment: .topLeading)
            .padding(SaviaSpacing.md)
            .background(
                isSelected ? SaviaColor.primaryTint : SaviaColor.surface,
                in: RoundedRectangle(cornerRadius: SaviaRadius.md, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: SaviaRadius.md, style: .continuous)
                    .strokeBorder(
                        isSelected ? SaviaColor.primary : SaviaColor.border,
                        lineWidth: SaviaBorder.emphasis
                    )
            }
            .contentShape(RoundedRectangle(cornerRadius: SaviaRadius.md, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title). \(hint)")
        .accessibilityValue(isSelected ? "Seleccionado" : "No seleccionado")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}

#Preview {
    HStack(spacing: SaviaSpacing.md) {
        SaviaSymptomTile(
            title: "Hojas amarillas",
            hint: "Desde abajo o bordes",
            icon: "leaf.fill",
            isSelected: true
        ) {}
        SaviaSymptomTile(
            title: "Puntas secas",
            hint: "Bordes crujientes",
            icon: "sun.max",
            isSelected: false
        ) {}
    }
    .padding()
    .background(SaviaColor.bg)
}
