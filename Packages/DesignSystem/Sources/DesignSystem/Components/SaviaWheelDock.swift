import SwiftUI
#if os(iOS)
import UIKit
#endif

/// Elemento de navegación para el menú inferior `SaviaWheelDock` ("Arroyo Flotante").
public struct SaviaWheelTabItem: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let icon: String
    public let selectedIcon: String

    public init(id: String, title: String, icon: String, selectedIcon: String) {
        self.id = id
        self.title = title
        self.icon = icon
        self.selectedIcon = selectedIcon
    }
}

/// Menú inferior "Arroyo Flotante": cápsula orgánica sólida tipo piedra pulida con 4 áreas táctiles
/// amplias sin inclinación ni solapamiento (compatible con `TabView(.page)`), donde una burbuja de
/// agua cristalina se desliza suavemente hasta la pestaña activa.
public struct SaviaWheelDock: View {
    private let items: [SaviaWheelTabItem]
    @Binding private var selectedID: String

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var streamNamespace

    public init(items: [SaviaWheelTabItem], selectedID: Binding<String>) {
        self.items = items
        self._selectedID = selectedID
    }

    private var isUITestMode: Bool {
        ProcessInfo.processInfo.arguments.contains("UITEST_MODE")
    }

    private var shouldAnimate: Bool {
        !reduceMotion && !isUITestMode
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)

        HStack(spacing: 4) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                tabButton(item: item, index: index)
            }
        }
        .padding(6)
        .background {
            ZStack {
                shape
                    .fill(SaviaColor.borderStrong)
                    .offset(y: 3.5)

                shape
                    .fill(SaviaColor.surface)
                    .overlay {
                        shape
                            .strokeBorder(SaviaColor.borderStrong, lineWidth: SaviaBorder.emphasis)
                    }
                    .shadow(color: Color.black.opacity(0.20), radius: 14, x: 0, y: 6)
            }
        }
        .frame(maxWidth: 382)
        .padding(.horizontal, SaviaSpacing.md)
        .padding(.top, 6)
        .padding(.bottom, 6)
        .animation(shouldAnimate ? .spring(response: 0.34, dampingFraction: 0.78) : nil, value: selectedID)
    }

    private func tabButton(item: SaviaWheelTabItem, index: Int) -> some View {
        let isSelected = (item.id == selectedID)
        let pillShape = RoundedRectangle(cornerRadius: 20, style: .continuous)

        return Button {
            select(item.id)
        } label: {
            VStack(spacing: 4) {
                Image(systemName: isSelected ? item.selectedIcon : item.icon)
                    .font(.system(size: 19, weight: .bold, design: .rounded))
                    .scaleEffect(isSelected ? 1.08 : 1.0)

                Text(item.title)
                    .font(SaviaTypography.micro)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .foregroundStyle(isSelected ? SaviaColor.water : SaviaColor.textMuted)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background {
                if isSelected {
                    ZStack {
                        pillShape
                            .fill(
                                LinearGradient(
                                    colors: [SaviaColor.streamPillTop, SaviaColor.streamPillBottom],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                        pillShape
                            .strokeBorder(SaviaColor.streamPillBorder, lineWidth: 1.5)
                    }
                    .matchedGeometryEffect(id: "savia_active_water_pill", in: streamNamespace)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(item.title)
        .accessibilityIdentifier("savia_tab_\(item.id)")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .accessibilityHint("Pestaña \(index + 1) de \(items.count)")
    }

    private func select(_ id: String) {
        guard selectedID != id else { return }
        if shouldAnimate {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                selectedID = id
            }
        } else {
            selectedID = id
        }
        #if os(iOS)
        if !isUITestMode {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
        #endif
    }
}
