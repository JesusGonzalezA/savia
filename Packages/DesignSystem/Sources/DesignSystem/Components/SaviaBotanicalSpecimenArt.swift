import SwiftUI
#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

/// Ilustración botánica de catálogo para cada especie del Herbario Pokédex y Jardín.
/// Muestra foto real (si existe), asset de catálogo `species_<slug>` (si se añade a `SaviaArt.xcassets`)
/// o una ilustración botánica vectorial multicapa adaptada a la familia de la planta.
/// Cuando `isDiscovered == false`, aparece ensombrecida y semitransparente; al descubrirse luce al 100 %.
public struct SaviaBotanicalSpecimenArt: View {
    public enum Archetype: Sendable {
        case monstera
        case vine
        case herb
        case calathea
        case succulent
        case cactus
        case fern
        case ficus
        case palm
        case blossom

        public static func resolve(for scientificName: String) -> Archetype {
            let s = scientificName.lowercased()
            if s.contains("monstera") || s.contains("philodendron") { return .monstera }
            if s.contains("epipremnum") || s.contains("pothos") || s.contains("hedera") || s.contains("chlorophytum") { return .vine }
            if s.contains("rosmarinus") || s.contains("lavandula") || s.contains("thymus") || s.contains("mentha")
                || s.contains("petroselinum") || s.contains("ocimum") || s.contains("salvia") { return .herb }
            if s.contains("goeppertia") || s.contains("calathea") || s.contains("spathiphyllum") || s.contains("anthurium") { return .calathea }
            if s.contains("aloe") || s.contains("echeveria") || s.contains("crassula") || s.contains("dracaena") || s.contains("sansevieria") { return .succulent }
            if s.contains("opuntia") || s.contains("cactus") { return .cactus }
            if s.contains("nephrolepis") { return .fern }
            if s.contains("chrysalidocarpus") || s.contains("chamaedorea") || s.contains("strelitzia") { return .palm }
            if s.contains("rosa") || s.contains("pelargonium") || s.contains("bougainvillea") || s.contains("jasminum")
                || s.contains("citrus") || s.contains("olea") || s.contains("phalaenopsis") { return .blossom }
            return .ficus
        }
    }

    private let scientificName: String
    private let photoData: Data?
    private let size: CGFloat
    private let isDiscovered: Bool

    public init(
        scientificName: String,
        photoData: Data? = nil,
        size: CGFloat = 64,
        isDiscovered: Bool = true
    ) {
        self.scientificName = scientificName
        self.photoData = photoData
        self.size = size
        self.isDiscovered = isDiscovered
    }

    private var catalogAssetName: String {
        let slug = scientificName
            .lowercased()
            .replacingOccurrences(of: " ", with: "_")
            .replacingOccurrences(of: "-", with: "_")
        return "species_\(slug)"
    }

