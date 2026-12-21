import SwiftUI

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

// MARK: - Colors

/// Paleta semántica "Botánica viva y táctil" sincronizada con `docs/diseno/tokens.json`.
/// Todos los pares cumplen WCAG 2.1 AA en modo claro y oscuro.
public enum SaviaColor: Sendable {
    public static let bg = adaptive(light: 0xF7F3EA, dark: 0x131A15)
    public static let surface = adaptive(light: 0xFFFDF8, dark: 0x1C261F)
    public static let surfaceSubtle = adaptive(light: 0xEFE8D8, dark: 0x253329)

    public static let text = adaptive(light: 0x1C2920, dark: 0xF0F4EF)
    public static let textMuted = adaptive(light: 0x4D5C51, dark: 0xAAB8AE)

    public static let primary = adaptive(light: 0x2A7B46, dark: 0x68D388)
    public static let primaryDepth = adaptive(light: 0x1B5730, dark: 0x3DA15C)
    public static let onPrimary = adaptive(light: 0xFFFFFF, dark: 0x0B1F12)
    public static let primaryTint = adaptive(light: 0xE2F5E8, dark: 0x1A3624)

    public static let accent = adaptive(light: 0xC45125, dark: 0xF0946E)
    public static let accentDepth = adaptive(light: 0x943816, dark: 0xC26642)
    public static let onAccent = adaptive(light: 0xFFFFFF, dark: 0x1F120C)

    public static let water = adaptive(light: 0x1A73A8, dark: 0x6BC2F5)
    public static let waterDepth = adaptive(light: 0x11527A, dark: 0x3E94C7)
    public static let waterTint = adaptive(light: 0xDFF1FC, dark: 0x173142)

    public static let warn = adaptive(light: 0x9A5B00, dark: 0xF2C14E)
    public static let warnTint = adaptive(light: 0xFDF0D2, dark: 0x382D14)

    public static let danger = adaptive(light: 0xB42E22, dark: 0xF58478)
    public static let dangerDepth = adaptive(light: 0x821E15, dark: 0xC25247)
    public static let dangerTint = adaptive(light: 0xFCE4E1, dark: 0x3B211E)

    public static let border = adaptive(light: 0xDFD4BE, dark: 0x2F4035)
    public static let borderStrong = adaptive(light: 0xC4B497, dark: 0x465E4F)

    public static let soilBase = adaptive(light: 0x3B2C1E, dark: 0x3B2C1E)
    public static let soilRawBase = adaptive(light: 0x57412C, dark: 0x57412C)
    public static let onSoil = adaptive(light: 0xFAF3E6, dark: 0xFAF3E6)
    public static let onSoilMuted = adaptive(light: 0xD9C8B2, dark: 0xD9C8B2)

    public static let hankoRed = adaptive(light: 0xC8281E, dark: 0xC8281E)
    public static let hankoPaper = adaptive(light: 0xFFF9F0, dark: 0xFFF9F0)
    public static let leafHighlight = adaptive(light: 0x4CD462, dark: 0x7AE888)

    public static let gardenStreamTop = adaptive(light: 0x164E3F, dark: 0x0F382D)
    public static let gardenStreamBottom = adaptive(light: 0x297D60, dark: 0x1D5C46)
    public static let pondTop = adaptive(light: 0x104556, dark: 0x0C3340)
    public static let pondBottom = adaptive(light: 0x1F7682, dark: 0x175962)
    public static let sanctuaryTop = adaptive(light: 0x1B3538, dark: 0x112325)
    public static let sanctuaryBottom = adaptive(light: 0x2E5955, dark: 0x20403D)
    public static let onHeader = adaptive(light: 0xFFFFFF, dark: 0xFFFFFF)
    public static let onHeaderMuted = adaptive(light: 0xD8F3EE, dark: 0xCBEAE4)
    public static let streamPillTop = adaptive(light: 0xE3F4FE, dark: 0x1A3A4F)
    public static let streamPillBottom = adaptive(light: 0xC4E6FB, dark: 0x142D3E)
    public static let streamPillBorder = adaptive(light: 0x6BC2F5, dark: 0x4EA8DE)

    fileprivate static func hex(_ value: UInt32) -> Color {
        Color(
            red: Double((value >> 16) & 0xFF) / 255.0,
            green: Double((value >> 8) & 0xFF) / 255.0,
            blue: Double(value & 0xFF) / 255.0
        )
    }

