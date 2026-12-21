import DesignSystem
import Domain
import SwiftUI
#if os(iOS)
import PhotosUI
#endif

struct FollowUpReviewSheet: View {
    let store: GardenStore
    let record: DiagnosisRecord
    let onStartNewDiagnosis: () -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var controlPhotoData: Data?
    @State private var showingReschedule = false
    @State private var selectedDays = 5
    #if os(iOS)
    @State private var controlPickerItem: PhotosPickerItem?
    @State private var showingCamera = false
    @State private var cameraNotice: String?
    #endif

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

                        #if os(iOS)
                        if let cameraNotice {
                            SaviaBanner(
                                variant: .warning,
                                title: "Cámara no disponible",
                                message: cameraNotice,
                                icon: "camera.badge.ellipsis"
                            )
                        }

                        SaviaButton(
                            "Hacer foto con la cámara",
                            icon: "camera.fill",
                            fullWidth: true
                        ) {
                            cameraNotice = nil
                            switch CameraAvailability.status() {
                            case .available:
                                showingCamera = true
                            case .denied:
                                cameraNotice = "Activa el permiso de cámara para Savia en los Ajustes del iPhone o elige una foto de galería."
                            case .unavailable:
                                cameraNotice = "Este dispositivo no tiene cámara disponible. Elige una foto de galería."
                            }
                        }

                        PhotosPicker(selection: $controlPickerItem, matching: .images, photoLibrary: .shared()) {
                            HStack(spacing: SaviaSpacing.sm) {
                                Image(systemName: "photo.on.rectangle")
                                    .accessibilityHidden(true)
                                Text("Elegir foto de galería")
                                    .font(SaviaTypography.bodyStrong)
                            }
                            .foregroundStyle(SaviaColor.text)
                            .frame(maxWidth: .infinity, minHeight: SaviaTouchTarget.buttonHeight)
                            .background(SaviaColor.surfaceSubtle, in: Capsule())
                            .overlay {
                                Capsule()
                                    .strokeBorder(SaviaColor.border, lineWidth: SaviaBorder.standard)
                            }
                        }
                        #endif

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
            #if os(iOS)
            .onChange(of: controlPickerItem) { _, newItem in
                guard let newItem else { return }
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self) {
                        let normalized = await Task.detached(priority: .userInitiated) {
                            PhotoNormalizer.normalizeToJPEG(data)
                        }.value
                        controlPhotoData = normalized
                    }
                    controlPickerItem = nil
                }
            }
            .fullScreenCover(isPresented: $showingCamera) {
                CameraPickerView { capturedJPEG in
                    controlPhotoData = capturedJPEG
                }
                .ignoresSafeArea()
            }
            #endif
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
