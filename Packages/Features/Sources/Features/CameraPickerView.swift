import DesignSystem
import Foundation
import SwiftUI
#if os(iOS)
import AVFoundation
import UIKit
#endif

public enum CameraAccessState: Sendable, Equatable {
    case available
    case unavailable
    case denied
}

public enum CameraAvailability {
    @MainActor
    public static func status() -> CameraAccessState {
        #if os(iOS)
        guard AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) != nil else {
            return .unavailable
        }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .denied, .restricted:
            return .denied
        case .authorized, .notDetermined:
            return .available
        @unknown default:
            return .available
        }
        #else
        return .unavailable
        #endif
    }

    public static func requestAccessIfNeeded() async -> Bool {
        #if os(iOS)
        let current = AVCaptureDevice.authorizationStatus(for: .video)
        switch current {
        case .authorized:
            return true
        case .notDetermined:
            return await AVCaptureDevice.requestAccess(for: .video)
        default:
            return false
        }
        #else
        return false
        #endif
    }
}

/// Normaliza cualquier foto (HEIC/PNG/JPEG) a JPEG redimensionado y sin EXIF/GPS para
/// evitar errores de formato o tamaño (HTTP 413) al enviarla a Pl@ntNet o Gemini.
public enum PhotoNormalizer {
    public static func normalizeToJPEG(
        _ data: Data,
        maxDimension: CGFloat = 1400,
        quality: CGFloat = 0.82
    ) -> Data {
        #if os(iOS)
        guard let image = UIImage(data: data) else {
            // Conserva JPEG mínimos sintéticos usados en pruebas E2E.
            return data
        }
        let size = image.size
        let longestSide = max(size.width, size.height)
        let targetSize: CGSize
        if longestSide > maxDimension && longestSide > 0 {
            let scale = maxDimension / longestSide
            targetSize = CGSize(width: size.width * scale, height: size.height * scale)
        } else {
            targetSize = size
        }

        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1.0
        let renderer = UIGraphicsImageRenderer(size: targetSize, format: format)
        let normalized = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }
        return normalized.jpegData(compressionQuality: quality) ?? data
        #else
        return data
        #endif
    }
}

#if os(iOS)
private final class CameraSessionController: NSObject, AVCapturePhotoCaptureDelegate, @unchecked Sendable {
    let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "dev.savia.camera.session", qos: .userInitiated)
    private let photoOutput = AVCapturePhotoOutput()
    private var isConfigured = false
    private var onRawPhotoCaptured: (@Sendable (Data) -> Void)?
    private var onCaptureFailure: (@Sendable () -> Void)?

    func start(
        onConfigured: @escaping @Sendable (Bool) -> Void
    ) {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if !self.isConfigured {
                self.session.beginConfiguration()
                self.session.sessionPreset = .photo

                guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
                      let input = try? AVCaptureDeviceInput(device: device),
                      self.session.canAddInput(input),
                      self.session.canAddOutput(self.photoOutput) else {
                    self.session.commitConfiguration()
                    onConfigured(false)
                    return
                }

                self.session.addInput(input)
                self.session.addOutput(self.photoOutput)
                self.session.commitConfiguration()
                self.isConfigured = true
            }

            if !self.session.isRunning {
                self.session.startRunning()
            }
            onConfigured(true)
        }
    }

    func stop() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            if self.session.isRunning {
                self.session.stopRunning()
            }
        }
    }

    func capture(
        flashMode: AVCaptureDevice.FlashMode,
        onCaptured: @escaping @Sendable (Data) -> Void,
        onFailure: @escaping @Sendable () -> Void
    ) {
        self.onRawPhotoCaptured = onCaptured
        self.onCaptureFailure = onFailure

        sessionQueue.async { [weak self] in
            guard let self, self.session.isRunning else {
                onFailure()
                return
            }
            let settings = AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.jpeg])
            if self.photoOutput.supportedFlashModes.contains(flashMode) {
                settings.flashMode = flashMode
            }
            self.photoOutput.capturePhoto(with: settings, delegate: self)
        }
    }

    func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingPhoto photo: AVCapturePhoto,
        error: Error?
    ) {
        if let _ = error {
            onCaptureFailure?()
            return
        }
        guard let data = photo.fileDataRepresentation() else {
            onCaptureFailure?()
            return
        }
        onRawPhotoCaptured?(data)
    }
}

