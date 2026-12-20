import SwiftUI

/// Hueco guiado de captura de foto para el paso 2 del flujo Doctor.
public struct SaviaPhotoSlot<Preview: View>: View {
    private let title: String
    private let hint: String
    private let isOptional: Bool
    private let isFilled: Bool
    private let action: () -> Void
    private let preview: Preview

    public init(
        title: String,
        hint: String,
        isOptional: Bool = false,
        isFilled: Bool,
        action: @escaping () -> Void,
        @ViewBuilder preview: () -> Preview
    ) {
        self.title = title
        self.hint = hint
        self.isOptional = isOptional
        self.isFilled = isFilled
        self.action = action
        self.preview = preview()
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: SaviaSpacing.md) {
                ZStack {
                    RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
                        .fill(isFilled ? SaviaColor.primaryTint : SaviaColor.surfaceSubtle)

                    if isFilled {
                        preview
                            .clipShape(RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous))
                    } else {
                        Image(systemName: "camera")
                            .font(SaviaTypography.title)
                            .foregroundStyle(SaviaColor.textMuted)
                    }
                }
                .frame(width: 64, height: 64)
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                    HStack(spacing: SaviaSpacing.sm) {
                        Text(title)
                            .font(SaviaTypography.bodyStrong)
                            .foregroundStyle(SaviaColor.text)
                        Spacer(minLength: SaviaSpacing.xs)
                        statusBadge
                    }

                    Text(hint)
                        .font(SaviaTypography.subhead)
                        .foregroundStyle(SaviaColor.textMuted)
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(SaviaSpacing.md)
            .frame(maxWidth: .infinity, minHeight: 84, alignment: .leading)
            .background(
                SaviaColor.surface,
                in: RoundedRectangle(cornerRadius: SaviaRadius.md, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: SaviaRadius.md, style: .continuous)
                    .strokeBorder(
                        isFilled ? SaviaColor.primary : SaviaColor.borderStrong,
                        style: StrokeStyle(
                            lineWidth: SaviaBorder.emphasis,
                            dash: isFilled ? [] : [6, 4]
                        )
                    )
            }
            .contentShape(RoundedRectangle(cornerRadius: SaviaRadius.md, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title). \(hint)")
        .accessibilityValue(isFilled ? "Foto añadida" : (isOptional ? "Sin foto, opcional" : "Sin foto, recomendada"))
        .accessibilityHint(isFilled ? "Pulsa para cambiar o quitar la foto" : "Pulsa para añadir una foto")
    }

    @ViewBuilder
    private var statusBadge: some View {
        if isFilled {
            SaviaBadge("Añadida", tone: .primary, icon: "checkmark")
        } else {
            SaviaBadge(isOptional ? "Opcional" : "Recomendada", tone: .neutral)
        }
    }
}

public extension SaviaPhotoSlot where Preview == Image {
    /// Inicializador de conveniencia que muestra un icono de confirmación cuando `isFilled` es verdadero.
    init(
        title: String,
        hint: String,
        isOptional: Bool = false,
        isFilled: Bool,
        action: @escaping () -> Void
    ) {
        self.init(
            title: title,
            hint: hint,
            isOptional: isOptional,
            isFilled: isFilled,
            action: action
        ) {
            Image(systemName: "photo.fill")
        }
    }
}

#Preview {
    VStack(spacing: SaviaSpacing.md) {
        SaviaPhotoSlot(
            title: "Plano general",
            hint: "Planta entera, maceta y luz de la estancia",
            isFilled: true
        ) {}
        SaviaPhotoSlot(
            title: "Tierra y tallos",
            hint: "Base del tallo y estado del sustrato",
            isOptional: true,
            isFilled: false
        ) {}
    }
    .padding()
    .background(SaviaColor.bg)
}
