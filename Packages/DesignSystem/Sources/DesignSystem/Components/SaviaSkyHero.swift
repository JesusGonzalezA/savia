import SwiftUI

/// Cabecera viva dinámica para la pantalla Hoy: cambia de cielo, luz y atmósfera
/// según la estación, la hora del día, la fase lunar y el tiempo meteorológico.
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
        mascotMood: SaviaSproutMascot.Mood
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
    }

    public var body: some View {
        let palette = SaviaSkyPalette.make(period: period, season: seasonTheme)
        let hasRain = rainMillimeters >= 5.0

        ZStack(alignment: .bottom) {
            // Cielo degradado
            LinearGradient(
                colors: [palette.gradientTop, palette.gradientBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Decoración del cielo (sol/luna, estrellas o gotas)
            skyDecorations(palette: palette, hasRain: hasRain)

            // Colinas suaves inferiores
            HStack(spacing: -40) {
                Ellipse()
                    .fill(palette.hillBack)
                    .frame(width: 260, height: 84)
                    .offset(y: 44)
                Ellipse()
                    .fill(palette.hillFront)
                    .frame(width: 260, height: 96)
                    .offset(y: 48)
            }
            .frame(maxWidth: .infinity, alignment: .center)
            .allowsHitTesting(false)

            // Contenido legible
            VStack(alignment: .leading, spacing: SaviaSpacing.md) {
                // Píldoras superiores: Estación · Momento · Zona
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: SaviaSpacing.xs) {
                        skyPill(icon: seasonIcon, text: seasonLabel, palette: palette)
                        skyPill(icon: periodIcon, text: periodLabel, palette: palette)
                        skyPill(icon: "mappin", text: zoneLabel, palette: palette)
                    }
                }

                HStack(alignment: .center, spacing: SaviaSpacing.md) {
                    VStack(alignment: .leading, spacing: SaviaSpacing.xs) {
                        Text("\(temperatureCelsius)°")
                            .font(SaviaTypography.display)
                            .foregroundStyle(palette.foreground)
                        Text("Mín \(minTemperatureCelsius)° · Máx \(maxTemperatureCelsius)°")
                            .font(SaviaTypography.caption)
                            .foregroundStyle(palette.foreground.opacity(0.92))
                        Text(greeting)
                            .font(SaviaTypography.subhead.weight(.semibold))
                            .foregroundStyle(palette.foreground)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    SaviaSproutMascot(mood: mascotMood, size: 78)
                }

                // Tira inferior: Luna + humedad / lluvia
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: SaviaSpacing.xs) {
                        skyPill(
                            icon: moonSymbol,
                            text: "\(moonLabel) · \(moonIlluminationPercent)%",
                            palette: palette
                        )
                        if let humidityPercent {
                            skyPill(icon: "humidity.fill", text: "\(humidityPercent)% hum.", palette: palette)
                        }
                        if hasRain {
                            skyPill(
                                icon: "cloud.rain.fill",
                                text: "Lluvia \(Int(rainMillimeters.rounded())) l/m²",
                                palette: palette
                            )
                        } else {
                            skyPill(icon: "drop", text: "Sin lluvia mañana", palette: palette)
                        }
                    }
                }

                Text(moonTip)
                    .font(SaviaTypography.caption)
                    .foregroundStyle(palette.foreground.opacity(0.92))
            }
            .padding(SaviaSpacing.lg)
        }
        .clipShape(RoundedRectangle(cornerRadius: SaviaRadius.xl, style: .continuous))
        .background {
            RoundedRectangle(cornerRadius: SaviaRadius.xl, style: .continuous)
                .fill(palette.depthColor)
                .offset(y: SaviaDepth.button)
        }
        .padding(.bottom, SaviaDepth.button)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilitySummary)
    }

    @ViewBuilder
    private func skyDecorations(palette: SaviaSkyPalette, hasRain: Bool) -> some View {
        GeometryReader { geo in
            // Astro principal
            Circle()
                .fill(palette.celestialColor.opacity(0.22))
                .frame(width: 96, height: 96)
                .position(x: geo.size.width * 0.84, y: geo.size.height * 0.24)
            Circle()
                .fill(palette.celestialColor)
                .frame(width: 42, height: 42)
                .position(x: geo.size.width * 0.84, y: geo.size.height * 0.24)

            if period == .night {
                ForEach(0..<7, id: \.self) { index in
                    Circle()
                        .fill(Color.white.opacity(0.65))
                        .frame(width: index.isMultiple(of: 2) ? 3 : 2, height: index.isMultiple(of: 2) ? 3 : 2)
                        .position(
                            x: geo.size.width * CGFloat([0.12, 0.28, 0.42, 0.56, 0.67, 0.21, 0.72][index]),
                            y: geo.size.height * CGFloat([0.18, 0.12, 0.22, 0.10, 0.28, 0.36, 0.14][index])
                        )
                }
            }

            if hasRain {
                ForEach(0..<6, id: \.self) { index in
                    Capsule()
                        .fill(Color.white.opacity(0.35))
                        .frame(width: 2, height: 12)
                        .rotationEffect(.degrees(18))
                        .position(
                            x: geo.size.width * CGFloat([0.16, 0.32, 0.48, 0.62, 0.74, 0.90][index]),
                            y: geo.size.height * CGFloat([0.34, 0.26, 0.40, 0.22, 0.36, 0.32][index])
                        )
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func skyPill(icon: String, text: String, palette: SaviaSkyPalette) -> some View {
        HStack(spacing: SaviaSpacing.xs) {
            Image(systemName: icon)
                .font(SaviaTypography.caption)
                .accessibilityHidden(true)
            Text(text)
                .font(SaviaTypography.caption)
        }
        .foregroundStyle(palette.foreground)
        .padding(.horizontal, SaviaSpacing.sm + 2)
        .padding(.vertical, SaviaSpacing.xs + 2)
        .background(palette.pillBackground, in: Capsule())
    }

    private var accessibilitySummary: String {
        let rain = rainMillimeters >= 5.0
            ? "Lluvia prevista mañana \(Int(rainMillimeters.rounded())) litros por metro cuadrado"
            : "Sin lluvia significativa prevista"
        let hum = humidityPercent.map { ", humedad \($0) por ciento" } ?? ""
        return "\(seasonLabel), \(periodLabel) en \(zoneLabel). \(temperatureCelsius) grados, mínima \(minTemperatureCelsius), máxima \(maxTemperatureCelsius)\(hum). \(moonLabel), \(moonIlluminationPercent) por ciento iluminada. \(rain). \(moonTip)"
    }
}
