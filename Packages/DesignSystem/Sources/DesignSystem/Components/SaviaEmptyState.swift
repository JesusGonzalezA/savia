import SwiftUI

/// Estado vacío con mascota botánica propia de Savia, título, mensaje y acción opcional.
public struct SaviaEmptyState: View {
    private let icon: String
    private let title: String
    private let message: String
    private let mood: SaviaSproutMascot.Mood
    private let useLeafIllustration: Bool
    private let actionTitle: String?
    private let action: (() -> Void)?

    public init(
        icon: String,
        title: String,
        message: String,
        mood: SaviaSproutMascot.Mood = .curious,
        useLeafIllustration: Bool = false,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.icon = icon
        self.title = title
        self.message = message
        self.mood = mood
        self.useLeafIllustration = useLeafIllustration
        self.actionTitle = actionTitle
        self.action = action
    }

    public var body: some View {
        VStack(spacing: SaviaSpacing.sm) {
            if useLeafIllustration {
                Image("monstera_leaf", bundle: .module)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 88, height: 54)
                    .padding(.bottom, SaviaSpacing.xs)
                    .accessibilityHidden(true)
            } else {
                SaviaSproutMascot(mood: mood, size: 76)
                    .padding(.bottom, SaviaSpacing.xs)
            }

            Text(title)
                .font(SaviaTypography.headline)
                .foregroundStyle(SaviaColor.text)
                .multilineTextAlignment(.center)

            Text(message)
                .font(SaviaTypography.subhead)
                .foregroundStyle(SaviaColor.textMuted)
                .multilineTextAlignment(.center)

            if let actionTitle, let action {
                SaviaButton(actionTitle, size: .compact, icon: icon, action: action)
                    .padding(.top, SaviaSpacing.sm)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, SaviaSpacing.lg)
        .padding(.vertical, SaviaSpacing.xl)
        .background(
            SaviaColor.surface,
            in: RoundedRectangle(cornerRadius: SaviaRadius.lg, style: .continuous)
        )
        .background {
            RoundedRectangle(cornerRadius: SaviaRadius.lg, style: .continuous)
                .fill(SaviaColor.borderStrong)
                .offset(y: SaviaDepth.card)
        }
        .overlay {
            RoundedRectangle(cornerRadius: SaviaRadius.lg, style: .continuous)
                .strokeBorder(SaviaColor.borderStrong, lineWidth: SaviaBorder.emphasis)
        }
        .padding(.bottom, SaviaDepth.card)
    }
}
