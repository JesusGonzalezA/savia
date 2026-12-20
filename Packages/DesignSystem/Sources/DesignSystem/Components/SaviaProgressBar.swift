import SwiftUI

/// Barra lineal de progreso o confianza diagnóstica con valor accesible para VoiceOver.
public struct SaviaProgressBar: View {
    public enum Tone: Sendable {
        case primary
        case water
        case warn
    }

    private let value: Double
    private let tone: Tone
    private let accessibilityLabelText: String

    public init(
        value: Double,
        tone: Tone = .primary,
        label: String = "Progreso"
    ) {
        self.value = min(max(value, 0), 1)
        self.tone = tone
        self.accessibilityLabelText = label
    }

    public var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(SaviaColor.surfaceSubtle)
                Capsule()
                    .fill(fillColor)
                    .frame(width: geometry.size.width * value)
            }
        }
        .frame(height: SaviaSpacing.sm)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabelText)
        .accessibilityValue("\(Int((value * 100).rounded()))%")
    }

    private var fillColor: Color {
        switch tone {
        case .primary: SaviaColor.primary
        case .water: SaviaColor.water
        case .warn: SaviaColor.warn
        }
    }
}

#Preview {
    VStack(spacing: SaviaSpacing.md) {
        SaviaProgressBar(value: 0.86, tone: .primary, label: "Confianza del diagnóstico")
        SaviaProgressBar(value: 0.55, tone: .water, label: "Humedad")
        SaviaProgressBar(value: 0.32, tone: .warn, label: "Probabilidad")
    }
    .padding()
    .background(SaviaColor.bg)
}
