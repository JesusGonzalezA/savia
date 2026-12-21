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
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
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
struct CameraPickerView: UIViewControllerRepresentable {
    let onImageCaptured: (Data) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.cameraCaptureMode = .photo
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        private let parent: CameraPickerView

        init(parent: CameraPickerView) {
            self.parent = parent
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let image = info[.originalImage] as? UIImage,
               let rawJPEG = image.jpegData(compressionQuality: 0.90) {
                let normalized = PhotoNormalizer.normalizeToJPEG(rawJPEG)
                parent.onImageCaptured(normalized)
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
#endif
