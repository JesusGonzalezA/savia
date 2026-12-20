import SwiftUI

/// Fila accesible con título, subtítulo opcional e interruptor nativo con acento Savia.
public struct SaviaToggle: View {
    private let title: String
    private let subtitle: String?
    @Binding private var isOn: Bool

    public init(
        _ title: String,
        subtitle: String? = nil,
        isOn: Binding<Bool>
    ) {
        self.title = title
        self.subtitle = subtitle
        self._isOn = isOn
    }

    public var body: some View {
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                Text(title)
                    .font(SaviaTypography.bodyStrong)
                    .foregroundStyle(SaviaColor.text)
                if let subtitle {
                    Text(subtitle)
                        .font(SaviaTypography.subhead)
                        .foregroundStyle(SaviaColor.textMuted)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .tint(SaviaColor.primary)
        .frame(minHeight: SaviaTouchTarget.minSize)
    }
}

#Preview {
    @Previewable @State var enabled = true
    SaviaCard(isCompact: true) {
        SaviaToggle(
            "Ajustar riego automáticamente",
            subtitle: "Pasa de cada 7 a cada 10 días en invierno",
            isOn: $enabled
        )
    }
    .padding()
    .background(SaviaColor.bg)
}
