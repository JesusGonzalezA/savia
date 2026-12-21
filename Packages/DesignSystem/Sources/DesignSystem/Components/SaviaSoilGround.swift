import SwiftUI

/// Fondo ilustrado de corte de tierra vegetal y raíces para la zona inferior de Hoy.
/// Al registrar un riego, un pulso luminoso azul-agua sube suavemente por las raíces hacia Monsti.
public struct SaviaSoilGround<Content: View>: View {
    private let waterPulseTrigger: Int
    private let seasonTheme: SaviaSeasonTheme
    private let content: Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulseStart: Date?

    public init(
        waterPulseTrigger: Int = 0,
        seasonTheme: SaviaSeasonTheme = .spring,
        @ViewBuilder content: () -> Content
    ) {
        self.waterPulseTrigger = waterPulseTrigger
        self.seasonTheme = seasonTheme
        self.content = content()
    }

    private var isAnimationPaused: Bool {
        reduceMotion || ProcessInfo.processInfo.arguments.contains("UITEST_MODE") || pulseStart == nil
    }

    public var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                GeometryReader { geo in
                    ZStack(alignment: .top) {
                        SaviaColor.soilBase

                        Image("soil_cross_section", bundle: .module)
                            .resizable()
                            .scaledToFill()
                            .frame(width: geo.size.width, height: max(geo.size.height, 640), alignment: .top)
                            .clipped()

                        // Glaseado estacional suave sobre la franja superior de musgo para fundirse con el cielo
                        if let mossTint = seasonalMossTint {
                            LinearGradient(
                                colors: [
                                    mossTint.opacity(0.46),
                                    mossTint.opacity(0.18),
                                    Color.clear,
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                            .frame(height: 150)
                            .allowsHitTesting(false)
                        }

                        // Velo muy suave para garantizar contraste AAA bajo las secciones
                        LinearGradient(
                            colors: [
                                Color.black.opacity(0.08),
                                Color.black.opacity(0.22),
                                Color.black.opacity(0.32),
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )

                        // Pulso luminoso de agua subiendo por las raíces laterales al regar
                        if let start = pulseStart, !reduceMotion, !ProcessInfo.processInfo.arguments.contains("UITEST_MODE") {
                            TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: false)) { timeline in
                                let elapsed = timeline.date.timeIntervalSince(start)
                                let progress = min(1.0, elapsed / 1.35)
                                rootWaterPulse(size: geo.size, progress: progress)
                            }
                            .allowsHitTesting(false)
                        }
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                }
                .allowsHitTesting(false)
            }
            .onChange(of: waterPulseTrigger) { _, _ in
                guard !reduceMotion, !ProcessInfo.processInfo.arguments.contains("UITEST_MODE") else { return }
                pulseStart = Date()
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(1450))
                    if let start = pulseStart, Date().timeIntervalSince(start) >= 1.35 {
                        pulseStart = nil
                    }
                }
            }
    }

    private var seasonalMossTint: Color? {
        switch seasonTheme {
        case .winter:
            Color(red: 0.78, green: 0.87, blue: 0.93)
        case .autumn:
            Color(red: 0.74, green: 0.44, blue: 0.22)
        case .spring, .summer:
            nil
        }
    }

    private func rootWaterPulse(size: CGSize, progress: Double) -> some View {
        let opacity = sin(progress * .pi)
        return Canvas { context, canvasSize in
            // Dos trayectorias siguiendo las raíces principales de la ilustración (izquierda y derecha)
            let leftPath = Path { path in
                path.move(to: CGPoint(x: canvasSize.width * 0.14, y: canvasSize.height * 0.72))
                path.addCurve(
                    to: CGPoint(x: canvasSize.width * 0.10, y: canvasSize.height * 0.08),
                    control1: CGPoint(x: canvasSize.width * 0.18, y: canvasSize.height * 0.45),
                    control2: CGPoint(x: canvasSize.width * 0.08, y: canvasSize.height * 0.25)
                )
            }
            let rightPath = Path { path in
                path.move(to: CGPoint(x: canvasSize.width * 0.88, y: canvasSize.height * 0.76))
                path.addCurve(
                    to: CGPoint(x: canvasSize.width * 0.86, y: canvasSize.height * 0.08),
                    control1: CGPoint(x: canvasSize.width * 0.82, y: canvasSize.height * 0.48),
                    control2: CGPoint(x: canvasSize.width * 0.92, y: canvasSize.height * 0.28)
                )
            }

            let yOffset = 1.0 - progress
            let glowColor = Color(red: 0.38, green: 0.89, blue: 1.0)

            for path in [leftPath, rightPath] {
                let trimmed = path.trimmedPath(from: max(0, yOffset - 0.28), to: min(1, yOffset + 0.04))
                context.stroke(
                    trimmed,
                    with: .color(glowColor.opacity(0.65 * opacity)),
                    style: StrokeStyle(lineWidth: 10, lineCap: .round)
                )
                context.stroke(
                    trimmed,
                    with: .color(Color.white.opacity(0.85 * opacity)),
                    style: StrokeStyle(lineWidth: 3.5, lineCap: .round)
                )
            }
        }
        .blendMode(.plusLighter)
        .frame(width: size.width, height: size.height)
    }
}