private final class PreviewUIView: UIView {
    override class var layerClass: AnyClass {
        AVCaptureVideoPreviewLayer.self
    }

    var videoPreviewLayer: AVCaptureVideoPreviewLayer {
        layer as! AVCaptureVideoPreviewLayer
    }
}

private struct CameraPreviewLayerView: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewUIView {
        let view = PreviewUIView()
        view.backgroundColor = .black
        view.videoPreviewLayer.session = session
        view.videoPreviewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewUIView, context: Context) {
        uiView.videoPreviewLayer.session = session
    }
}

/// Cámara nativa ultrarrápida basada en `AVCaptureSession` en cola dedicada.
/// Pinta la interfaz en 0 ms y procesa el JPEG en segundo plano tras cerrar el visor.
struct CameraPickerView: View {
    let onImageCaptured: (Data) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var controller = CameraSessionController()
    @State private var isReady = false
    @State private var isCapturing = false
    @State private var failedToStart = false
    @State private var flashMode: AVCaptureDevice.FlashMode = .auto

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            CameraPreviewLayerView(session: controller.session)
                .ignoresSafeArea()
                .opacity(isReady ? 1 : 0)

            if !isReady && !failedToStart {
                VStack(spacing: SaviaSpacing.md) {
                    ProgressView()
                        .tint(.white)
                    Text("Abriendo cámara...")
                        .font(SaviaTypography.subhead.weight(.semibold))
                        .foregroundStyle(.white)
                }
            }

            if failedToStart {
                VStack(spacing: SaviaSpacing.md) {
                    SaviaSproutMascot(mood: .curious, size: 72)
                    Text("No se pudo iniciar la cámara")
                        .font(SaviaTypography.headline)
                        .foregroundStyle(.white)
                    SaviaButton("Cerrar", variant: .secondary, size: .compact) {
                        dismiss()
                    }
                }
                .padding()
            } else {
                // Marco sutil de encuadre botánico
                RoundedRectangle(cornerRadius: SaviaRadius.xl, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.35), lineWidth: SaviaBorder.emphasis)
                    .padding(.horizontal, SaviaSpacing.xl)
                    .padding(.vertical, 120)
                    .allowsHitTesting(false)

