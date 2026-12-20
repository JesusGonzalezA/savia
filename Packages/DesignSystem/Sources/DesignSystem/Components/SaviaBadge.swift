import SwiftUI

/// Etiqueta de estado con tono semántico, texto obligatorio e icono SF Symbol opcional.
public struct SaviaBadge: View {
    public enum Tone: Sendable {
        case primary
        case water
        case warn
        case danger
        case neutral
    }

    private let label: String
    private let tone: Tone
    private let icon: String?
    private let showDot: Bool

    public init(
        _ label: String,
        tone: Tone = .primary,
        icon: String? = nil,
        showDot: Bool = false
    ) {
        self.label = label
        self.tone = tone
        self.icon = icon
        self.showDot = showDot
    }

    public var body: some View {
        HStack(spacing: SaviaSpacing.xs) {
            if showDot {
                Circle()
                    .fill(foregroundColor)
                    .frame(width: 7, height: 7)
                    .accessibilityHidden(true)
            }
            if let icon {
                Image(systemName: icon)
                    .font(SaviaTypography.caption)
                    .accessibilityHidden(true)
            }
            Text(label)
                .font(SaviaTypography.caption)
        }
        .foregroundStyle(foregroundColor)
        .padding(.horizontal, SaviaSpacing.md)
        .padding(.vertical, SaviaSpacing.xs)
        .background(backgroundColor, in: Capsule())
        .accessibilityElement(children: .combine)
    }

    private var foregroundColor: Color {
        switch tone {
        case .primary: SaviaColor.primary
        case .water: SaviaColor.water
        case .warn: SaviaColor.warn
        case .danger: SaviaColor.danger
        case .neutral: SaviaColor.textMuted
        }
    }

    private var backgroundColor: Color {
        switch tone {
        case .primary: SaviaColor.primaryTint
        case .water: SaviaColor.waterTint
        case .warn: SaviaColor.warnTint
        case .danger: SaviaColor.dangerTint
        case .neutral: SaviaColor.surfaceSubtle
        }
    }
}

#Preview {
    VStack(spacing: SaviaSpacing.sm) {
        SaviaBadge("86% confianza", tone: .primary, icon: "checkmark")
        SaviaBadge("350 ml", tone: .water, icon: "drop.fill")
        SaviaBadge("Gravedad media", tone: .warn, showDot: true)
        SaviaBadge("Tóxica", tone: .danger, icon: "exclamationmark.triangle.fill")
        SaviaBadge("Opcional", tone: .neutral)
    }
    .padding()
    .background(SaviaColor.bg)
}
