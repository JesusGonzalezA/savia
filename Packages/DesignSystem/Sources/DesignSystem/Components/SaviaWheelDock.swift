import SwiftUI
#if os(iOS)
import UIKit
#endif

/// Elemento de navegación para la rueda botánica giratoria `SaviaWheelDock`.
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

/// Rueda botánica giratoria real con coordenadas polares, giro 1:1 al arrastrar,
/// inercia ligera, marcas/radios que rotan físicamente y háptico de retén.
public struct SaviaWheelDock: View {
    private let items: [SaviaWheelTabItem]
    @Binding private var selectedID: String

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var liveDragDegrees: Double = 0
    @State private var previewIndex: Int?

    private let dockHeight: CGFloat = 108
    private let wheelRadius: CGFloat = 250
    private let medallionRadius: CGFloat = 224
    private let wheelCenterY: CGFloat = 262
    private let slotStepDegrees: Double = 13.5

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

    private func baseAngle(for index: Int) -> Double {
        let mid = Double(items.count - 1) / 2.0
        return (Double(index) - mid) * slotStepDegrees
    }

    private var baseWheelDegrees: Double {
        -baseAngle(for: selectedIndex) * 0.40
    }

    private var effectiveWheelDegrees: Double {
        baseWheelDegrees + liveDragDegrees
    }

    private var highlightedIndex: Int {
        previewIndex ?? selectedIndex
    }