    private static func adaptive(light: UInt32, dark: UInt32) -> Color {
        #if canImport(UIKit)
        Color(
            uiColor: UIColor { traits in
                let hex = traits.userInterfaceStyle == .dark ? dark : light
                return UIColor(
                    red: CGFloat((hex >> 16) & 0xFF) / 255,
                    green: CGFloat((hex >> 8) & 0xFF) / 255,
                    blue: CGFloat(hex & 0xFF) / 255,
                    alpha: 1
                )
            }
        )
        #elseif canImport(AppKit)
        Color(
            nsColor: NSColor(name: nil) { appearance in
                let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                let hex = isDark ? dark : light
                return NSColor(
                    srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
                    green: CGFloat((hex >> 8) & 0xFF) / 255,
                    blue: CGFloat(hex & 0xFF) / 255,
                    alpha: 1
                )
            }
        )
        #else
        Color(
            red: Double((light >> 16) & 0xFF) / 255,
            green: Double((light >> 8) & 0xFF) / 255,
            blue: Double(light & 0xFF) / 255
        )
        #endif
    }
}

// MARK: - Dynamic Sky Palette

public enum SaviaSkyPeriod: String, Sendable, Equatable {
    case dawn
    case morning
    case afternoon
    case dusk
    case night
}

public enum SaviaSeasonTheme: String, Sendable, Equatable {
    case spring
    case summer
    case autumn
    case winter
}

public struct SaviaSkyPalette: Sendable {
    public let gradientTop: Color
    public let gradientBottom: Color
    public let depthColor: Color
    public let celestialColor: Color
    public let foreground: Color
    public let pillBackground: Color
    public let hillBack: Color
    public let hillFront: Color

    public static func make(period: SaviaSkyPeriod, season: SaviaSeasonTheme) -> SaviaSkyPalette {
        switch period {
        case .night:
            return SaviaSkyPalette(
                gradientTop: SaviaColor.hex(0x16213E),
                gradientBottom: SaviaColor.hex(0x23395B),
                depthColor: SaviaColor.hex(0x0E162B),
                celestialColor: SaviaColor.hex(0xF6E5A7),
                foreground: SaviaColor.hex(0xF8F9FA),
                pillBackground: Color.white.opacity(0.16),
                hillBack: SaviaColor.hex(0x1E4638),
                hillFront: SaviaColor.hex(0x17362C)
            )
        case .dawn:
            return SaviaSkyPalette(
                gradientTop: SaviaColor.hex(0x3D4C84),
                gradientBottom: SaviaColor.hex(0xB85D6E),
                depthColor: SaviaColor.hex(0x2A345C),
                celestialColor: SaviaColor.hex(0xFFD166),
                foreground: SaviaColor.hex(0xFFFFFF),
                pillBackground: Color.black.opacity(0.22),
                hillBack: seasonHillBack(season),
                hillFront: seasonHillFront(season)
            )
        case .dusk:
            return SaviaSkyPalette(
                gradientTop: SaviaColor.hex(0x4A306D),
                gradientBottom: SaviaColor.hex(0xB9553B),
                depthColor: SaviaColor.hex(0x33204D),
                celestialColor: SaviaColor.hex(0xFFBE55),
                foreground: SaviaColor.hex(0xFFFFFF),
                pillBackground: Color.black.opacity(0.22),
                hillBack: seasonHillBack(season),
                hillFront: seasonHillFront(season)
            )
        case .morning, .afternoon:
            switch season {
            case .spring:
                return SaviaSkyPalette(
                    gradientTop: SaviaColor.hex(period == .morning ? 0x227093 : 0x1E6091),
                    gradientBottom: SaviaColor.hex(0x2E8B57),
                    depthColor: SaviaColor.hex(0x185038),
                    celestialColor: SaviaColor.hex(0xFFD166),
                    foreground: SaviaColor.hex(0xFFFFFF),
                    pillBackground: Color.black.opacity(0.22),
                    hillBack: seasonHillBack(season),
                    hillFront: seasonHillFront(season)
                )
            case .summer:
                return SaviaSkyPalette(
                    gradientTop: SaviaColor.hex(period == .morning ? 0x1B6CA8 : 0x0F4C81),
                    gradientBottom: SaviaColor.hex(period == .morning ? 0x2B82A4 : 0x1F6E8C),
                    depthColor: SaviaColor.hex(0x103F5E),
                    celestialColor: SaviaColor.hex(0xFFE066),
                    foreground: SaviaColor.hex(0xFFFFFF),
                    pillBackground: Color.black.opacity(0.22),
                    hillBack: seasonHillBack(season),
                    hillFront: seasonHillFront(season)
                )
            case .autumn:
                return SaviaSkyPalette(
                    gradientTop: SaviaColor.hex(0x3D5A80),
                    gradientBottom: SaviaColor.hex(0xA44A2C),
                    depthColor: SaviaColor.hex(0x6D301C),
                    celestialColor: SaviaColor.hex(0xFFD166),
                    foreground: SaviaColor.hex(0xFFFFFF),
                    pillBackground: Color.black.opacity(0.22),
                    hillBack: seasonHillBack(season),
                    hillFront: seasonHillFront(season)
                )
            case .winter:
                return SaviaSkyPalette(
                    gradientTop: SaviaColor.hex(0x274C77),
                    gradientBottom: SaviaColor.hex(0x3C6E71),
                    depthColor: SaviaColor.hex(0x1B3552),
                    celestialColor: SaviaColor.hex(0xF6F0D8),
                    foreground: SaviaColor.hex(0xFFFFFF),
                    pillBackground: Color.black.opacity(0.24),
                    hillBack: seasonHillBack(season),
                    hillFront: seasonHillFront(season)
                )
            }
        }
    }

