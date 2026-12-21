import SwiftUI
#if os(iOS)
import UIKit
#endif

/// Elemento de navegación para la rueda botánica `SaviaWheelDock`.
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

/// Barra de navegación en forma de rueda/brújula botánica táctil (100% opaca y alto contraste).
/// Admite tanto toque directo en cada medallón como deslizar el dedo horizontalmente sobre la rueda.
public struct SaviaWheelDock: View {
    private let items: [SaviaWheelTabItem]
    @Binding private var selectedID: String

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var lastHapticID: String?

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

    private var selectedIndex: Int {
        items.firstIndex { $0.id == selectedID } ?? 0
    }

    private var dialAngleDegrees: Double {
        guard items.count > 1 else { return 0 }
        let normalized = (Double(selectedIndex) / Double(items.count - 1)) * 2.0 - 1.0
        return normalized * 30.0
    }

    public var body: some View {
        let dockHeight: CGFloat = 84
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                // Base 3D táctil desplazada hacia abajo para efecto de botón de juego
                SaviaWheelArchShape(archRise: 14, bottomCornerRadius: SaviaRadius.xl)
                    .fill(SaviaColor.borderStrong)
                    .offset(y: SaviaDepth.button)

                // Superficie sólida principal de la rueda
                SaviaWheelArchShape(archRise: 14, bottomCornerRadius: SaviaRadius.xl)
                    .fill(SaviaColor.surface)
                    .overlay {
                        dialOverlay
                            .clipShape(SaviaWheelArchShape(archRise: 14, bottomCornerRadius: SaviaRadius.xl))
                            .allowsHitTesting(false)
                    }
                    .overlay {
                        SaviaWheelArchShape(archRise: 14, bottomCornerRadius: SaviaRadius.xl)
                            .strokeBorder(SaviaColor.borderStrong, lineWidth: SaviaBorder.emphasis)
                    }
                    .shadow(color: Color.black.opacity(0.22), radius: 14, x: 0, y: 6)

                // Medallones dispuestos sobre la curva de la rueda
                HStack(spacing: 0) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        wheelButton(item: item, index: index)
                    }
                }
                .padding(.horizontal, SaviaSpacing.sm)
                .padding(.bottom, 10)
            }
            .frame(width: geo.size.width, height: dockHeight)
            .contentShape(Rectangle())
            .simultaneousGesture(
                DragGesture(minimumDistance: 14)
                    .onChanged { value in
                        let width = max(geo.size.width, 1)
                        let fraction = min(max(value.location.x / width, 0), 0.9999)
                        let targetIndex = Int(fraction * CGFloat(items.count))
                        guard items.indices.contains(targetIndex) else { return }
                        let targetID = items[targetIndex].id
                        if targetID != selectedID {
                            select(id: targetID, triggerHaptic: true)
                        }
                    }
                    .onEnded { _ in
                        lastHapticID = nil
                    }
            )
        }
        .frame(maxWidth: 344, minHeight: dockHeight, maxHeight: dockHeight)
        .padding(.horizontal, SaviaSpacing.md)
        .padding(.top, 10)
        .padding(.bottom, 6)
    }

    private var dialOverlay: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height + 112)
            let outerRadius: CGFloat = 158
            let innerTickRadius: CGFloat = 148
            let outerTickRadius: CGFloat = 156

            // Arco guía fino de brújula
            var arc = Path()
            arc.addArc(
                center: center,
                radius: outerRadius,
                startAngle: .degrees(-128),
                endAngle: .degrees(-52),
                clockwise: false
            )
            context.stroke(arc, with: .color(SaviaColor.border), lineWidth: 1.5)

            // Marcas de grado rotativas
            let totalTicks = 24
            for i in 0...totalTicks {
                let baseDeg = -132.0 + (Double(i) / Double(totalTicks)) * 84.0
                let rad = (baseDeg + dialAngleDegrees * 0.45) * .pi / 180.0
                let isMajor = i % 4 == 0
                let r1 = isMajor ? innerTickRadius - 4 : innerTickRadius
                let p1 = CGPoint(x: center.x + cos(rad) * r1, y: center.y + sin(rad) * r1)
                let p2 = CGPoint(x: center.x + cos(rad) * outerTickRadius, y: center.y + sin(rad) * outerTickRadius)
                var tick = Path()
                tick.move(to: p1)
                tick.addLine(to: p2)
                context.stroke(
                    tick,
                    with: .color(SaviaColor.borderStrong.opacity(isMajor ? 0.65 : 0.35)),
                    lineWidth: isMajor ? 2 : 1
                )
            }

            // Indicador esmeralda giratorio apuntando a la pestaña activa
            let pointerRad = (-90.0 + dialAngleDegrees) * .pi / 180.0
            let tip = CGPoint(x: center.x + cos(pointerRad) * 165, y: center.y + sin(pointerRad) * 165)
            let perp = pointerRad + .pi / 2
            let leftBase = CGPoint(
                x: center.x + cos(pointerRad) * 155 + cos(perp) * 5.5,
                y: center.y + sin(pointerRad) * 155 + sin(perp) * 5.5
            )
            let rightBase = CGPoint(
                x: center.x + cos(pointerRad) * 155 - cos(perp) * 5.5,
                y: center.y + sin(pointerRad) * 155 - sin(perp) * 5.5
            )
            var pointer = Path()
            pointer.move(to: tip)
            pointer.addLine(to: leftBase)
            pointer.addLine(to: rightBase)
            pointer.closeSubpath()
            context.fill(pointer, with: .color(SaviaColor.primary.opacity(0.85)))
        }
        .animation(shouldAnimate ? .spring(response: 0.34, dampingFraction: 0.78) : nil, value: selectedID)
    }

    private func wheelButton(item: SaviaWheelTabItem, index: Int) -> some View {
        let isSelected = item.id == selectedID
        let arcOffset: CGFloat = (index == 0 || index == items.count - 1) ? 3 : -5
        let liftOffset: CGFloat = isSelected ? -6 : 0
        let circleSize: CGFloat = isSelected ? 48 : 42

        return Button {
            select(id: item.id, triggerHaptic: true)
        } label: {
            VStack(spacing: 2) {
                ZStack {
                    if isSelected {
                        Circle()
                            .fill(SaviaColor.primaryDepth)
                            .frame(width: circleSize, height: circleSize)
                            .offset(y: 3)
                    }

                    Circle()
                        .fill(isSelected ? SaviaColor.primary : SaviaColor.surfaceSubtle)
                        .frame(width: circleSize, height: circleSize)
                        .overlay {
                            Circle()
                                .strokeBorder(
                                    isSelected ? SaviaColor.primaryDepth.opacity(0.45) : SaviaColor.border,
                                    lineWidth: isSelected ? 1.5 : 1.5
                                )
                        }

                    Image(systemName: isSelected ? item.selectedIcon : item.icon)
                        .font(.system(size: isSelected ? 19 : 17, weight: .bold, design: .rounded))
                        .foregroundStyle(isSelected ? SaviaColor.onPrimary : SaviaColor.textMuted)
                }
                .frame(height: 50, alignment: .bottom)

                Text(item.title)
                    .font(SaviaTypography.micro)
                    .foregroundStyle(isSelected ? SaviaColor.primary : SaviaColor.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .frame(maxWidth: .infinity, minHeight: 54)
            .offset(y: arcOffset + liftOffset)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .animation(shouldAnimate ? .spring(response: 0.30, dampingFraction: 0.72) : nil, value: isSelected)
        .accessibilityLabel(item.title)
        .accessibilityIdentifier("savia_tab_\(item.id)")
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .accessibilityHint("Pestaña \(index + 1) de \(items.count)")
    }

    private func select(id: String, triggerHaptic: Bool) {
        if shouldAnimate {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.76)) {
                selectedID = id
            }
        } else {
            selectedID = id
        }

        #if os(iOS)
        if triggerHaptic && !isUITestMode && lastHapticID != id {
            lastHapticID = id
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.impactOccurred()
        }
        #endif
    }
}

