import SwiftUI

/// Cabecera viva relajante con corrientes de agua en movimiento, ondas concéntricas de estanque
/// y partículas de rocío flotantes para Jardín, Escáner/Herbario y Ajustes.
public struct SaviaWaterHeader<Content: View>: View {
    public enum Mood: Sendable {
        case gardenStream
        case herbariumPond
        case bambooSanctuary
    }

    private let mood: Mood
    private let content: Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(mood: Mood, @ViewBuilder content: () -> Content) {
        self.mood = mood
        self.content = content()
    }

    private var isAnimationPaused: Bool {
        reduceMotion || ProcessInfo.processInfo.arguments.contains("UITEST_MODE")
    }

    private var gradientColors: [Color] {
        switch mood {
        case .gardenStream:
            [SaviaColor.gardenStreamTop, SaviaColor.gardenStreamBottom]
        case .herbariumPond:
            [SaviaColor.pondTop, SaviaColor.pondBottom]
        case .bambooSanctuary:
            [SaviaColor.sanctuaryTop, SaviaColor.sanctuaryBottom]
        }
    }

    public var body: some View {
        content
            .padding(.horizontal, SaviaSpacing.lg)
            .padding(.top, 60)
            .padding(.bottom, SaviaSpacing.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                ZStack {
                    LinearGradient(
                        colors: gradientColors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )

                    TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: isAnimationPaused)) { timeline in
                        let t = isAnimationPaused ? 1.4 : timeline.date.timeIntervalSinceReferenceDate
                        waterCanvas(time: t)
                    }
                    .allowsHitTesting(false)
                }
            }
            .clipShape(
                UnevenRoundedRectangle(
                    topLeadingRadius: 0,
                    bottomLeadingRadius: SaviaRadius.xl,
                    bottomTrailingRadius: SaviaRadius.xl,
                    topTrailingRadius: 0,
                    style: .continuous
                )
            )
            .shadow(color: Color.black.opacity(0.12), radius: 10, x: 0, y: 4)
    }

    private func waterCanvas(time: Double) -> some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height

            // Anillos suaves de estanque alrededor de la esquina derecha (lente botánica / fuente)
            let ringOrigin = CGPoint(
                x: mood == .herbariumPond ? w - 58 : w - 42,
                y: h * 0.58
            )
            for idx in 0..<3 {
                let raw = (time * 22.0 + Double(idx) * 34.0).truncatingRemainder(dividingBy: 102.0) + 18.0
                let alpha = max(0, 0.24 * (1.0 - raw / 120.0))
                let rect = CGRect(
                    x: ringOrigin.x - raw,
                    y: ringOrigin.y - raw,
                    width: raw * 2,
                    height: raw * 2
                )
                var circle = Path()
                circle.addEllipse(in: rect)
                context.stroke(circle, with: .color(Color.white.opacity(alpha)), lineWidth: 1.5)
            }

            // 3 corrientes sinusoidales de agua fluida
            let layers: [(yRatio: CGFloat, amp: CGFloat, freq: Double, speed: Double, opacity: Double)] = [
                (0.56, 7.0, 0.020, 1.05, 0.12),
                (0.70, 9.0, 0.015, -0.80, 0.14),
                (0.83, 5.5, 0.026, 1.35, 0.14),
            ]
            for layer in layers {
                var wave = Path()
                wave.move(to: CGPoint(x: 0, y: h))
                var x: CGFloat = 0
                while x <= w + 6 {
                    let y = h * layer.yRatio + sin(Double(x) * layer.freq + time * layer.speed) * layer.amp
                    wave.addLine(to: CGPoint(x: x, y: y))
                    x += 6
                }
                wave.addLine(to: CGPoint(x: w, y: h))
                wave.closeSubpath()
                context.fill(wave, with: .color(Color.white.opacity(layer.opacity)))
            }

            // Gotas de rocío luminosas flotando con la corriente
            for i in 0..<8 {
                let px = ((Double(i) * 57.0 + time * (10.0 + Double(i) * 1.6))
                    .truncatingRemainder(dividingBy: Double(w + 20))) - 10.0
                let py = 28.0 + Double((i * 23) % Int(max(40, h - 72))) + sin(time * 1.4 + Double(i)) * 5.0
                let r = 2.0 + Double(i % 2) * 0.9
                var dot = Path()
                dot.addEllipse(in: CGRect(x: px - r, y: py - r, width: r * 2, height: r * 2))
                context.fill(dot, with: .color(Color.white.opacity(0.36)))
            }
        }
    }
}

/// Barra líquida de nivel de hidratación para las tarjetas de plantas en Jardín.
public struct SaviaHydrationBar: View {
    private let level: Double
    private let subtitle: String

    public init(level: Double, subtitle: String) {
        self.level = min(max(level, 0.06), 1.0)
        self.subtitle = subtitle
    }

    private var isThirsty: Bool {
        level < 0.35
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            GeometryReader { geo in
                let fillWidth = max(14, geo.size.width * level)
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(SaviaColor.bg)

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: isThirsty
                                    ? [SaviaColor.warn, SaviaColor.accent]
                                    : [SaviaColor.water, SaviaColor.streamPillBorder],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: fillWidth)
                        .overlay(alignment: .top) {
                            Capsule()
                                .fill(Color.white.opacity(0.32))
                                .frame(height: 3)
                                .padding(.horizontal, 4)
                                .padding(.top, 1.5)
                        }
                }
            }
            .frame(height: 10)

            Text(subtitle)
                .font(SaviaTypography.caption)
                .foregroundStyle(isThirsty ? SaviaColor.warn : SaviaColor.textMuted)
                .lineLimit(1)
        }
        .padding(.horizontal, SaviaSpacing.sm)
        .padding(.vertical, 8)
        .background(
            SaviaColor.surfaceSubtle,
            in: RoundedRectangle(cornerRadius: SaviaRadius.sm, style: .continuous)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Hidratación \(Int((level * 100).rounded())) por ciento. \(subtitle)")
    }
}
