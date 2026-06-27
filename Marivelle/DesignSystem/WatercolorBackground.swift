import SwiftUI

struct WatercolorBackground: View {
    var palette: Palette
    var animated: Bool = true
    var showGulls: Bool = true

    @Environment(\.calmReducedMotion) private var reducedMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: reducedMotion || !animated)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                drawBase(context: &context, size: size)
                drawWashes(context: &context, size: size, time: t)
                drawGrain(context: &context, size: size)
                if showGulls { drawGulls(context: &context, size: size, time: t) }
            }
            .ignoresSafeArea()
        }
        .background(palette.skyBottom.ignoresSafeArea())
    }

    private func drawBase(context: inout GraphicsContext, size: CGSize) {
        let rect = CGRect(origin: .zero, size: size)
        context.fill(Path(rect), with: .linearGradient(
            Gradient(colors: [palette.skyTop, palette.skyBottom, palette.seaTop.opacity(0.6)]),
            startPoint: .zero,
            endPoint: CGPoint(x: 0, y: size.height)))
    }

    private func drawWashes(context: inout GraphicsContext, size: CGSize, time: Double) {
        let blobs: [(x: Double, y: Double, r: Double, color: Color, phase: Double)] = [
            (0.2, 0.18, 0.5, palette.foam.opacity(0.25), 0),
            (0.8, 0.3, 0.6, palette.calm.opacity(0.20), 1.4),
            (0.5, 0.7, 0.8, palette.seaTop.opacity(0.22), 2.1),
            (0.15, 0.85, 0.55, palette.seaBottom.opacity(0.18), 3.2),
            (0.85, 0.92, 0.5, palette.accent.opacity(0.12), 0.7)
        ]
        for blob in blobs {
            let drift = sin(time * 0.12 + blob.phase) * 0.02
            let cx = (blob.x + drift) * size.width
            let cy = (blob.y + drift * 0.5) * size.height
            let radius = blob.r * size.width
            let rect = CGRect(x: cx - radius, y: cy - radius, width: radius * 2, height: radius * 2)
            context.fill(Path(ellipseIn: rect), with: .radialGradient(
                Gradient(colors: [blob.color, blob.color.opacity(0)]),
                center: CGPoint(x: cx, y: cy),
                startRadius: 0,
                endRadius: radius))
        }
    }

    private func drawGrain(context: inout GraphicsContext, size: CGSize) {
        var rng = Rng(seed: 4242)
        context.opacity = palette.isNight ? 0.05 : 0.07
        for _ in 0..<220 {
            let x = rng.range(0, 1) * size.width
            let y = rng.range(0, 1) * size.height
            let s = rng.range(0.6, 1.6)
            let rect = CGRect(x: x, y: y, width: s, height: s)
            context.fill(Path(ellipseIn: rect), with: .color(palette.ink))
        }
        context.opacity = 1
    }

    private func drawGulls(context: inout GraphicsContext, size: CGSize, time: Double) {
        let gulls: [(base: Double, y: Double, speed: Double, scale: Double)] = [
            (0.1, 0.16, 0.03, 1.0),
            (0.6, 0.10, 0.024, 0.8),
            (0.35, 0.22, 0.02, 0.6)
        ]
        context.opacity = palette.isNight ? 0.3 : 0.45
        for gull in gulls {
            let progress = (gull.base + time * gull.speed).truncatingRemainder(dividingBy: 1.2) - 0.1
            let x = progress * size.width
            let flap = sin(time * 4 + gull.base * 10)
            let y = gull.y * size.height + flap * 3
            var path = Path()
            let w = 16 * gull.scale
            path.move(to: CGPoint(x: x - w, y: y + abs(flap) * 4 * gull.scale))
            path.addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: x - w * 0.5, y: y - 4 * gull.scale))
            path.addQuadCurve(to: CGPoint(x: x + w, y: y + abs(flap) * 4 * gull.scale), control: CGPoint(x: x + w * 0.5, y: y - 4 * gull.scale))
            context.stroke(path, with: .color(palette.ink), lineWidth: 1.6 * gull.scale)
        }
        context.opacity = 1
    }
}
