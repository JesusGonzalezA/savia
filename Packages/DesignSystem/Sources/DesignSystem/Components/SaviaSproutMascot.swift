import SwiftUI

/// Mascota oficial de Savia: Monsti (espíritu *Monstera deliciosa* ilustrado).
/// Respira de forma orgánica, cambia de expresión según el estado real del jardín
/// y realiza un breve salto alegre al registrar un riego.
public struct SaviaSproutMascot: View {
    public enum Mood: Sendable {
        case happy
        case thirsty
        case watering
        case celebrating
        case sleepy
        case curious
    }

    private let mood: Mood
    private let size: CGFloat
    private let celebrationTrigger: Int
    private let isActive: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hopOffset: CGFloat = 0
    @State private var hopScale: CGFloat = 1

    public init(
        mood: Mood = .happy,
        size: CGFloat = 96,
        celebrationTrigger: Int = 0,
        isActive: Bool = true
    ) {
        self.mood = mood
        self.size = size
        self.celebrationTrigger = celebrationTrigger
        self.isActive = isActive
    }

    private var assetName: String {
        switch mood {
        case .celebrating:
            "monsti_celebrating"
        case .thirsty, .watering:
            "monsti_thirsty"
        case .sleepy:
            "monsti_sleeping"
        case .happy, .curious:
            "monsti_happy"
        }
    }

    private var isAnimationPaused: Bool {
        !isActive || reduceMotion || ProcessInfo.processInfo.arguments.contains("UITEST_MODE")
    }

    public var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: isAnimationPaused)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let breathe = isAnimationPaused ? 1.0 : (1.0 + sin(t * 2.1) * 0.028)
            let squashX = isAnimationPaused ? 1.0 : (1.0 - sin(t * 2.1) * 0.014)
            let sway = isAnimationPaused ? 0.0 : sin(t * 1.45) * (mood == .thirsty ? 1.2 : 2.2)
            let droop = (mood == .thirsty || mood == .watering) ? 3.0 : 0.0

            Image(assetName, bundle: .module)
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
                .scaleEffect(x: squashX * hopScale, y: breathe * hopScale, anchor: .bottom)
                .rotationEffect(.degrees(sway), anchor: .bottom)
                .offset(y: droop + hopOffset)
                .shadow(color: .black.opacity(0.24), radius: 5, x: 0, y: 4)
        }
        .accessibilityHidden(true)
        .onChange(of: celebrationTrigger) { _, _ in
            guard !isAnimationPaused else { return }
            triggerHop()
        }
    }

    private func triggerHop() {
        withAnimation(.spring(response: 0.24, dampingFraction: 0.5)) {
            hopOffset = -14
            hopScale = 1.08
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(220))
            withAnimation(.spring(response: 0.34, dampingFraction: 0.56)) {
                hopOffset = 0
                hopScale = 1.0
            }
        }
    }
}
