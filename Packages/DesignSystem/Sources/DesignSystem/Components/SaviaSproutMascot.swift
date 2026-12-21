import SwiftUI

/// Mascota botánica propia de Savia (maceta de terracota con brote vivo y expresiones).
public struct SaviaSproutMascot: View {
    public enum Mood: Sendable {
        case happy
        case watering
        case celebrating
        case sleepy
        case curious
    }

    private let mood: Mood
    private let size: CGFloat

    public init(mood: Mood = .happy, size: CGFloat = 72) {
        self.mood = mood
        self.size = size
    }

    public var body: some View {
        ZStack {
            // Hojas del brote
            Ellipse()
                .fill(SaviaColor.primary)
                .frame(width: size * 0.34, height: size * 0.19)
                .rotationEffect(.degrees(mood == .celebrating ? -38 : (mood == .sleepy ? -15 : -28)))
                .offset(x: -size * 0.15, y: -size * 0.28)

            Ellipse()
                .fill(SaviaColor.primaryDepth)
                .frame(width: size * 0.34, height: size * 0.19)
                .rotationEffect(.degrees(mood == .celebrating ? 38 : (mood == .sleepy ? 15 : 28)))
                .offset(x: size * 0.15, y: -size * 0.28)

            // Tallo
            Capsule()
                .fill(SaviaColor.primaryDepth)
                .frame(width: size * 0.07, height: size * 0.28)
                .offset(y: -size * 0.16)

            // Cuerpo de la maceta
            RoundedRectangle(cornerRadius: size * 0.14, style: .continuous)
                .fill(SaviaColor.accent)
                .frame(width: size * 0.56, height: size * 0.42)
                .overlay(alignment: .bottom) {
                    RoundedRectangle(cornerRadius: size * 0.08, style: .continuous)
                        .fill(SaviaColor.accentDepth.opacity(0.45))
                        .frame(height: size * 0.08)
                }
                .offset(y: size * 0.18)

            // Borde superior de la maceta
            RoundedRectangle(cornerRadius: size * 0.07, style: .continuous)
                .fill(SaviaColor.accentDepth)
                .frame(width: size * 0.66, height: size * 0.13)
                .offset(y: -size * 0.01)

            // Expresión facial
            faceView
                .offset(y: size * 0.18)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var faceView: some View {
        switch mood {
        case .sleepy:
            HStack(spacing: size * 0.12) {
                Capsule()
                    .fill(SaviaColor.onAccent)
                    .frame(width: size * 0.09, height: size * 0.03)
                Capsule()
                    .fill(SaviaColor.onAccent)
                    .frame(width: size * 0.09, height: size * 0.03)
            }
        case .celebrating:
            VStack(spacing: size * 0.04) {
                HStack(spacing: size * 0.13) {
                    Circle().fill(SaviaColor.onAccent).frame(width: size * 0.07, height: size * 0.07)
                    Circle().fill(SaviaColor.onAccent).frame(width: size * 0.07, height: size * 0.07)
                }
                Capsule()
                    .fill(SaviaColor.onAccent)
                    .frame(width: size * 0.15, height: size * 0.07)
            }
        case .watering:
            VStack(spacing: size * 0.04) {
                HStack(spacing: size * 0.13) {
                    Circle().fill(SaviaColor.onAccent).frame(width: size * 0.07, height: size * 0.07)
                    Circle().fill(SaviaColor.onAccent).frame(width: size * 0.07, height: size * 0.07)
                }
                Circle()
                    .fill(SaviaColor.onAccent)
                    .frame(width: size * 0.07, height: size * 0.07)
            }
        case .curious:
            VStack(spacing: size * 0.04) {
                HStack(spacing: size * 0.13) {
                    Circle().fill(SaviaColor.onAccent).frame(width: size * 0.08, height: size * 0.08)
                    Circle().fill(SaviaColor.onAccent).frame(width: size * 0.05, height: size * 0.05)
                }
                Capsule()
                    .fill(SaviaColor.onAccent)
                    .frame(width: size * 0.10, height: size * 0.035)
            }
        case .happy:
            VStack(spacing: size * 0.04) {
                HStack(spacing: size * 0.13) {
                    Circle().fill(SaviaColor.onAccent).frame(width: size * 0.07, height: size * 0.07)
                    Circle().fill(SaviaColor.onAccent).frame(width: size * 0.07, height: size * 0.07)
                }
                Capsule()
                    .fill(SaviaColor.onAccent)
                    .frame(width: size * 0.13, height: size * 0.035)
            }
        }
    }
}