    public var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: SaviaRadius.md, style: .continuous)
                .fill(isDiscovered ? SaviaColor.primaryTint : SaviaColor.surfaceSubtle)

            artworkLayer
                .saturation(isDiscovered ? 1.0 : 0.20)
                .opacity(isDiscovered ? 1.0 : 0.36)

            if !isDiscovered {
                RoundedRectangle(cornerRadius: SaviaRadius.md, style: .continuous)
                    .fill(Color.black.opacity(0.14))
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: SaviaRadius.md, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: SaviaRadius.md, style: .continuous)
                .strokeBorder(
                    isDiscovered ? SaviaColor.primary.opacity(0.22) : SaviaColor.border,
                    lineWidth: 1
                )
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var artworkLayer: some View {
        if let photoData, let image = decodePhoto(photoData) {
            image
                .resizable()
                .scaledToFill()
        } else if let catalogImage = loadBundledAsset(named: catalogAssetName) {
            catalogImage
                .resizable()
                .scaledToFill()
        } else {
            vectorSpecimen(for: Archetype.resolve(for: scientificName))
                .padding(size * 0.10)
        }
    }

    private func vectorSpecimen(for archetype: Archetype) -> some View {
        Canvas { context, canvasSize in
            let w = canvasSize.width
            let h = canvasSize.height
            let cx = w * 0.5

            // Sombra suave bajo la maceta
            var shadow = Path()
            shadow.addEllipse(in: CGRect(x: cx - w * 0.24, y: h * 0.84, width: w * 0.48, height: h * 0.09))
            context.fill(shadow, with: .color(Color.black.opacity(0.12)))

            // Maceta cerámica / terracota
            var pot = Path()
            pot.move(to: CGPoint(x: cx - w * 0.20, y: h * 0.66))
            pot.addLine(to: CGPoint(x: cx + w * 0.20, y: h * 0.66))
            pot.addLine(to: CGPoint(x: cx + w * 0.15, y: h * 0.87))
            pot.addLine(to: CGPoint(x: cx - w * 0.15, y: h * 0.87))
            pot.closeSubpath()
            context.fill(pot, with: .color(SaviaColor.accent))

            let rimRect = CGRect(x: cx - w * 0.23, y: h * 0.62, width: w * 0.46, height: h * 0.07)
            context.fill(
                Path(roundedRect: rimRect, cornerRadius: h * 0.03),
                with: .color(SaviaColor.accentDepth)
            )

            // Follaje específico según familia botánica
            switch archetype {
            case .monstera:
                drawLeaf(context: &context, from: CGPoint(x: cx, y: h * 0.62), to: CGPoint(x: cx - w * 0.22, y: h * 0.20), width: w * 0.30, color: SaviaColor.primaryDepth)
                drawLeaf(context: &context, from: CGPoint(x: cx, y: h * 0.62), to: CGPoint(x: cx + w * 0.20, y: h * 0.16), width: w * 0.32, color: SaviaColor.primary)
                // Fenestraciones características
                for hole in [CGPoint(x: cx + w * 0.12, y: h * 0.28), CGPoint(x: cx - w * 0.14, y: h * 0.32)] {
                    var cut = Path()
                    cut.addEllipse(in: CGRect(x: hole.x - 2.2, y: hole.y - 2.2, width: 4.4, height: 4.4))
                    context.fill(cut, with: .color(SaviaColor.primaryTint))
                }

            case .herb:
                for dx in [-0.18, 0.0, 0.18] {
                    var stem = Path()
                    stem.move(to: CGPoint(x: cx + w * dx * 0.4, y: h * 0.62))
                    stem.addQuadCurve(
                        to: CGPoint(x: cx + w * dx, y: h * 0.14),
                        control: CGPoint(x: cx + w * dx * 0.9, y: h * 0.38)
                    )
                    context.stroke(stem, with: .color(SaviaColor.primaryDepth), lineWidth: 2.2)
                    for step in [0.24, 0.36, 0.48] {
                        let px = cx + w * dx * (1.0 - step * 0.5)
                        let py = h * step
                        var needle = Path()
                        needle.addEllipse(in: CGRect(x: px - 4.5, y: py - 2.2, width: 9.0, height: 4.4))
                        context.fill(needle, with: .color(SaviaColor.primary))
                    }
                    var bloom = Path()
                    bloom.addEllipse(in: CGRect(x: cx + w * dx - 3.2, y: h * 0.11, width: 6.4, height: 6.4))
                    context.fill(bloom, with: .color(SaviaColor.water))
                }

            case .calathea:
                drawLeaf(context: &context, from: CGPoint(x: cx, y: h * 0.62), to: CGPoint(x: cx - w * 0.22, y: h * 0.24), width: w * 0.24, color: SaviaColor.primaryDepth)
                drawLeaf(context: &context, from: CGPoint(x: cx, y: h * 0.62), to: CGPoint(x: cx + w * 0.22, y: h * 0.24), width: w * 0.24, color: SaviaColor.primaryDepth)
                drawLeaf(context: &context, from: CGPoint(x: cx, y: h * 0.62), to: CGPoint(x: cx, y: h * 0.12), width: w * 0.26, color: SaviaColor.primary)
                var vein = Path()
                vein.move(to: CGPoint(x: cx, y: h * 0.54))
                vein.addLine(to: CGPoint(x: cx, y: h * 0.18))
                context.stroke(vein, with: .color(SaviaColor.leafHighlight), lineWidth: 1.8)

            case .succulent:
                for angle in [-0.45, -0.22, 0.0, 0.22, 0.45] {
                    let tipX = cx + CGFloat(sin(angle)) * w * 0.36
                    let tipY = h * 0.62 - CGFloat(cos(angle)) * h * 0.46
                    drawPointedBlade(
                        context: &context,
                        base: CGPoint(x: cx, y: h * 0.63),
                        tip: CGPoint(x: tipX, y: tipY),
                        width: w * 0.13,
                        color: abs(angle) < 0.1 ? SaviaColor.primary : SaviaColor.primaryDepth
                    )
                }

            case .cactus:
                var mainPad = Path()
                mainPad.addEllipse(in: CGRect(x: cx - w * 0.16, y: h * 0.26, width: w * 0.32, height: h * 0.38))
                context.fill(mainPad, with: .color(SaviaColor.primary))
                var sidePad = Path()
                sidePad.addEllipse(in: CGRect(x: cx + w * 0.06, y: h * 0.16, width: w * 0.20, height: h * 0.24))
                context.fill(sidePad, with: .color(SaviaColor.primaryDepth))
                var flower = Path()
                flower.addEllipse(in: CGRect(x: cx - 4, y: h * 0.19, width: 8, height: 8))
                context.fill(flower, with: .color(SaviaColor.accent))

            case .fern, .palm:
                for dir in [-1.0, -0.45, 0.45, 1.0] {
                    var frond = Path()
                    frond.move(to: CGPoint(x: cx, y: h * 0.62))
                    frond.addQuadCurve(
                        to: CGPoint(x: cx + CGFloat(dir) * w * 0.36, y: h * (abs(dir) > 0.7 ? 0.36 : 0.16)),
                        control: CGPoint(x: cx + CGFloat(dir) * w * 0.14, y: h * 0.14)
                    )
                    context.stroke(frond, with: .color(abs(dir) > 0.7 ? SaviaColor.primaryDepth : SaviaColor.primary), lineWidth: w * 0.09)
                }

            case .vine:
                drawLeaf(context: &context, from: CGPoint(x: cx, y: h * 0.62), to: CGPoint(x: cx - w * 0.24, y: h * 0.28), width: w * 0.22, color: SaviaColor.primaryDepth)
                drawLeaf(context: &context, from: CGPoint(x: cx, y: h * 0.62), to: CGPoint(x: cx + w * 0.18, y: h * 0.22), width: w * 0.24, color: SaviaColor.primary)
                drawLeaf(context: &context, from: CGPoint(x: cx + w * 0.10, y: h * 0.64), to: CGPoint(x: cx + w * 0.30, y: h * 0.78), width: w * 0.18, color: SaviaColor.primary)

            case .blossom:
                drawLeaf(context: &context, from: CGPoint(x: cx, y: h * 0.62), to: CGPoint(x: cx - w * 0.22, y: h * 0.30), width: w * 0.22, color: SaviaColor.primaryDepth)
                drawLeaf(context: &context, from: CGPoint(x: cx, y: h * 0.62), to: CGPoint(x: cx + w * 0.22, y: h * 0.30), width: w * 0.22, color: SaviaColor.primary)
                for pt in [CGPoint(x: cx, y: h * 0.20), CGPoint(x: cx - w * 0.15, y: h * 0.25), CGPoint(x: cx + w * 0.15, y: h * 0.24)] {
                    var petal = Path()
                    petal.addEllipse(in: CGRect(x: pt.x - w * 0.09, y: pt.y - w * 0.09, width: w * 0.18, height: w * 0.18))
                    context.fill(petal, with: .color(SaviaColor.warn))
                }

            case .ficus:
                var trunk = Path()
                trunk.move(to: CGPoint(x: cx, y: h * 0.63))
                trunk.addLine(to: CGPoint(x: cx, y: h * 0.28))
                context.stroke(trunk, with: .color(SaviaColor.accentDepth), lineWidth: 2.5)
                drawLeaf(context: &context, from: CGPoint(x: cx, y: h * 0.50), to: CGPoint(x: cx - w * 0.24, y: h * 0.30), width: w * 0.22, color: SaviaColor.primaryDepth)
                drawLeaf(context: &context, from: CGPoint(x: cx, y: h * 0.46), to: CGPoint(x: cx + w * 0.24, y: h * 0.26), width: w * 0.22, color: SaviaColor.primary)
                drawLeaf(context: &context, from: CGPoint(x: cx, y: h * 0.38), to: CGPoint(x: cx, y: h * 0.12), width: w * 0.25, color: SaviaColor.primary)
            }
        }
    }

    private func drawLeaf(
        context: inout GraphicsContext,
        from base: CGPoint,
        to tip: CGPoint,
        width: CGFloat,
        color: Color
    ) {
        let dx = tip.x - base.x
        let dy = tip.y - base.y
        let len = max(hypot(dx, dy), 1)
        let nx = -dy / len
        let ny = dx / len
        let mid = CGPoint(x: (base.x + tip.x) * 0.5, y: (base.y + tip.y) * 0.5)

        var path = Path()
        path.move(to: base)
        path.addQuadCurve(
            to: tip,
            control: CGPoint(x: mid.x + nx * width, y: mid.y + ny * width)
        )
        path.addQuadCurve(
            to: base,
            control: CGPoint(x: mid.x - nx * width, y: mid.y - ny * width)
        )
        path.closeSubpath()
        context.fill(path, with: .color(color))
    }

    private func drawPointedBlade(
        context: inout GraphicsContext,
        base: CGPoint,
        tip: CGPoint,
        width: CGFloat,
        color: Color
    ) {
        var path = Path()
        path.move(to: CGPoint(x: base.x - width * 0.5, y: base.y))
        path.addQuadCurve(
            to: tip,
            control: CGPoint(x: (base.x + tip.x) * 0.5 - width * 0.4, y: (base.y + tip.y) * 0.5)
        )
        path.addQuadCurve(
            to: CGPoint(x: base.x + width * 0.5, y: base.y),
            control: CGPoint(x: (base.x + tip.x) * 0.5 + width * 0.4, y: (base.y + tip.y) * 0.5)
        )
        path.closeSubpath()
        context.fill(path, with: .color(color))
    }

    private func decodePhoto(_ data: Data) -> Image? {
        #if os(iOS)
        UIImage(data: data).map(Image.init(uiImage:))
        #elseif os(macOS)
        NSImage(data: data).map(Image.init(nsImage:))
        #else
        nil
        #endif
    }

    private func loadBundledAsset(named name: String) -> Image? {
        #if os(iOS)
        UIImage(named: name, in: .module, compatibleWith: nil).map(Image.init(uiImage:))
        #elseif os(macOS)
        Bundle.module.image(forResource: name).map(Image.init(nsImage:))
        #else
        nil
        #endif
    }
}
