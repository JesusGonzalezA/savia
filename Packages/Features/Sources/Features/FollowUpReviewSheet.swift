import DesignSystem
import Domain
import SwiftUI

struct FollowUpReviewSheet: View {
    let store: GardenStore
    let record: DiagnosisRecord
    let onStartNewDiagnosis: () -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var controlPhotoData: Data?
    @State private var showingReschedule = false
    @State private var selectedDays = 5

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: SaviaSpacing.lg) {
                        Text("Evolución de \(store.displayName(forPlantID: record.plantID))")
                            .font(SaviaTypography.title)
                            .foregroundStyle(SaviaColor.text)

                        Text(record.result.primaryHypothesis)
                            .font(SaviaTypography.subhead)
                            .foregroundStyle(SaviaColor.textMuted)

                        HStack(spacing: SaviaSpacing.md) {
                            comparisonSlot(title: "Inicial", isFilled: record.initialPhotoData != nil)
                            comparisonSlot(title: "Control", isFilled: controlPhotoData != nil)
                        }

                        SaviaButton(
                            controlPhotoData == nil ? "Añadir foto de control" : "Cambiar foto de control",
                            variant: .secondary,
                            icon: "camera",
                            fullWidth: true
                        ) {
                            controlPhotoData = Data([0xFF, 0xD8, 0xFF, 0xDA, 0x00, 0x02, 0xAA, 0xFF, 0xD9])
                        }

                        if showingReschedule {
                            SaviaCard(isCompact: true) {
                                VStack(alignment: .leading, spacing: SaviaSpacing.sm) {
                                    Text("Reprogramar revisión")
                                        .font(SaviaTypography.bodyStrong)
                                        .foregroundStyle(SaviaColor.text)

                                    HStack(spacing: SaviaSpacing.xs) {
                                        ForEach(DiagnosisRecord.allowedFollowUpDays, id: \.self) { days in
                                            SaviaChip("\(days) días", isSelected: selectedDays == days) {
                                                selectedDays = days
                                            }
                                        }
                                    }

                                    HStack(spacing: SaviaSpacing.sm) {
                                        SaviaButton("Guardar nueva fecha", size: .compact) {
                                            Task {
                                                try? await store.rescheduleFollowUp(
                                                    diagnosisID: record.id,
                                                    days: selectedDays,
                                                    controlPhotoData: controlPhotoData
                                                )
                                                dismiss()
                                            }
                                        }
                                        SaviaButton("Nuevo diagnóstico", variant: .ghost, size: .compact) {
                                            dismiss()
                                            onStartNewDiagnosis()
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .padding(SaviaSpacing.lg)
                }

                VStack(spacing: 0) {
                    Divider()
                    VStack(spacing: SaviaSpacing.sm) {
                        SaviaButton("Está recuperada", icon: "checkmark", fullWidth: true) {
                            Task {
                                try? await store.resolveFollowUp(
                                    diagnosisID: record.id,
                                    controlPhotoData: controlPhotoData
                                )
                                dismiss()
                            }
                        }
                        if !showingReschedule {
                            SaviaButton("Todavía no mejora", variant: .secondary, fullWidth: true) {
                                showingReschedule = true
                            }
                        }
                    }
                    .padding(.horizontal, SaviaSpacing.lg)
                    .padding(.vertical, SaviaSpacing.sm)
                }
                .background(SaviaColor.bg)
            }
            .background(SaviaColor.bg)
            .navigationTitle("Seguimiento")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cerrar") { dismiss() }
                }
            }
        }
    }

    private func comparisonSlot(title: String, isFilled: Bool) -> some View {
        SaviaCard(isCompact: true, isSubtle: !isFilled) {
            VStack(spacing: SaviaSpacing.sm) {
                Image(systemName: isFilled ? "photo.fill" : "camera")
                    .font(SaviaTypography.title)
                    .foregroundStyle(isFilled ? SaviaColor.primary : SaviaColor.textMuted)
                    .frame(height: 60)
                    .accessibilityHidden(true)
                Text(title)
                    .font(SaviaTypography.caption)
                    .foregroundStyle(SaviaColor.text)
            }
            .frame(maxWidth: .infinity)
        }
    }
}
