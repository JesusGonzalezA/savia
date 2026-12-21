import DesignSystem
import SwiftUI

/// Vista previa de la foto tomada o elegida con animación de escáner mientras Pl@ntNet la analiza.
/// Respeta la preferencia de accesibilidad Reducir movimiento.
struct PlantScannerPreview: View {
    let photoData: Data
    let isScanning: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var scanProgress: CGFloat = 0.0

    private let previewHeight: CGFloat = 240

    var body: some View {
        ZStack {
            previewImage
                .frame(maxWidth: .infinity)
                .frame(height: previewHeight)
                .clipped()

            if isScanning {
                RoundedRectangle(cornerRadius: SaviaRadius.md, style: .continuous)
                    .strokeBorder(SaviaColor.primary, lineWidth: SaviaBorder.focus)

                if !reduceMotion {
                    GeometryReader { geometry in
                        let height = geometry.size.height
                        VStack(spacing: 0) {
                            LinearGradient(
                                colors: [
                                    SaviaColor.primary.opacity(0.0),
                                    SaviaColor.primary.opacity(0.28),
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                            .frame(height: SaviaSpacing.xl)

                            Rectangle()
                                .fill(SaviaColor.primary)
                                .frame(height: SaviaBorder.focus)
                        }
                        .offset(y: max(0, (height - SaviaSpacing.xl) * scanProgress))
                    }
                    .allowsHitTesting(false)
                    .onAppear {
                        scanProgress = 0.0
                        withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                            scanProgress = 1.0
                        }
                    }
                }

                VStack {
                    Spacer()
                    HStack(spacing: SaviaSpacing.sm) {
                        ProgressView()
                            .controlSize(.small)
                            .tint(SaviaColor.primary)
                        Text("Identificando con Pl@ntNet...")
                            .font(SaviaTypography.subhead.weight(.semibold))
                            .foregroundStyle(SaviaColor.text)
                    }
                    .padding(.horizontal, SaviaSpacing.md)
                    .padding(.vertical, SaviaSpacing.sm)
                    .background(SaviaColor.surface.opacity(0.94), in: Capsule())
                    .overlay {
                        Capsule()
                            .strokeBorder(SaviaColor.border, lineWidth: SaviaBorder.standard)
                    }
                    .padding(SaviaSpacing.md)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: previewHeight)
        .background(SaviaColor.surfaceSubtle)
        .clipShape(RoundedRectangle(cornerRadius: SaviaRadius.md, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: SaviaRadius.md, style: .continuous)
                .strokeBorder(isScanning ? SaviaColor.primary : SaviaColor.border, lineWidth: SaviaBorder.standard)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isScanning ? "Foto de la planta. Identificando con Pl@ntNet" : "Vista previa de la foto de la planta")
    }

    @ViewBuilder
    private var previewImage: some View {
        if let image = platformImage(from: photoData) {
            image
                .resizable()
                .scaledToFill()
        } else {
            Image(systemName: "leaf.fill")
                .font(SaviaTypography.display)
                .foregroundStyle(SaviaColor.primary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func platformImage(from data: Data) -> Image? {
        #if os(iOS)
        UIImage(data: data).map(Image.init(uiImage:))
        #else
        NSImage(data: data).map(Image.init(nsImage:))
        #endif
    }
}