                VStack {
                    topBar
                    Spacer()
                    bottomBar
                }
                .padding(.horizontal, SaviaSpacing.lg)
                .padding(.vertical, SaviaSpacing.md)
            }
        }
        .onAppear {
            Task {
                let granted = await CameraAvailability.requestAccessIfNeeded()
                guard granted else {
                    failedToStart = true
                    return
                }
                controller.start { ok in
                    Task { @MainActor in
                        if ok {
                            withAnimation(.easeOut(duration: 0.15)) {
                                isReady = true
                            }
                        } else {
                            failedToStart = true
                        }
                    }
                }
            }
        }
        .onDisappear {
            controller.stop()
        }
    }

    private var topBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(SaviaTypography.bodyStrong)
                    .foregroundStyle(.white)
                    .frame(width: SaviaTouchTarget.minSize, height: SaviaTouchTarget.minSize)
                    .background(Color.black.opacity(0.45), in: Circle())
            }
            .accessibilityLabel("Cerrar cámara")

            Spacer()

            Button {
                cycleFlash()
            } label: {
                Image(systemName: flashIcon)
                    .font(SaviaTypography.bodyStrong)
                    .foregroundStyle(flashMode == .on ? Color.yellow : .white)
                    .frame(width: SaviaTouchTarget.minSize, height: SaviaTouchTarget.minSize)
                    .background(Color.black.opacity(0.45), in: Circle())
            }
            .accessibilityLabel("Flash: \(flashLabel)")
        }
    }

    private var bottomBar: some View {
        VStack(spacing: SaviaSpacing.sm) {
            Text("Acerca las hojas o la flor")
                .font(SaviaTypography.caption)
                .foregroundStyle(.white)
                .padding(.horizontal, SaviaSpacing.md)
                .padding(.vertical, SaviaSpacing.xs)
                .background(Color.black.opacity(0.45), in: Capsule())

            Button {
                takePhoto()
            } label: {
                ZStack {
                    Circle()
                        .strokeBorder(.white, lineWidth: 4)
                        .frame(width: 78, height: 78)
                    Circle()
                        .fill(isCapturing ? Color.white.opacity(0.6) : .white)
                        .frame(width: 64, height: 64)
                }
            }
            .disabled(!isReady || isCapturing)
            .accessibilityLabel("Hacer foto")
            .padding(.bottom, SaviaSpacing.md)
        }
    }

    private var flashIcon: String {
        switch flashMode {
        case .auto: "bolt.badge.automatic.fill"
        case .on: "bolt.fill"
        case .off: "bolt.slash.fill"
        @unknown default: "bolt.badge.automatic.fill"
        }
    }

    private var flashLabel: String {
        switch flashMode {
        case .auto: "Automático"
        case .on: "Activado"
        case .off: "Desactivado"
        @unknown default: "Automático"
        }
    }

    private func cycleFlash() {
        switch flashMode {
        case .auto: flashMode = .on
        case .on: flashMode = .off
        case .off: flashMode = .auto
        @unknown default: flashMode = .auto
        }
    }

    private func takePhoto() {
        guard !isCapturing else { return }
        isCapturing = true
        controller.capture(
            flashMode: flashMode,
            onCaptured: { rawData in
                Task { @MainActor in
                    dismiss()
                    let normalized = await Task.detached(priority: .userInitiated) {
                        PhotoNormalizer.normalizeToJPEG(rawData)
                    }.value
                    onImageCaptured(normalized)
                }
            },
            onFailure: {
                Task { @MainActor in
                    isCapturing = false
                }
            }
        )
    }
}

/// Definición de cada toma guiada en la cámara multi-foto del Doctor (@REQ-120).
struct GuidedPhotoStep: Identifiable, Equatable {
    let id: Int
    let shortTitle: String
    let title: String
    let instruction: String
    let isOptional: Bool
    let reticleStyle: ReticleStyle

    enum ReticleStyle: Equatable {
        case fullPlant
        case leafMacro
        case soilBase
    }
}

/// Cámara guiada en una sola sesión para capturar las 3 fotos del Doctor sin cerrar ni reabrir la cámara.
/// Muestra instrucciones contextuales sobre el visor, tira inferior de miniaturas etiquetadas,
/// avance automático al siguiente hueco vacío y vista previa / repetición instantánea.
struct GuidedDoctorCameraView: View {
    let steps: [GuidedPhotoStep]
    @Binding var capturedPhotos: [Int: Data]
    let initialStepIndex: Int

    @Environment(\.dismiss) private var dismiss

    @State private var controller = CameraSessionController()
    @State private var currentStepIndex: Int
    @State private var isReady = false
    @State private var isCapturing = false
    @State private var failedToStart = false
    @State private var flashMode: AVCaptureDevice.FlashMode = .auto
    @State private var shutterFlashOpacity: Double = 0
    @State private var previewingStepIndex: Int?

    init(
        steps: [GuidedPhotoStep],
        capturedPhotos: Binding<[Int: Data]>,
        initialStepIndex: Int = 0
    ) {
        self.steps = steps
        self._capturedPhotos = capturedPhotos
        self.initialStepIndex = initialStepIndex
        _currentStepIndex = State(initialValue: initialStepIndex)
    }