    public var body: some View {
        GeometryReader { geo in
            let midX = geo.size.width / 2

            ZStack {
                // Disco circular 3D giratorio que asoma desde abajo
                Circle()
                    .fill(SaviaColor.borderStrong)
                    .frame(width: wheelRadius * 2, height: wheelRadius * 2)
                    .position(x: midX, y: wheelCenterY + 3.5)

                Circle()
                    .fill(SaviaColor.surface)
                    .frame(width: wheelRadius * 2, height: wheelRadius * 2)
                    .overlay {
                        rotatingCompassDial
                    }
                    .overlay {
                        Circle()
                            .strokeBorder(SaviaColor.borderStrong, lineWidth: 2.5)
                    }
                    .shadow(color: Color.black.opacity(0.20), radius: 14, x: 0, y: -2)
                    .position(x: midX, y: wheelCenterY)

                // Indicador esmeralda fijo en el ápice superior de la rueda
                ApexPointerShape()
                    .fill(SaviaColor.primary)
                    .frame(width: 14, height: 9)
                    .shadow(color: SaviaColor.primaryDepth.opacity(0.4), radius: 2, x: 0, y: 1)
                    .position(x: midX, y: 6)
                    .allowsHitTesting(false)

                // Medallones colocados por coordenadas polares reales sobre el aro giratorio
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    let thetaDeg = baseAngle(for: index) + effectiveWheelDegrees
                    let thetaRad = thetaDeg * .pi / 180.0
                    let x = midX + sin(thetaRad) * medallionRadius
                    let y = wheelCenterY - cos(thetaRad) * medallionRadius
                    let isHighlighted = (index == highlightedIndex)
                    let isActuallySelected = (item.id == selectedID)

                    wheelMedallion(
                        item: item,
                        index: index,
                        isHighlighted: isHighlighted,
                        isActuallySelected: isActuallySelected,
                        tiltDegrees: thetaDeg * 0.25
                    )
                    .position(x: x, y: y + (isHighlighted ? -4 : 3))
                }
            }
            .frame(width: geo.size.width, height: dockHeight)
            .clipped()
            .contentShape(Rectangle())
            .simultaneousGesture(
                DragGesture(minimumDistance: 10)
                    .onChanged { value in
                        let rawDegrees = (Double(value.translation.width) / Double(medallionRadius)) * (180.0 / .pi)
                        let maxLeft = -(Double(items.count - 1 - selectedIndex) * slotStepDegrees) - 6.0
                        let maxRight = (Double(selectedIndex) * slotStepDegrees) + 6.0
                        let clamped: Double
                        if rawDegrees < maxLeft {
                            clamped = maxLeft + (rawDegrees - maxLeft) * 0.25
                        } else if rawDegrees > maxRight {
                            clamped = maxRight + (rawDegrees - maxRight) * 0.25
                        } else {
                            clamped = rawDegrees
                        }
                        liveDragDegrees = clamped

                        let stepDelta = Int((-rawDegrees / slotStepDegrees).rounded())
                        let candidate = min(max(selectedIndex + stepDelta, 0), items.count - 1)
                        if candidate != previewIndex {
                            previewIndex = candidate
                            triggerSelectionHaptic()
                        }
                    }
                    .onEnded { value in
                        let predictedDegrees = (Double(value.predictedEndTranslation.width) / Double(medallionRadius)) * (180.0 / .pi)
                        let rawDelta = Int((-predictedDegrees / slotStepDegrees).rounded())
                        let clampedDelta = min(max(rawDelta, -3), 3)
                        let targetIndex = min(max(selectedIndex + clampedDelta, 0), items.count - 1)
                        let targetID = items[targetIndex].id

                        if shouldAnimate {
                            withAnimation(.spring(response: 0.34, dampingFraction: 0.76)) {
                                liveDragDegrees = 0
                                previewIndex = nil
                                selectedID = targetID
                            }
                        } else {
                            liveDragDegrees = 0
                            previewIndex = nil
                            selectedID = targetID
                        }

                        if targetIndex != selectedIndex {
                            triggerImpactHaptic()
                        }
                    }
            )
        }
        .frame(maxWidth: 390, minHeight: dockHeight, maxHeight: dockHeight)
    }

    private var rotatingCompassDial: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let ringRadius = wheelRadius - 14
            let innerRadius = wheelRadius - 62

            // Anillo interior guía
            var ring = Path()
            ring.addEllipse(in: CGRect(
                x: center.x - ringRadius,
                y: center.y - ringRadius,
                width: ringRadius * 2,
                height: ringRadius * 2
            ))
            context.stroke(ring, with: .color(SaviaColor.border), lineWidth: 1.5)

            // 48 marcas de grado en la corona
            let totalTicks = 48
            for i in 0..<totalTicks {
                let rad = (Double(i) * (360.0 / Double(totalTicks))) * .pi / 180.0
                let isMajor = i % 4 == 0
                let r1 = isMajor ? ringRadius - 12 : ringRadius - 6
                let p1 = CGPoint(x: center.x + cos(rad) * r1, y: center.y + sin(rad) * r1)
                let p2 = CGPoint(x: center.x + cos(rad) * ringRadius, y: center.y + sin(rad) * ringRadius)
                var tick = Path()
                tick.move(to: p1)
                tick.addLine(to: p2)
                context.stroke(
                    tick,
                    with: .color(SaviaColor.borderStrong.opacity(isMajor ? 0.65 : 0.35)),
                    lineWidth: isMajor ? 2 : 1
                )
            }

            // Radios botánicos suaves cada 15° para hacer evidente el giro físico
            for i in 0..<24 {
                let rad = (Double(i) * 15.0) * .pi / 180.0
                let p1 = CGPoint(x: center.x + cos(rad) * innerRadius, y: center.y + sin(rad) * innerRadius)
                let p2 = CGPoint(x: center.x + cos(rad) * (ringRadius - 16), y: center.y + sin(rad) * (ringRadius - 16))
                var spoke = Path()
                spoke.move(to: p1)
                spoke.addLine(to: p2)
                context.stroke(
                    spoke,
                    with: .color(SaviaColor.border.opacity(i % 2 == 0 ? 0.55 : 0.25)),
                    lineWidth: 1
                )
            }
        }
        .rotationEffect(.degrees(effectiveWheelDegrees))
        .animation(shouldAnimate && previewIndex == nil ? .spring(response: 0.36, dampingFraction: 0.78) : nil, value: effectiveWheelDegrees)
        .allowsHitTesting(false)
    }

    private func wheelMedallion(
        item: SaviaWheelTabItem,
        index: Int,
        isHighlighted: Bool,
        isActuallySelected: Bool,
        tiltDegrees: Double
    ) -> some View {
        let circleSize: CGFloat = isHighlighted ? 46 : 40

        return Button {
            selectByTap(item.id)
        } label: {
            VStack(spacing: 3) {
                ZStack {
                    if isHighlighted {
                        Circle()
                            .fill(SaviaColor.primaryDepth)
                            .frame(width: circleSize, height: circleSize)
                            .offset(y: 3)
                    }

                    Circle()
                        .fill(isHighlighted ? SaviaColor.primary : SaviaColor.surfaceSubtle)
                        .frame(width: circleSize, height: circleSize)
                        .overlay {
                            Circle()
                                .strokeBorder(
                                    isHighlighted ? SaviaColor.primaryDepth.opacity(0.45) : SaviaColor.border,
                                    lineWidth: 1.5
                                )
                        }

                    Image(systemName: isHighlighted ? item.selectedIcon : item.icon)
                        .font(.system(size: isHighlighted ? 18 : 16, weight: .bold, design: .rounded))
                        .foregroundStyle(isHighlighted ? SaviaColor.onPrimary : SaviaColor.textMuted)
                }
                .frame(width: 48, height: 48, alignment: .bottom)

                Text(item.title)
                    .font(SaviaTypography.micro)
                    .foregroundStyle(isHighlighted ? SaviaColor.primary : SaviaColor.textMuted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .frame(minWidth: 52, minHeight: 58)
            .rotationEffect(.degrees(tiltDegrees))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .animation(shouldAnimate && previewIndex == nil ? .spring(response: 0.34, dampingFraction: 0.76) : nil, value: isHighlighted)
        .accessibilityLabel(item.title)
        .accessibilityIdentifier("savia_tab_\(item.id)")
        .accessibilityAddTraits(isActuallySelected ? [.isSelected] : [])
        .accessibilityHint("Pestaña \(index + 1) de \(items.count). Desliza horizontalmente para girar la rueda.")
    }

    private func selectByTap(_ id: String) {
        if shouldAnimate {
            withAnimation(.spring(response: 0.34, dampingFraction: 0.76)) {
                liveDragDegrees = 0
                previewIndex = nil
                selectedID = id
            }
        } else {
            liveDragDegrees = 0
            previewIndex = nil
            selectedID = id
        }
        triggerImpactHaptic()
    }

    private func triggerSelectionHaptic() {
        #if os(iOS)
        guard !isUITestMode else { return }
        UISelectionFeedbackGenerator().selectionChanged()
        #endif
    }

    private func triggerImpactHaptic() {
        #if os(iOS)
        guard !isUITestMode else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        #endif
    }
}

private struct ApexPointerShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}
