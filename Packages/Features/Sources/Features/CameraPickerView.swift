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
#endif
