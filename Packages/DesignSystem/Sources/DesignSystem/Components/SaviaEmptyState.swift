import SwiftUI

/// Estado vacío con icono, título, mensaje y acción principal opcional.
public struct SaviaEmptyState: View {
    private let icon: String
    private let title: String
    private let message: String
    private let actionTitle: String?
    private let action: (() -> Void)?

    public init(
        icon: String,
        title: String,
        message: String,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.icon = icon
        self.title = title
        self.message = message
        self.actionTitle = actionTitle
        self.action = action
    }

    public var body: some View {
        VStack(spacing: SaviaSpacing.sm) {
            Image(systemName: icon)
                .font(SaviaTypography.title)
                .foregroundStyle(SaviaColor.primary)
                .frame(width: SaviaTouchTarget.buttonHeight, height: SaviaTouchTarget.buttonHeight)
                .background(
                    SaviaColor.surfaceSubtle,
                    in: RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
                )
                .accessibilityHidden(true)
                .padding(.bottom, SaviaSpacing.xs)

            Text(title)
                .font(SaviaTypography.bodyStrong)
                .foregroundStyle(SaviaColor.text)
                .multilineTextAlignment(.center)

            Text(message)
                .font(SaviaTypography.subhead)
                .foregroundStyle(SaviaColor.textMuted)
                .multilineTextAlignment(.center)

            if let actionTitle, let action {
                SaviaButton(actionTitle, size: .compact, action: action)
                    .padding(.top, SaviaSpacing.sm)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, SaviaSpacing.lg)
        .padding(.vertical, SaviaSpacing.xl)
        .background(
            SaviaColor.surface,
            in: RoundedRectangle(cornerRadius: SaviaRadius.lg, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: SaviaRadius.lg, style: .continuous)
                .strokeBorder(
                    SaviaColor.borderStrong,
                    style: StrokeStyle(lineWidth: SaviaBorder.standard, dash: [6, 4])
                )
        }
    }
}

#Preview {
    SaviaEmptyState(
        icon: "leaf",
        title: "Aún no tienes plantas",
        message: "Añade tu primera planta con la cámara o buscando su especie.",
        actionTitle: "Añadir planta"
    ) {}
    .padding()
    .background(SaviaColor.bg)
}
