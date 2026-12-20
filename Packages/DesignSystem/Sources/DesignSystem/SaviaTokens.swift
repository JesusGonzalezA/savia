import SwiftUI

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

// MARK: - Colors

/// Paleta semántica "Botánica cálida" sincronizada con `docs/diseno/tokens.json`.
/// Todos los pares cumplen WCAG 2.1 AA en modo claro y oscuro.
public enum SaviaColor: Sendable {
    public static let bg = adaptive(light: 0xF6F1E7, dark: 0x141A16)
    public static let surface = adaptive(light: 0xFFFDF8, dark: 0x1D2620)
    public static let surfaceSubtle = adaptive(light: 0xEFE7D6, dark: 0x26322A)

    public static let text = adaptive(light: 0x1E2B22, dark: 0xEEF1EC)
    public static let textMuted = adaptive(light: 0x525F54, dark: 0xA9B5AC)

    public static let primary = adaptive(light: 0x2F5D46, dark: 0x7FC29B)
    public static let onPrimary = adaptive(light: 0xFFFFFF, dark: 0x0E1A13)
    public static let primaryTint = adaptive(light: 0xE5EFE9, dark: 0x1F3629)

    public static let accent = adaptive(light: 0xA64D2B, dark: 0xE5916A)
    public static let onAccent = adaptive(light: 0xFFFFFF, dark: 0x1F120C)

    public static let water = adaptive(light: 0x236082, dark: 0x7DB9DB)
    public static let waterTint = adaptive(light: 0xE2EEF5, dark: 0x1C303D)

    public static let warn = adaptive(light: 0x875500, dark: 0xE5B756)
    public static let warnTint = adaptive(light: 0xF7EBD6, dark: 0x362C17)

    public static let danger = adaptive(light: 0x9E3426, dark: 0xF08A7A)
    public static let dangerTint = adaptive(light: 0xF9E5E2, dark: 0x3A221F)

    public static let border = adaptive(light: 0xE2D7C3, dark: 0x2E3D33)
    public static let borderStrong = adaptive(light: 0xC9BA9F, dark: 0x43574A)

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

// MARK: - Typography

/// Escala tipográfica escalable con Dynamic Type (`.serif` para títulos, `.default` para cuerpo).
public enum SaviaTypography: Sendable {
    public static let display: Font = .system(.largeTitle, design: .serif, weight: .semibold)
    public static let title: Font = .system(.title2, design: .serif, weight: .semibold)
    public static let headline: Font = .system(.title3, design: .serif, weight: .semibold)
    public static let bodyStrong: Font = .system(.callout, design: .default, weight: .semibold)
    public static let body: Font = .system(.subheadline, design: .default, weight: .regular)
    public static let subhead: Font = .system(.footnote, design: .default, weight: .regular)
    public static let caption: Font = .system(.caption, design: .default, weight: .semibold)
    public static let micro: Font = .system(.caption2, design: .default, weight: .semibold)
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
    public static let standard: CGFloat = 1
    public static let emphasis: CGFloat = 1.5
    public static let focus: CGFloat = 2.5
}

// MARK: - Touch Target

public enum SaviaTouchTarget: Sendable {
    public static let minSize: CGFloat = 44
    public static let buttonHeight: CGFloat = 48
    public static let fabSize: CGFloat = 56
}
