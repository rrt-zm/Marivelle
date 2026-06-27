import SwiftUI

struct PaperPanel<Content: View>: View {
    var padding: CGFloat = DS.Space.l
    @ViewBuilder var content: Content
    @Environment(\.palette) private var palette

    var body: some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: DS.Radius.l, style: .continuous)
                    .fill(palette.paper.opacity(palette.isNight ? 0.92 : 0.86))
            )
            .overlay(
                RoundedRectangle(cornerRadius: DS.Radius.l, style: .continuous)
                    .stroke(palette.paperEdge.opacity(0.7), lineWidth: 1.2)
            )
            .shadow(color: palette.ink.opacity(0.12), radius: 14, x: 0, y: 8)
    }
}

struct SoftButtonStyle: ButtonStyle {
    var palette: Palette
    var tint: Color?
    var prominent: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        let base = tint ?? palette.accent
        configuration.label
            .font(DS.text(17, weight: .semibold))
            .foregroundStyle(prominent ? Color.white : palette.ink)
            .padding(.vertical, DS.Space.m)
            .padding(.horizontal, DS.Space.l)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: DS.Radius.m, style: .continuous)
                    .fill(prominent ? base : palette.paper.opacity(0.6))
            )
            .overlay(
                RoundedRectangle(cornerRadius: DS.Radius.m, style: .continuous)
                    .stroke(prominent ? base.opacity(0.4) : palette.paperEdge, lineWidth: 1)
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(DS.calmSpring, value: configuration.isPressed)
            .shadow(color: (prominent ? base : palette.ink).opacity(0.2), radius: configuration.isPressed ? 4 : 10, x: 0, y: 6)
    }
}

struct IconCircleButton: View {
    var systemName: String
    var tint: Color?
    var action: () -> Void
    @Environment(\.palette) private var palette

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(palette.ink)
                .frame(width: 46, height: 46)
                .background(
                    Circle().fill(palette.paper.opacity(0.85))
                )
                .overlay(Circle().stroke(palette.paperEdge, lineWidth: 1))
                .shadow(color: palette.ink.opacity(0.12), radius: 8, x: 0, y: 4)
        }
        .buttonStyle(.plain)
    }
}

struct CurrencyBadge: View {
    var amount: Int
    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "drop.circle.fill")
                .foregroundStyle(palette.calm)
            Text("\(amount)")
                .font(DS.numeric(16, weight: .bold))
                .foregroundStyle(palette.ink)
                .contentTransition(.numericText())
        }
        .padding(.horizontal, DS.Space.m)
        .padding(.vertical, DS.Space.s)
        .background(Capsule().fill(palette.paper.opacity(0.85)))
        .overlay(Capsule().stroke(palette.paperEdge, lineWidth: 1))
    }
}

struct StarRow: View {
    var earned: Int
    var total: Int = 3
    var size: CGFloat = 18
    var spacing: CGFloat = 4
    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: spacing) {
            ForEach(0..<total, id: \.self) { index in
                Image(systemName: index < earned ? "star.fill" : "star")
                    .font(.system(size: size))
                    .foregroundStyle(index < earned ? palette.accent : palette.ink.opacity(0.3))
            }
        }
    }
}

struct SectionHeader: View {
    var title: String
    var subtitle: String?
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(DS.display(22, weight: .bold))
                .foregroundStyle(palette.ink)
            if let subtitle {
                Text(subtitle)
                    .font(DS.text(14))
                    .foregroundStyle(palette.ink.opacity(0.6))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct TagChip: View {
    var text: String
    var systemName: String?
    var tint: Color?
    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: 5) {
            if let systemName {
                Image(systemName: systemName).font(.system(size: 11, weight: .semibold))
            }
            Text(text).font(DS.text(12, weight: .medium))
        }
        .foregroundStyle(tint ?? palette.ink.opacity(0.8))
        .padding(.horizontal, DS.Space.s + 2)
        .padding(.vertical, 5)
        .background(Capsule().fill((tint ?? palette.calm).opacity(0.16)))
    }
}

struct CalmProgressBar: View {
    var value: Double
    var tint: Color?
    @Environment(\.palette) private var palette

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(palette.ink.opacity(0.12))
                Capsule()
                    .fill(tint ?? palette.goal)
                    .frame(width: max(0, min(1, value)) * geo.size.width)
            }
        }
        .frame(height: 8)
    }
}

struct ProgressRing: View {
    var value: Double
    var tint: Color?
    var lineWidth: CGFloat = 8
    @Environment(\.palette) private var palette

    var body: some View {
        ZStack {
            Circle().stroke(palette.ink.opacity(0.12), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0, min(1, value)))
                .stroke((tint ?? palette.goal), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
    }
}

struct CalmEmptyState: View {
    var symbol: String
    var title: String
    var message: String
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: DS.Space.m) {
            Image(systemName: symbol)
                .font(.system(size: 44, weight: .light))
                .foregroundStyle(palette.calm)
            Text(title)
                .font(DS.display(20, weight: .semibold))
                .foregroundStyle(palette.ink)
            Text(message)
                .font(DS.text(14))
                .foregroundStyle(palette.ink.opacity(0.6))
                .multilineTextAlignment(.center)
        }
        .padding(DS.Space.xl)
        .frame(maxWidth: .infinity)
    }
}

struct CalmLoader: View {
    @Environment(\.palette) private var palette
    @Environment(\.calmReducedMotion) private var reducedMotion

    var body: some View {
        TimelineView(.animation(paused: reducedMotion)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                for ring in 0..<3 {
                    let phase = (t * 0.8 + Double(ring) * 0.5).truncatingRemainder(dividingBy: 1.5) / 1.5
                    let radius = phase * size.width * 0.45
                    let alpha = (1 - phase) * 0.6
                    let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
                    context.stroke(Path(ellipseIn: rect), with: .color(palette.calm.opacity(alpha)), lineWidth: 2)
                }
            }
        }
        .frame(width: 80, height: 80)
    }
}

extension View {
    func calmCardTransition() -> some View {
        transition(.asymmetric(
            insertion: .scale(scale: 0.94).combined(with: .opacity),
            removal: .opacity))
    }
}