    private var activeStep: GuidedPhotoStep {
        steps.first(where: { $0.id == currentStepIndex }) ?? steps[0]
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            CameraPreviewLayerView(session: controller.session)
                .ignoresSafeArea()
                .opacity(isReady ? 1 : 0)

            // Destello breve al disparar para dar confirmación táctil/visual clara
            Color.white
                .ignoresSafeArea()
                .opacity(shutterFlashOpacity)
                .allowsHitTesting(false)

            if !isReady && !failedToStart {
                VStack(spacing: SaviaSpacing.md) {
                    ProgressView()
                        .tint(.white)
                    Text("Abriendo cámara guiada...")
                        .font(SaviaTypography.subhead.weight(.semibold))
                        .foregroundStyle(.white)
                }
            }

            if failedToStart {
                VStack(spacing: SaviaSpacing.md) {
                    SaviaSproutMascot(mood: .curious, size: 72)
                    Text("No se pudo iniciar la cámara")
                        .font(SaviaTypography.headline)
                        .foregroundStyle(.white)
                    SaviaButton("Cerrar", variant: .secondary, size: .compact) {
                        dismiss()
                    }
                }
                .padding()
            } else {
                reticleOverlay
                    .allowsHitTesting(false)

                VStack(spacing: SaviaSpacing.md) {
                    topBar
                    instructionCard
                    Spacer()
                    filmstripBar
                    shutterBar
                }
                .padding(.horizontal, SaviaSpacing.lg)
                .padding(.top, SaviaSpacing.sm)
                .padding(.bottom, SaviaSpacing.md)
            }

            if let previewIndex = previewingStepIndex,
               let previewData = capturedPhotos[previewIndex],
               let uiImage = UIImage(data: previewData),
               let step = steps.first(where: { $0.id == previewIndex }) {
                photoPreviewOverlay(image: uiImage, step: step)
            }
        }
        .onAppear {
            Task {
                let granted = await CameraAvailability.requestAccessIfNeeded()
                guard granted else {
                    failedToStart = true
                    return
                }
                controller.start { ok in
                    Task { @MainActor in
                        if ok {
                            withAnimation(.easeOut(duration: 0.15)) {
                                isReady = true
                            }
                        } else {
                            failedToStart = true
                        }
                    }
                }
            }
        }
        .onDisappear {
            controller.stop()
        }
    }

    private var topBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(SaviaTypography.bodyStrong)
                    .foregroundStyle(.white)
                    .frame(width: SaviaTouchTarget.minSize, height: SaviaTouchTarget.minSize)
                    .background(Color.black.opacity(0.55), in: Circle())
            }
            .accessibilityLabel("Cerrar cámara guiada")

            Spacer()

            Text("Foto \(activeStep.id + 1) de \(steps.count)")
                .font(SaviaTypography.caption.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, SaviaSpacing.md)
                .padding(.vertical, SaviaSpacing.xs)
                .background(Color.black.opacity(0.55), in: Capsule())

            Spacer()

            Button {
                cycleFlash()
            } label: {
                Image(systemName: flashIcon)
                    .font(SaviaTypography.bodyStrong)
                    .foregroundStyle(flashMode == .on ? Color.yellow : .white)
                    .frame(width: SaviaTouchTarget.minSize, height: SaviaTouchTarget.minSize)
                    .background(Color.black.opacity(0.55), in: Circle())
            }
            .accessibilityLabel("Flash: \(flashLabel)")
        }
    }

    private var instructionCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: SaviaSpacing.xs) {
                Text(activeStep.title)
                    .font(SaviaTypography.bodyStrong)
                    .foregroundStyle(.white)
                if activeStep.isOptional {
                    Text("Opcional")
                        .font(SaviaTypography.caption)
                        .foregroundStyle(Color.white.opacity(0.85))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.white.opacity(0.2), in: Capsule())
                }
                Spacer()
                if capturedPhotos[activeStep.id] != nil {
                    Label("Lista", systemImage: "checkmark.circle.fill")
                        .font(SaviaTypography.caption.weight(.semibold))
                        .foregroundStyle(Color.green)
                }
            }

            Text(activeStep.instruction)
                .font(SaviaTypography.caption)
                .foregroundStyle(Color.white.opacity(0.92))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, SaviaSpacing.md)
        .padding(.vertical, SaviaSpacing.sm)
        .background(Color.black.opacity(0.62), in: RoundedRectangle(cornerRadius: SaviaRadius.md, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: SaviaRadius.md, style: .continuous)
                .strokeBorder(Color.white.opacity(0.2), lineWidth: 1)
        }
    }

    @ViewBuilder
    private var reticleOverlay: some View {
        switch activeStep.reticleStyle {
        case .fullPlant:
            RoundedRectangle(cornerRadius: SaviaRadius.xl, style: .continuous)
                .strokeBorder(Color.white.opacity(0.42), style: StrokeStyle(lineWidth: 2, dash: [10, 6]))
                .padding(.horizontal, SaviaSpacing.xl)
                .padding(.vertical, 150)
        case .leafMacro:
            RoundedRectangle(cornerRadius: SaviaRadius.lg, style: .continuous)
                .strokeBorder(Color.white.opacity(0.55), lineWidth: 2.5)
                .frame(width: 220, height: 220)
        case .soilBase:
            Circle()
                .strokeBorder(Color.white.opacity(0.50), style: StrokeStyle(lineWidth: 2.5, dash: [8, 6]))
                .frame(width: 220, height: 220)
        }
    }

    private var filmstripBar: some View {
        HStack(spacing: SaviaSpacing.sm) {
            ForEach(steps) { step in
                let isSelected = step.id == currentStepIndex
                let photoData = capturedPhotos[step.id]

                Button {
                    if photoData != nil && isSelected {
                        previewingStepIndex = step.id
                    } else {
                        currentStepIndex = step.id
                    }
                } label: {
                    VStack(spacing: 4) {
                        ZStack(alignment: .topTrailing) {
                            Group {
                                if let photoData, let uiImage = UIImage(data: photoData) {
                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .scaledToFill()
                                } else {
                                    Color.white.opacity(0.14)
                                        .overlay {
                                            Text("\(step.id + 1)")
                                                .font(SaviaTypography.bodyStrong)
                                                .foregroundStyle(.white)
                                        }
                                }
                            }
                            .frame(width: 58, height: 58)
                            .clipShape(RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
                                    .strokeBorder(
                                        isSelected ? SaviaColor.primary : Color.white.opacity(0.35),
                                        lineWidth: isSelected ? 3 : 1
                                    )
                            }

                            if photoData != nil {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 16))
                                    .foregroundStyle(.white, SaviaColor.primary)
                                    .offset(x: 4, y: -4)
                            }
                        }

                        Text(step.shortTitle)
                            .font(.system(size: 11, weight: isSelected ? .bold : .medium))
                            .foregroundStyle(isSelected ? .white : Color.white.opacity(0.75))
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Paso \(step.id + 1): \(step.title), \(photoData == nil ? "pendiente" : "capturada")")
            }
        }
        .padding(.horizontal, SaviaSpacing.sm)
        .padding(.vertical, SaviaSpacing.xs)
        .background(Color.black.opacity(0.55), in: RoundedRectangle(cornerRadius: SaviaRadius.md, style: .continuous))
    }

    private var shutterBar: some View {
        HStack(alignment: .center) {
            // Izquierda: saltar paso si es opcional o previsualizar la foto actual si ya existe
            if capturedPhotos[activeStep.id] != nil {
                Button {
                    previewingStepIndex = activeStep.id
                } label: {
                    Text("Ver foto")
                        .font(SaviaTypography.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(minWidth: 82, minHeight: SaviaTouchTarget.minSize)
                        .background(Color.white.opacity(0.18), in: Capsule())
                }
            } else if activeStep.isOptional {
                Button {
                    dismiss()
                } label: {
                    Text("Saltar")
                        .font(SaviaTypography.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(minWidth: 82, minHeight: SaviaTouchTarget.minSize)
                        .background(Color.white.opacity(0.18), in: Capsule())
                }
            } else {
                Spacer()
                    .frame(width: 82)
            }

            Spacer()

            Button {
                takePhoto()
            } label: {
                ZStack {
                    Circle()
                        .strokeBorder(.white, lineWidth: 4)
                        .frame(width: 78, height: 78)
                    Circle()
                        .fill(isCapturing ? Color.white.opacity(0.55) : .white)
                        .frame(width: 64, height: 64)
                }
            }
            .disabled(!isReady || isCapturing)
            .accessibilityLabel("Hacer foto de \(activeStep.title)")

            Spacer()

            // Derecha: botón Listo en cuanto haya al menos 1 foto
            Button {
                dismiss()
            } label: {
                Text("Listo (\(capturedPhotos.count)/\(steps.count))")
                    .font(SaviaTypography.caption.weight(.bold))
                    .foregroundStyle(capturedPhotos.isEmpty ? Color.white.opacity(0.5) : SaviaColor.onPrimary)
                    .padding(.horizontal, SaviaSpacing.md)
                    .frame(minWidth: 82, minHeight: SaviaTouchTarget.minSize)
                    .background(
                        capturedPhotos.isEmpty ? Color.white.opacity(0.14) : SaviaColor.primary,
                        in: Capsule()
                    )
            }
            .disabled(capturedPhotos.isEmpty)
            .accessibilityLabel("Terminar con \(capturedPhotos.count) fotos")
        }
    }

    private func photoPreviewOverlay(image: UIImage, step: GuidedPhotoStep) -> some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: SaviaSpacing.lg) {
                HStack {
                    Text(step.title)
                        .font(SaviaTypography.headline)
                        .foregroundStyle(.white)
                    Spacer()
                    Button("Cerrar") {
                        previewingStepIndex = nil
                    }
                    .font(SaviaTypography.bodyStrong)
                    .foregroundStyle(.white)
                }

                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: SaviaRadius.lg, style: .continuous))
                    .frame(maxHeight: .infinity)

                HStack(spacing: SaviaSpacing.md) {
                    SaviaButton("Repetir foto", variant: .secondary, icon: "arrow.clockwise", fullWidth: true) {
                        capturedPhotos.removeValue(forKey: step.id)
                        currentStepIndex = step.id
                        previewingStepIndex = nil
                    }
                    SaviaButton("Usar esta", icon: "checkmark", fullWidth: true) {
                        previewingStepIndex = nil
                        advanceToNextEmptyStep(after: step.id)
                    }
                }
            }
            .padding(SaviaSpacing.lg)
        }
    }

    private var flashIcon: String {
        switch flashMode {
        case .auto: "bolt.badge.automatic.fill"
        case .on: "bolt.fill"
        case .off: "bolt.slash.fill"
        @unknown default: "bolt.badge.automatic.fill"
        }
    }

    private var flashLabel: String {
        switch flashMode {
        case .auto: "Automático"
        case .on: "Activado"
        case .off: "Desactivado"
        @unknown default: "Automático"
        }
    }

    private func cycleFlash() {
        switch flashMode {
        case .auto: flashMode = .on
        case .on: flashMode = .off
        case .off: flashMode = .auto
        @unknown default: flashMode = .auto
        }
    }

    private func takePhoto() {
        guard !isCapturing else { return }
        let targetIndex = currentStepIndex
        isCapturing = true

        withAnimation(.easeOut(duration: 0.08)) {
            shutterFlashOpacity = 0.55
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.09) {
            withAnimation(.easeOut(duration: 0.16)) {
                shutterFlashOpacity = 0
            }
        }

        controller.capture(
            flashMode: flashMode,
            onCaptured: { rawData in
                Task {
                    let normalized = await Task.detached(priority: .userInitiated) {
                        PhotoNormalizer.normalizeToJPEG(rawData)
                    }.value
                    await MainActor.run {
                        capturedPhotos[targetIndex] = normalized
                        isCapturing = false
                        let generator = UIImpactFeedbackGenerator(style: .medium)
                        generator.impactOccurred()

                        // Si ya están las 3 fotos, cerramos suavemente o avanzamos al siguiente hueco vacío
                        if capturedPhotos.count == steps.count {
                            dismiss()
                        } else {
                            advanceToNextEmptyStep(after: targetIndex)
                        }
                    }
                }
            },
            onFailure: {
                Task { @MainActor in
                    isCapturing = false
                }
            }
        )
    }

    private func advanceToNextEmptyStep(after index: Int) {
        if let nextEmpty = steps.first(where: { $0.id > index && capturedPhotos[$0.id] == nil }) {
            currentStepIndex = nextEmpty.id
        } else if let anyEmpty = steps.first(where: { capturedPhotos[$0.id] == nil }) {
            currentStepIndex = anyEmpty.id
        }
    }
}
#endif
