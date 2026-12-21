import SwiftUI

/// Banner contextual táctil con medallón de icono y mensaje claro.
public struct SaviaBanner: View {
    public enum Variant: Sendable {
        case info
        case tip
        case warning
        case danger

        var defaultIcon: String {
            switch self {
            case .info: "info.circle.fill"
            case .tip: "sparkles"
            case .warning: "exclamationmark.triangle.fill"
            case .danger: "exclamationmark.octagon.fill"
            }
        }

        var accessibilityPrefix: String {
            switch self {
            case .info: "Información"
            case .tip: "Consejo"
            case .warning: "Aviso"
            case .danger: "Alerta"
            }
        }

        var foregroundColor: Color {
            switch self {
            case .info: SaviaColor.water
            case .tip: SaviaColor.primary
            case .warning: SaviaColor.warn
            case .danger: SaviaColor.danger
            }
        }

        var backgroundColor: Color {
            switch self {
            case .info: SaviaColor.waterTint
            case .tip: SaviaColor.primaryTint
            case .warning: SaviaColor.warnTint
            case .danger: SaviaColor.dangerTint
            }
        }
    }

    private let variant: Variant
    private let title: String
    private let message: String
    private let icon: String

    public init(
        variant: Variant = .info,
        title: String,
        message: String,
        icon: String? = nil
    ) {
        self.variant = variant
        self.title = title
        self.message = message
        self.icon = icon ?? variant.defaultIcon
    }

    public var body: some View {
        HStack(alignment: .top, spacing: SaviaSpacing.md) {
            Image(systemName: icon)
                .font(SaviaTypography.bodyStrong)
                .foregroundStyle(variant.foregroundColor)
                .frame(width: 34, height: 34)
                .background(SaviaColor.surface.opacity(0.85), in: Circle())
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                Text(title)
                    .font(SaviaTypography.bodyStrong)
                    .foregroundStyle(variant.foregroundColor)
                Text(message)
                    .font(SaviaTypography.subhead)
                    .foregroundStyle(variant.foregroundColor)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, SaviaSpacing.lg)
        .padding(.vertical, SaviaSpacing.md)
        .background(
            variant.backgroundColor,
            in: RoundedRectangle(cornerRadius: SaviaRadius.md, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: SaviaRadius.md, style: .continuous)
                .strokeBorder(variant.foregroundColor.opacity(0.32), lineWidth: SaviaBorder.standard)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(variant.accessibilityPrefix): \(title). \(message)")
    }
}
