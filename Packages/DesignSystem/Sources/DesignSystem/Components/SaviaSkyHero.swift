import SwiftUI

/// Cabecera viva ilustrada para la pantalla Hoy: usa los paisajes reales de Kioto
/// por estación, paralaje suave (`CoreMotion`), filtro atmosférico por hora del día,
/// partículas nativas (`Canvas`), fase lunar dibujada, sello japonés *hanko* y Monsti viva.
/// Garantiza 0 desbordamiento horizontal y 0 píldoras oscuras genéricas.
public struct SaviaSkyHero: View {
    public let zoneLabel: String
    public let greeting: String
    public let period: SaviaSkyPeriod
    public let periodLabel: String
    public let periodIcon: String
    public let seasonTheme: SaviaSeasonTheme
    public let seasonLabel: String
    public let seasonIcon: String
    public let moonLabel: String
    public let moonSymbol: String
    public let moonIlluminationPercent: Int
    public let moonTip: String
    public let temperatureCelsius: Int
    public let minTemperatureCelsius: Int
    public let maxTemperatureCelsius: Int
    public let humidityPercent: Int?
    public let rainMillimeters: Double
    public let mascotMood: SaviaSproutMascot.Mood
    public let celebrationTrigger: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var parallax = SaviaMotionParallax()

    public init(
        zoneLabel: String,
        greeting: String,
        period: SaviaSkyPeriod,
        periodLabel: String,
        periodIcon: String,
        seasonTheme: SaviaSeasonTheme,
        seasonLabel: String,
        seasonIcon: String,
        moonLabel: String,
        moonSymbol: String,
        moonIlluminationPercent: Int,
        moonTip: String,
        temperatureCelsius: Int,
        minTemperatureCelsius: Int,
        maxTemperatureCelsius: Int,
        humidityPercent: Int?,
        rainMillimeters: Double,
        mascotMood: SaviaSproutMascot.Mood,
        celebrationTrigger: Int = 0
    ) {
        self.zoneLabel = zoneLabel
        self.greeting = greeting
        self.period = period
        self.periodLabel = periodLabel
        self.periodIcon = periodIcon
        self.seasonTheme = seasonTheme
        self.seasonLabel = seasonLabel
        self.seasonIcon = seasonIcon
        self.moonLabel = moonLabel
        self.moonSymbol = moonSymbol
        self.moonIlluminationPercent = moonIlluminationPercent
        self.moonTip = moonTip
        self.temperatureCelsius = temperatureCelsius
        self.minTemperatureCelsius = minTemperatureCelsius
        self.maxTemperatureCelsius = maxTemperatureCelsius
        self.humidityPercent = humidityPercent
        self.rainMillimeters = rainMillimeters
        self.mascotMood = mascotMood
        self.celebrationTrigger = celebrationTrigger
    }

    private var seasonAssetName: String {
        switch seasonTheme {
        case .spring: "season_spring"
        case .summer: "season_summer"
        case .autumn: "season_autumn"
        case .winter: "season_winter"
        }
    }

    private var seasonKanji: String {
        switch seasonTheme {
        case .spring: "春"
        case .summer: "夏"
        case .autumn: "秋"
        case .winter: "冬"
        }
    }

    private var isAnimationPaused: Bool {
        reduceMotion || ProcessInfo.processInfo.arguments.contains("UITEST_MODE")
    }