/// Forma de arco suave superior para el cuerpo sólido de la rueda de navegación.
private struct SaviaWheelArchShape: InsettableShape {
    let archRise: CGFloat
    let bottomCornerRadius: CGFloat
    var insetAmount: CGFloat = 0

    func inset(by amount: CGFloat) -> SaviaWheelArchShape {
        var copy = self
        copy.insetAmount += amount
        return copy
    }

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: insetAmount, dy: insetAmount)
        let cr = min(bottomCornerRadius, r.height * 0.45)
        let topSideY = r.minY + archRise

        var path = Path()
        path.move(to: CGPoint(x: r.minX + cr, y: r.maxY))
        path.addLine(to: CGPoint(x: r.maxX - cr, y: r.maxY))
        path.addArc(
            center: CGPoint(x: r.maxX - cr, y: r.maxY - cr),
            radius: cr,
            startAngle: .degrees(90),
            endAngle: .degrees(0),
            clockwise: true
        )
        path.addLine(to: CGPoint(x: r.maxX, y: topSideY + cr * 0.65))
        path.addQuadCurve(
            to: CGPoint(x: r.maxX - cr * 0.7, y: topSideY),
            control: CGPoint(x: r.maxX, y: topSideY)
        )
        path.addQuadCurve(
            to: CGPoint(x: r.minX + cr * 0.7, y: topSideY),
            control: CGPoint(x: r.midX, y: r.minY - archRise * 0.35)
        )
        path.addQuadCurve(
            to: CGPoint(x: r.minX, y: topSideY + cr * 0.65),
            control: CGPoint(x: r.minX, y: topSideY)
        )
        path.addLine(to: CGPoint(x: r.minX, y: r.maxY - cr))
        path.addArc(
            center: CGPoint(x: r.minX + cr, y: r.maxY - cr),
            radius: cr,
            startAngle: .degrees(180),
            endAngle: .degrees(90),
            clockwise: true
        )
        path.closeSubpath()
        return path
    }
}