    private static func seasonHillBack(_ season: SaviaSeasonTheme) -> Color {
        switch season {
        case .spring: SaviaColor.hex(0x2F855A)
        case .summer: SaviaColor.hex(0x24724E)
        case .autumn: SaviaColor.hex(0x8C4A27)
        case .winter: SaviaColor.hex(0x32575B)
        }
    }

    private static func seasonHillFront(_ season: SaviaSeasonTheme) -> Color {
        switch season {
        case .spring: SaviaColor.hex(0x1F5E3F)
        case .summer: SaviaColor.hex(0x185237)
        case .autumn: SaviaColor.hex(0x63331A)
        case .winter: SaviaColor.hex(0x223E42)
        }
    }
}

// MARK: - Typography

/// Escala tipográfica redondeada escalable con Dynamic Type (`.rounded`, enérgica y cercana).
public enum SaviaTypography: Sendable {
    public static let display: Font = .system(.largeTitle, design: .rounded, weight: .heavy)
    public static let title: Font = .system(.title2, design: .rounded, weight: .bold)
    public static let headline: Font = .system(.title3, design: .rounded, weight: .bold)
    public static let bodyStrong: Font = .system(.callout, design: .rounded, weight: .bold)
    public static let body: Font = .system(.subheadline, design: .rounded, weight: .medium)
    public static let subhead: Font = .system(.footnote, design: .rounded, weight: .regular)
    public static let caption: Font = .system(.caption, design: .rounded, weight: .bold)
    public static let micro: Font = .system(.caption2, design: .rounded, weight: .bold)
}

// MARK: - Spacing

public enum SaviaSpacing: Sendable {
    public static let xs: CGFloat = 4
    public static let sm: CGFloat = 8
    public static let md: CGFloat = 12
    public static let lg: CGFloat = 16
    public static let xl: CGFloat = 24
    public static let xxl: CGFloat = 32
    public static let xxxl: CGFloat = 48
}

// MARK: - Radius

public enum SaviaRadius: Sendable {
    public static let xs: CGFloat = 8
    public static let sm: CGFloat = 12
    public static let md: CGFloat = 16
    public static let lg: CGFloat = 20
    public static let xl: CGFloat = 28
    public static let pill: CGFloat = 999
}

// MARK: - Border

public enum SaviaBorder: Sendable {
    public static let standard: CGFloat = 1.5
    public static let emphasis: CGFloat = 2.0
    public static let focus: CGFloat = 2.5
}

// MARK: - Depth (3D Tactile Edge)

public enum SaviaDepth: Sendable {
    public static let chip: CGFloat = 2
    public static let card: CGFloat = 3
    public static let button: CGFloat = 4
}

// MARK: - Touch Target

public enum SaviaTouchTarget: Sendable {
    public static let minSize: CGFloat = 44
    public static let buttonHeight: CGFloat = 48
    public static let fabSize: CGFloat = 56
}
