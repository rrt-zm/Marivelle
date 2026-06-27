import SwiftUI

struct BayRenderer: View {
    let sim: BaySimulation
    let palette: Palette
    let boatStyleId: String
    let hintActive: Bool
    let hintLevel: Double
    let reducedMotion: Bool

    var body: some View {
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size)
            let time = sim.elapsed
            drawSky(&context, rect)
            drawMoon(&context, rect)
            drawWater(&context, rect, time: time)
            drawSeabed(&context, rect)
            drawLocks(&context, rect)
            drawReefs(&context, rect)
            drawWhirlpools(&context, rect, time: time)
            drawMills(&context, rect)
            drawCreatures(&context, rect, time: time)
            drawDebris(&context, rect)
            drawBoats(&context, rect)
            drawIndicators(&context, rect)
        }
    }

    private func y(_ level: Double, _ rect: CGRect) -> CGFloat {
        rect.minY + rect.height * (1 - CGFloat(level))
    }

    private func x(_ value: Double, _ rect: CGRect) -> CGFloat {
        rect.minX + rect.width * CGFloat(value)
    }

    private func drawSky(_ context: inout GraphicsContext, _ rect: CGRect) {
        context.fill(Path(rect), with: .linearGradient(
            Gradient(colors: [palette.skyTop, palette.skyBottom]),
            startPoint: rect.origin,
            endPoint: CGPoint(x: rect.minX, y: rect.maxY * 0.6)))
    }

    private func drawMoon(_ context: inout GraphicsContext, _ rect: CGRect) {
        guard palette.isNight else { return }
        let phase = sim.moonPhase
        let mx = rect.minX + rect.width * (0.2 + 0.6 * phase)
        let my = rect.minY + rect.height * (0.2 - 0.08 * sin(phase * .pi))
        let radius = rect.width * 0.07
        let moonRect = CGRect(x: mx - radius, y: my - radius, width: radius * 2, height: radius * 2)
        context.fill(Path(ellipseIn: moonRect.insetBy(dx: -radius, dy: -radius)), with: .radialGradient(
            Gradient(colors: [palette.foam.opacity(0.4), palette.foam.opacity(0)]),
            center: CGPoint(x: mx, y: my), startRadius: radius, endRadius: radius * 3))
        context.fill(Path(ellipseIn: moonRect), with: .color(palette.foam.opacity(0.92)))
    }

    private func surfacePath(_ rect: CGRect) -> Path {
        var path = Path()
        let heights = sim.field.heights
        let count = heights.count
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: y(heights[0], rect)))
        for i in 1..<count {
            let px = rect.minX + rect.width * CGFloat(i) / CGFloat(count - 1)
            path.addLine(to: CGPoint(x: px, y: y(heights[i], rect)))
        }
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }

    private func drawWater(_ context: inout GraphicsContext, _ rect: CGRect, time: Double) {
        let path = surfacePath(rect)
        context.fill(path, with: .linearGradient(
            Gradient(colors: [palette.seaTop, palette.seaBottom, palette.seaDeep]),
            startPoint: CGPoint(x: rect.midX, y: y(sim.targetLevel, rect)),
            endPoint: CGPoint(x: rect.midX, y: rect.maxY)))

        var foam = Path()
        let heights = sim.field.heights
        let count = heights.count
        foam.move(to: CGPoint(x: rect.minX, y: y(heights[0], rect)))
        for i in 1..<count {
            let px = rect.minX + rect.width * CGFloat(i) / CGFloat(count - 1)
            foam.addLine(to: CGPoint(x: px, y: y(heights[i], rect)))
        }
        context.stroke(foam, with: .color(palette.foam.opacity(0.85)), lineWidth: 2.2)

        var rippleContext = context
        rippleContext.clip(to: path)
        for line in 1...4 {
            let depth = Double(line) / 5.0
            var ripple = Path()
            let baseLevel = sim.targetLevel - depth * 0.16
            let yy = y(baseLevel, rect)
            ripple.move(to: CGPoint(x: rect.minX, y: yy))
            var px = rect.minX
            while px < rect.maxX {
                let wob = sin(Double(px) * 0.05 + time * 1.5 + depth * 6) * 2
                ripple.addLine(to: CGPoint(x: px, y: yy + wob))
                px += 8
            }
            rippleContext.stroke(ripple, with: .color(palette.foam.opacity(0.10)), lineWidth: 1.4)
        }
    }

    private func drawSeabed(_ context: inout GraphicsContext, _ rect: CGRect) {
        var path = Path()
        let bedTop = rect.maxY - rect.height * 0.06
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: bedTop))
        var px = rect.minX
        while px <= rect.maxX {
            let wob = sin(Double(px) * 0.04) * 4
            path.addLine(to: CGPoint(x: px, y: bedTop + wob))
            px += 12
        }
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        context.fill(path, with: .color(palette.sand.opacity(0.9)))
    }

    private func drawReefs(_ context: inout GraphicsContext, _ rect: CGRect) {
        for reef in sim.level.reefs {
            let cx = x(reef.x, rect)
            let halfW = CGFloat(reef.halfWidth) * rect.width
            let top = y(reef.crest, rect)
            var path = Path()
            path.move(to: CGPoint(x: cx - halfW, y: rect.maxY))
            path.addQuadCurve(to: CGPoint(x: cx - halfW * 0.3, y: top + 6), control: CGPoint(x: cx - halfW, y: top + 14))
            path.addQuadCurve(to: CGPoint(x: cx, y: top), control: CGPoint(x: cx - halfW * 0.1, y: top - 6))
            path.addQuadCurve(to: CGPoint(x: cx + halfW * 0.3, y: top + 6), control: CGPoint(x: cx + halfW * 0.1, y: top - 6))
            path.addQuadCurve(to: CGPoint(x: cx + halfW, y: rect.maxY), control: CGPoint(x: cx + halfW, y: top + 14))
            path.closeSubpath()
            context.fill(path, with: .color(palette.rock))
            context.stroke(path, with: .color(palette.ink.opacity(0.5)), lineWidth: 1.5)
        }
    }

    private func drawLocks(_ context: inout GraphicsContext, _ rect: CGRect) {
        for lock in sim.level.locks {
            let cx = x(lock.x, rect)
            let top = y(lock.wallHeight, rect)
            let width: CGFloat = 10
            let wall = CGRect(x: cx - width / 2, y: top, width: width, height: rect.maxY - top)
            context.fill(Path(roundedRect: wall, cornerRadius: 3), with: .color(palette.rock.opacity(0.95)))
            context.stroke(Path(roundedRect: wall, cornerRadius: 3), with: .color(palette.ink.opacity(0.5)), lineWidth: 1.4)
            let cap = CGRect(x: cx - width, y: top - 6, width: width * 2, height: 8)
            context.fill(Path(roundedRect: cap, cornerRadius: 3), with: .color(palette.ink.opacity(0.7)))
        }
    }

    private func drawWhirlpools(_ context: inout GraphicsContext, _ rect: CGRect, time: Double) {
        for pool in sim.level.whirlpools {
            let cx = x(pool.x, rect)
            let cy = y(sim.field.height(at: pool.x), rect) + 6
            let maxR = CGFloat(pool.radius) * rect.width
            var spiral = Path()
            let turns = 3.0
            let steps = 60
            for s in 0...steps {
                let frac = Double(s) / Double(steps)
                let angle = frac * turns * 2 * .pi + (reducedMotion ? 0 : time * 2)
                let r = maxR * CGFloat(frac)
                let pt = CGPoint(x: cx + cos(angle) * Double(r), y: cy + sin(angle) * Double(r) * 0.4)
                if s == 0 { spiral.move(to: pt) } else { spiral.addLine(to: pt) }
            }
            context.stroke(spiral, with: .color(palette.foam.opacity(0.5)), lineWidth: 1.6)
        }
    }

    private func drawMills(_ context: inout GraphicsContext, _ rect: CGRect) {
        for mill in sim.mills {
            let cx = x(mill.def.x, rect)
            let markY = y(mill.def.mark, rect)
            let bandTop = y(mill.def.mark + mill.def.tolerance, rect)
            let bandBottom = y(mill.def.mark - mill.def.tolerance, rect)
            let band = CGRect(x: cx - 34, y: bandTop, width: 68, height: bandBottom - bandTop)
            context.fill(Path(roundedRect: band, cornerRadius: 4), with: .color((mill.complete ? palette.goal : palette.calm).opacity(0.22)))
            var mark = Path()
            mark.move(to: CGPoint(x: cx - 36, y: markY))
            mark.addLine(to: CGPoint(x: cx + 36, y: markY))
            context.stroke(mark, with: .color((mill.complete ? palette.goal : palette.accent)), style: StrokeStyle(lineWidth: 1.6, dash: [4, 3]))

            let post = CGRect(x: cx - 4, y: rect.minY + rect.height * 0.16, width: 8, height: rect.maxY - (rect.minY + rect.height * 0.16))
            context.fill(Path(post), with: .color(palette.rock.opacity(0.6)))
            let houseRect = CGRect(x: cx - 22, y: rect.minY + rect.height * 0.10, width: 44, height: 36)
            context.fill(Path(roundedRect: houseRect, cornerRadius: 6), with: .color(palette.paper.opacity(0.95)))
            context.stroke(Path(roundedRect: houseRect, cornerRadius: 6), with: .color(palette.ink.opacity(0.6)), lineWidth: 1.4)
            var roof = Path()
            roof.move(to: CGPoint(x: cx - 26, y: rect.minY + rect.height * 0.10))
            roof.addLine(to: CGPoint(x: cx, y: rect.minY + rect.height * 0.10 - 18))
            roof.addLine(to: CGPoint(x: cx + 26, y: rect.minY + rect.height * 0.10))
            roof.closeSubpath()
            context.fill(roof, with: .color(palette.accent.opacity(0.85)))

            let wheelCenter = CGPoint(x: cx, y: rect.minY + rect.height * 0.10 + 30)
            let wheelRadius: CGFloat = 18
            let wheelRect = CGRect(x: wheelCenter.x - wheelRadius, y: wheelCenter.y - wheelRadius, width: wheelRadius * 2, height: wheelRadius * 2)
            context.stroke(Path(ellipseIn: wheelRect), with: .color(palette.ink.opacity(0.7)), lineWidth: 2)
            for spoke in 0..<6 {
                let angle = Double(spoke) / 6 * 2 * .pi + mill.wheelAngle
                var line = Path()
                line.move(to: wheelCenter)
                line.addLine(to: CGPoint(x: wheelCenter.x + cos(angle) * Double(wheelRadius), y: wheelCenter.y + sin(angle) * Double(wheelRadius)))
                context.stroke(line, with: .color(palette.ink.opacity(0.55)), lineWidth: 1.6)
            }
            if mill.complete {
                context.draw(Text(Image(systemName: "checkmark.seal.fill")).foregroundColor(palette.goal), at: CGPoint(x: cx, y: rect.minY + rect.height * 0.10 - 26))
            }
        }
    }

    private func drawCreatures(_ context: inout GraphicsContext, _ rect: CGRect, time: Double) {
        for creature in sim.creatures {
            var cx = x(creature.def.x, rect)
            var cy: CGFloat
            if creature.freed {
                let dir: CGFloat = creature.def.x < 0.5 ? -1 : 1
                cx += dir * CGFloat(creature.swimProgress) * rect.width * 0.4
                cy = y(sim.field.height(at: creature.def.x) - 0.05, rect)
            } else {
                cy = y(creature.def.perch, rect) + CGFloat(creature.floatOffset) * rect.height
            }
            let alpha = creature.freed ? max(0, 1 - creature.swimProgress) : 1
            drawCreatureBody(&context, kind: creature.def.kind, center: CGPoint(x: cx, y: cy), alpha: alpha)
            if !creature.freed && creature.liftProgress > 0 {
                let ringRect = CGRect(x: cx - 18, y: cy - 18, width: 36, height: 36)
                context.stroke(Path(ellipseIn: ringRect).trimmedPath(from: 0, to: CGFloat(creature.liftProgress)), with: .color(palette.goal), lineWidth: 2.4)
            }
        }
    }

    private func drawCreatureBody(_ context: inout GraphicsContext, kind: CreatureKind, center: CGPoint, alpha: Double) {
        let ink = palette.ink.opacity(0.8 * alpha)
        switch kind {
        case .turtle:
            let shell = CGRect(x: center.x - 12, y: center.y - 8, width: 24, height: 16)
            context.fill(Path(ellipseIn: shell), with: .color(palette.goal.opacity(0.85 * alpha)))
            context.stroke(Path(ellipseIn: shell), with: .color(ink), lineWidth: 1.4)
            context.fill(Path(ellipseIn: CGRect(x: center.x + 9, y: center.y - 3, width: 7, height: 7)), with: .color(palette.goal.opacity(0.85 * alpha)))
        case .seal:
            let body = CGRect(x: center.x - 13, y: center.y - 7, width: 26, height: 14)
            context.fill(Path(roundedRect: body, cornerRadius: 7), with: .color(palette.rock.opacity(0.8 * alpha)))
            context.stroke(Path(roundedRect: body, cornerRadius: 7), with: .color(ink), lineWidth: 1.4)
            context.fill(Path(ellipseIn: CGRect(x: center.x + 8, y: center.y - 9, width: 9, height: 9)), with: .color(palette.rock.opacity(0.8 * alpha)))
        case .fish:
            var body = Path()
            body.move(to: CGPoint(x: center.x - 10, y: center.y))
            body.addQuadCurve(to: CGPoint(x: center.x + 10, y: center.y), control: CGPoint(x: center.x, y: center.y - 9))
            body.addQuadCurve(to: CGPoint(x: center.x - 10, y: center.y), control: CGPoint(x: center.x, y: center.y + 9))
            context.fill(body, with: .color(palette.accent.opacity(0.85 * alpha)))
            context.stroke(body, with: .color(ink), lineWidth: 1.2)
            var tail = Path()
            tail.move(to: CGPoint(x: center.x - 10, y: center.y))
            tail.addLine(to: CGPoint(x: center.x - 17, y: center.y - 6))
            tail.addLine(to: CGPoint(x: center.x - 17, y: center.y + 6))
            tail.closeSubpath()
            context.fill(tail, with: .color(palette.accent.opacity(0.85 * alpha)))
        }
    }

    private func drawDebris(_ context: inout GraphicsContext, _ rect: CGRect) {
        for piece in sim.debris {
            let cx = x(piece.x, rect)
            let cy = y(sim.field.height(at: piece.x), rect)
            let w = CGFloat(piece.def.width) * rect.width
            let plank = CGRect(x: cx - w / 2, y: cy - 4, width: w, height: 8)
            context.fill(Path(roundedRect: plank, cornerRadius: 3), with: .color(palette.rock.opacity(0.85)))
            context.stroke(Path(roundedRect: plank, cornerRadius: 3), with: .color(palette.ink.opacity(0.5)), lineWidth: 1)
        }
    }

    private func boatColor() -> Color {
        switch boatStyleId {
        case "rust": return Color(hex: 0xC0654F)
        case "teal": return Color(hex: 0x3E8E8A)
        case "gold": return Color(hex: 0xD9A441)
        default: return palette.paper
        }
    }

    private func drawBoats(_ context: inout GraphicsContext, _ rect: CGRect) {
        for boat in sim.boats {
            let dockX = x(boat.def.dockX, rect)
            var dock = Path()
            dock.move(to: CGPoint(x: dockX, y: rect.maxY))
            dock.addLine(to: CGPoint(x: dockX, y: y(boat.def.floatMin, rect)))
            context.stroke(dock, with: .color(palette.ink.opacity(0.3)), style: StrokeStyle(lineWidth: 2, dash: [3, 4]))
            context.fill(Path(ellipseIn: CGRect(x: dockX - 5, y: y(boat.def.floatMin, rect) - 5, width: 10, height: 10)), with: .color(palette.goal.opacity(boat.docked ? 0.9 : 0.4)))

            let cx = x(boat.x, rect)
            let surface = y(sim.field.height(at: boat.x), rect)
            var transform = context
            transform.translateBy(x: cx, y: surface - 6)
            let roll = boat.capsized ? Double.pi * 0.9 : boat.roll
            transform.rotate(by: .radians(roll))
            drawHull(&transform, color: boatColor())
        }
    }

    private func drawHull(_ context: inout GraphicsContext, color: Color) {
        var hull = Path()
        hull.move(to: CGPoint(x: -16, y: 0))
        hull.addQuadCurve(to: CGPoint(x: 16, y: 0), control: CGPoint(x: 0, y: 12))
        hull.closeSubpath()
        context.fill(hull, with: .color(color.opacity(0.95)))
        context.stroke(hull, with: .color(palette.ink.opacity(0.7)), lineWidth: 1.4)
        var sail = Path()
        sail.move(to: CGPoint(x: 0, y: -2))
        sail.addLine(to: CGPoint(x: 0, y: -20))
        sail.addLine(to: CGPoint(x: 11, y: -4))
        sail.closeSubpath()
        context.fill(sail, with: .color(palette.foam.opacity(0.9)))
        context.stroke(sail, with: .color(palette.ink.opacity(0.6)), lineWidth: 1.2)
    }

    private func drawIndicators(_ context: inout GraphicsContext, _ rect: CGRect) {
        let targetY = y(sim.targetLevel, rect)
        var target = Path()
        target.move(to: CGPoint(x: rect.minX, y: targetY))
        target.addLine(to: CGPoint(x: rect.maxX, y: targetY))
        context.stroke(target, with: .color(palette.accent.opacity(0.7)), style: StrokeStyle(lineWidth: 1.6, dash: [7, 6]))

        let ceilingLevel = min(sim.level.tideCeiling, sim.ceiling)
        if palette.isNight {
            let cy = y(ceilingLevel, rect)
            var ceil = Path()
            ceil.move(to: CGPoint(x: rect.minX, y: cy))
            ceil.addLine(to: CGPoint(x: rect.maxX, y: cy))
            context.stroke(ceil, with: .color(palette.foam.opacity(0.35)), style: StrokeStyle(lineWidth: 1, dash: [2, 5]))
        }

        if hintActive {
            let hy = y(hintLevel, rect)
            var hint = Path()
            hint.move(to: CGPoint(x: rect.minX, y: hy))
            hint.addLine(to: CGPoint(x: rect.maxX, y: hy))
            context.stroke(hint, with: .color(palette.goal.opacity(0.8)), style: StrokeStyle(lineWidth: 2, dash: [10, 5]))
        }
    }
}
