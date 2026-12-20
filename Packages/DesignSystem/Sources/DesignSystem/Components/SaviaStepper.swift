import SwiftUI

/// Indicador de progreso por pasos para el flujo Doctor ("Paso X de 4").
public struct SaviaStepper: View {
    private let currentStep: Int
    private let totalSteps: Int
    private let stepTitle: String

    public init(
        currentStep: Int,
        totalSteps: Int = 4,
        stepTitle: String
    ) {
        self.totalSteps = max(totalSteps, 1)
        self.currentStep = min(max(currentStep, 1), self.totalSteps)
        self.stepTitle = stepTitle
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
            HStack {
                Text("Paso \(currentStep) de \(totalSteps)")
                    .font(SaviaTypography.caption)
                    .foregroundStyle(SaviaColor.textMuted)
                Spacer()
                Text(stepTitle)
                    .font(SaviaTypography.caption)
                    .foregroundStyle(SaviaColor.primary)
            }

            HStack(spacing: SaviaSpacing.xs + 2) {
                ForEach(1...totalSteps, id: \.self) { step in
                    Capsule()
                        .fill(segmentColor(for: step))
                        .frame(height: 5)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Paso \(currentStep) de \(totalSteps): \(stepTitle)")
    }

    private func segmentColor(for step: Int) -> Color {
        if step < currentStep {
            return SaviaColor.primary
        } else if step == currentStep {
            return SaviaColor.accent
        } else {
            return SaviaColor.surfaceSubtle
        }
    }
}

#Preview {
    VStack(spacing: SaviaSpacing.lg) {
        SaviaStepper(currentStep: 1, stepTitle: "Síntomas")
        SaviaStepper(currentStep: 2, stepTitle: "Fotos")
        SaviaStepper(currentStep: 3, stepTitle: "Diagnóstico")
        SaviaStepper(currentStep: 4, stepTitle: "Seguimiento")
    }
    .padding()
    .background(SaviaColor.bg)
}