    public var body: some View {
        let hasRain = rainMillimeters >= 5.0
        let heroHeight: CGFloat = 318

        ZStack(alignment: .topLeading) {
            // 1. Paisaje ilustrado real de Kioto (sin overflow!)
            GeometryReader { geo in
                ZStack {
                    Image(seasonAssetName, bundle: .module)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width + 24, height: heroHeight + 20)
                        .offset(
                            x: -12 + CGFloat(parallax.offsetX * 10),
                            y: -10 + CGFloat(parallax.offsetY * 6)
                        )
                        .clipped()

                    // Filtro atmosférico suave según la hora del día
                    periodOverlay

                    // Brillo cálido del farolillo tōrō (esquina inferior derecha) al atardecer, noche o invierno
                    if period == .night || period == .dusk || period == .dawn || seasonTheme == .winter {
                        lanternGlow(in: geo.size)
                    }

                    // Partículas nativas GPU (pétalos sakura, momiji, nieve, luciérnagas, lluvia)
                    TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: isAnimationPaused)) { timeline in
                        seasonalParticles(
                            in: geo.size,
                            time: isAnimationPaused ? 0 : timeline.date.timeIntervalSinceReferenceDate,
                            hasRain: hasRain
                        )
                    }
                    .allowsHitTesting(false)

                    // Scrim degradado sutil solo en la esquina superior izquierda para lectura nítida
                    LinearGradient(
                        colors: [
                            Color.black.opacity(period == .night ? 0.50 : 0.42),
                            Color.black.opacity(0.16),
                            Color.clear,
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .allowsHitTesting(false)
                }
                .frame(width: geo.size.width, height: heroHeight)
                .clipped()
                // Transición orgánica suave en los últimos ~44 pt inferiores hacia la tierra/musgo
                .mask {
                    LinearGradient(
                        stops: [
                            .init(color: .black, location: 0.0),
                            .init(color: .black, location: 0.84),
                            .init(color: .clear, location: 1.0),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
            }
            .frame(height: heroHeight)

            // 2. Tipografía editorial limpia (cero cápsulas oscuras con emoji)
            VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(zoneLabel.uppercased()) · \(periodLabel.uppercased())")
                            .font(SaviaTypography.micro)
                            .tracking(1.1)
                            .foregroundStyle(Color.white.opacity(0.95))

                        HStack(alignment: .firstTextBaseline, spacing: SaviaSpacing.sm) {
                            Text("\(temperatureCelsius)°")
                                .font(.system(size: 52, weight: .heavy, design: .rounded))
                                .foregroundStyle(.white)
                                .shadow(color: .black.opacity(0.28), radius: 6, x: 0, y: 2)

                            VStack(alignment: .leading, spacing: 1) {
                                Text("Mín \(minTemperatureCelsius)° · Máx \(maxTemperatureCelsius)°")
                                if let humidityPercent {
                                    Text("Humedad \(humidityPercent)%")
                                }
                            }
                            .font(SaviaTypography.caption)
                            .foregroundStyle(Color.white.opacity(0.94))
                        }

                        Text(hasRain ? "Lluvia mañana · \(Int(rainMillimeters.rounded())) l/m²" : "Sin lluvia mañana")
                            .font(SaviaTypography.caption)
                            .foregroundStyle(Color.white.opacity(0.94))

                        HStack(spacing: 4) {
                            Image(systemName: moonSymbol)
                                .font(SaviaTypography.caption)
                                .accessibilityHidden(true)
                            Text("\(moonLabel) · \(moonIlluminationPercent)%")
                                .font(SaviaTypography.caption)
                        }
                        .foregroundStyle(Color.white.opacity(0.92))
                    }
                    .shadow(color: .black.opacity(0.32), radius: 4, x: 0, y: 1)

                    Spacer()

                    // Sello japonés Hanko de estación
                    Text(seasonKanji)
                        .font(.system(size: 18, weight: .bold, design: .serif))
                        .foregroundStyle(SaviaColor.hankoRed)
                        .frame(width: 34, height: 34)
                        .background(SaviaColor.hankoPaper.opacity(0.94), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .strokeBorder(SaviaColor.hankoRed, lineWidth: 2)
                        }
                        .rotationEffect(.degrees(-5))
                        .shadow(color: .black.opacity(0.22), radius: 4, x: 0, y: 2)
                        .accessibilityHidden(true)
                }

                Spacer()
            }
            .padding(.horizontal, SaviaSpacing.lg)
            .padding(.top, 56)
            .frame(height: heroHeight)

            // 3. Monsti viva sobre la terraza inferior derecha (sin recortar ni difuminar)
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    SaviaSproutMascot(
                        mood: mascotMood,
                        size: 112,
                        celebrationTrigger: celebrationTrigger
                    )
                    .offset(x: -10 + CGFloat(parallax.offsetX * 14), y: 2)
                }
            }
            .frame(height: heroHeight)
            .zIndex(2)
            .allowsHitTesting(false)
        }
        .frame(maxWidth: .infinity)
        .frame(height: heroHeight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilitySummary)
        .onAppear {
            parallax.start(enabled: !isAnimationPaused)
        }
        .onDisappear {
            parallax.stop()
        }
    }

    @ViewBuilder
    private var periodOverlay: some View {
        switch period {
        case .night:
            Color(red: 0.05, green: 0.09, blue: 0.24).opacity(0.46)
        case .dusk:
            LinearGradient(
                colors: [
                    Color(red: 0.35, green: 0.14, blue: 0.32).opacity(0.32),
                    Color(red: 0.90, green: 0.42, blue: 0.18).opacity(0.22),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .dawn:
            LinearGradient(
                colors: [
                    Color(red: 0.25, green: 0.22, blue: 0.48).opacity(0.24),
                    Color(red: 0.96, green: 0.62, blue: 0.48).opacity(0.20),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        case .morning, .afternoon:
            Color.clear
        }
    }

    private func lanternGlow(in size: CGSize) -> some View {
        RadialGradient(
            colors: [
                Color(red: 1.0, green: 0.85, blue: 0.38).opacity(0.55),
                Color(red: 1.0, green: 0.68, blue: 0.20).opacity(0.0),
            ],
            center: .center,
            startRadius: 2,
            endRadius: 42
        )
        .frame(width: 84, height: 84)
        .position(x: size.width * 0.90, y: size.height * 0.64)
        .allowsHitTesting(false)
    }

    private func seasonalParticles(in size: CGSize, time: TimeInterval, hasRain: Bool) -> some View {
        Canvas { context, canvasSize in
            let w = max(1, canvasSize.width)
            let h = max(1, canvasSize.height)

            if period == .night {
                for i in 0..<18 {
                    let sx = Double((i * 73) % 94 + 3) / 100.0 * w
                    let sy = Double((i * 37) % 44 + 4) / 100.0 * h
                    let alpha = 0.25 + 0.72 * abs(sin(time * (1.2 + Double(i % 3) * 0.4) + Double(i)))
                    let r: CGFloat = i.isMultiple(of: 3) ? 1.8 : 1.1
                    context.fill(
                        Path(ellipseIn: CGRect(x: sx - r, y: sy - r, width: r * 2, height: r * 2)),
                        with: .color(Color(red: 1, green: 0.98, blue: 0.84).opacity(alpha))
                    )
                }
            }

            switch seasonTheme {
            case .spring:
                for i in 0..<12 {
                    let seed = Double(i) * 1.93
                    let speed = 16.0 + Double(i % 3) * 7.0
                    let y = (time * speed + seed * 48.0).truncatingRemainder(dividingBy: Double(h + 24)) - 12
                    let x = (Double((i * 61) % 100) / 100.0 * w) + sin(time * 1.4 + seed) * 18
                    let rect = CGRect(x: x, y: y, width: 8, height: 5)
                    context.fill(
                        Path(ellipseIn: rect),
                        with: .color(Color(red: 1.0, green: 0.74, blue: 0.84).opacity(0.86))
                    )
                }
            case .autumn:
                for i in 0..<10 {
                    let seed = Double(i) * 2.1
                    let speed = 20.0 + Double(i % 3) * 8.0
                    let y = (time * speed + seed * 52.0).truncatingRemainder(dividingBy: Double(h + 24)) - 12
                    let x = (Double((i * 67) % 100) / 100.0 * w) + sin(time * 1.8 + seed) * 22
                    let color = i.isMultiple(of: 2)
                        ? Color(red: 0.88, green: 0.30, blue: 0.16)
                        : Color(red: 0.95, green: 0.62, blue: 0.22)
                    context.fill(
                        Path(ellipseIn: CGRect(x: x, y: y, width: 9, height: 5.5)),
                        with: .color(color.opacity(0.9))
                    )
                }
            case .winter:
                for i in 0..<22 {
                    let seed = Double(i) * 1.47
                    let depth = 0.55 + Double(i % 3) * 0.28
                    let y = (time * 22.0 * depth + seed * 42.0).truncatingRemainder(dividingBy: Double(h + 16)) - 8
                    let x = (Double((i * 53) % 100) / 100.0 * w) + sin(time * 0.9 + seed) * 12
                    let r = 2.0 * depth
                    context.fill(
                        Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                        with: .color(Color.white.opacity(0.55 + 0.35 * depth))
                    )
                }
            case .summer:
                if period == .night || period == .dusk {
                    for i in 0..<10 {
                        let seed = Double(i) * 2.3
                        let x = (Double((i * 41) % 90 + 5) / 100.0 * w) + cos(time * 0.8 + seed) * 18
                        let y = (Double((i * 29) % 58 + 25) / 100.0 * h) + sin(time * 1.1 + seed) * 12
                        let pulse = 0.25 + 0.75 * abs(sin(time * 2.2 + seed))
                        context.fill(
                            Path(ellipseIn: CGRect(x: x - 6, y: y - 6, width: 12, height: 12)),
                            with: .color(Color(red: 1.0, green: 0.94, blue: 0.45).opacity(pulse * 0.4))
                        )
                        context.fill(
                            Path(ellipseIn: CGRect(x: x - 2, y: y - 2, width: 4, height: 4)),
                            with: .color(Color(red: 1.0, green: 0.98, blue: 0.75).opacity(pulse))
                        )
                    }
                }
            }

            if hasRain {
                for i in 0..<24 {
                    let seed = Double(i) * 1.3
                    let y = (time * 280.0 + seed * 40.0).truncatingRemainder(dividingBy: Double(h + 30)) - 15
                    let x = (Double((i * 43) % 100) / 100.0 * (w + 30)) - 15
                    var drop = Path()
                    drop.move(to: CGPoint(x: x, y: y))
                    drop.addLine(to: CGPoint(x: x - 5, y: y + 14))
                    context.stroke(drop, with: .color(Color.white.opacity(0.42)), lineWidth: 1.2)
                }
            }
        }
        .frame(width: size.width, height: size.height)
    }

    private var accessibilitySummary: String {
        let rain = rainMillimeters >= 5.0
            ? "Lluvia prevista mañana \(Int(rainMillimeters.rounded())) litros por metro cuadrado"
            : "Sin lluvia significativa prevista"
        let hum = humidityPercent.map { ", humedad \($0) por ciento" } ?? ""
        return "\(seasonLabel), \(periodLabel) en \(zoneLabel). \(temperatureCelsius) grados, mínima \(minTemperatureCelsius), máxima \(maxTemperatureCelsius)\(hum). \(moonLabel), \(moonIlluminationPercent) por ciento iluminada. \(rain). \(moonTip)"
    }
}
