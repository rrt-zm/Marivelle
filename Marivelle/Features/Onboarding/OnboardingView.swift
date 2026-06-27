import SwiftUI

struct OnboardingPage: Identifiable {
    var id: Int { index }
    var index: Int
    var scene: OnboardingScene
    var title: String
    var body: String
}

enum OnboardingScene {
    case welcome
    case drag
    case inertia
    case boats
    case mills
    case creatures
    case calm
}

struct OnboardingView: View {
    @Environment(AppServices.self) private var services
    var onFinish: () -> Void

    @State private var page = 0
    private let palette = Palettes.dawn

    private let pages: [OnboardingPage] = [
        OnboardingPage(index: 0, scene: .welcome, title: "Welcome to Marivelle", body: "A quiet game of tides. Guide the water of a tiny bay with one gentle finger."),
        OnboardingPage(index: 1, scene: .drag, title: "Move the Tide", body: "Rest a finger and drag up to raise the water, down to lower it. The whole bay answers at once."),
        OnboardingPage(index: 2, scene: .inertia, title: "Water Remembers", body: "The sea has weight. Ease it and the surface stays calm. Yank it and a wave rolls out."),
        OnboardingPage(index: 3, scene: .boats, title: "Float the Boats", body: "Lift the water so boats clear the reefs and drift to their dock. Sudden waves can tip them."),
        OnboardingPage(index: 4, scene: .mills, title: "Fill the Mills", body: "Hold the water steady at a mill's mark to turn its wheel. Too high or too low and it waits."),
        OnboardingPage(index: 5, scene: .creatures, title: "Free the Stranded", body: "Raise the tide over a beached creature to lift it gently off the rocks and let it swim away."),
        OnboardingPage(index: 6, scene: .calm, title: "Take Your Time", body: "There are no timers here. Move slowly, keep the water calm, and the coast will open before you.")
    ]

    var body: some View {
        ZStack {
            WatercolorBackground(palette: palette)
            VStack(spacing: DS.Space.l) {
                Spacer()
                TabView(selection: $page) {
                    ForEach(pages) { item in
                        VStack(spacing: DS.Space.xl) {
                            OnboardingIllustration(scene: item.scene, palette: palette)
                                .frame(height: 220)
                            VStack(spacing: DS.Space.m) {
                                Text(item.title)
                                    .font(DS.display(26, weight: .bold))
                                    .foregroundStyle(palette.ink)
                                    .multilineTextAlignment(.center)
                                Text(item.body)
                                    .font(DS.text(16))
                                    .foregroundStyle(palette.ink.opacity(0.7))
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, DS.Space.l)
                            }
                        }
                        .padding(DS.Space.l)
                        .tag(item.index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                HStack(spacing: 7) {
                    ForEach(pages.indices, id: \.self) { i in
                        Capsule()
                            .fill(i == page ? palette.accent : palette.ink.opacity(0.2))
                            .frame(width: i == page ? 20 : 7, height: 7)
                            .animation(DS.calmSpring, value: page)
                    }
                }

                Button(action: advance) {
                    Text(page == pages.count - 1 ? "Begin the Coast" : "Next")
                }
                .buttonStyle(SoftButtonStyle(palette: palette))
                .padding(.horizontal, DS.Space.xl)

                Button("Skip") { finish() }
                    .font(DS.text(14))
                    .foregroundStyle(palette.ink.opacity(0.5))
                    .padding(.bottom, DS.Space.l)
            }
        }
        .environment(\.palette, palette)
    }

    private func advance() {
        if page < pages.count - 1 {
            withAnimation(DS.calmSpring) { page += 1 }
            services.haptics.tap()
        } else {
            finish()
        }
    }

    private func finish() {
        services.haptics.success()
        onFinish()
    }
}

struct OnboardingIllustration: View {
    let scene: OnboardingScene
    let palette: Palette
    @Environment(\.calmReducedMotion) private var reducedMotion

    var body: some View {
        TimelineView(.animation(paused: reducedMotion)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                draw(&context, size: size, time: t)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.l, style: .continuous)
                .fill(palette.seaTop.opacity(0.18))
        )
        .overlay(
            RoundedRectangle(cornerRadius: DS.Radius.l, style: .continuous)
                .stroke(palette.paperEdge, lineWidth: 1)
        )
        .padding(.horizontal, DS.Space.l)
    }

    private func surfaceY(_ size: CGSize, level: Double) -> CGFloat {
        size.height * (1 - CGFloat(level))
    }

    private func draw(_ context: inout GraphicsContext, size: CGSize, time: Double) {
        let baseLevel = 0.4 + sin(time * 0.8) * (scene == .inertia ? 0.16 : 0.05)
        var water = Path()
        water.move(to: CGPoint(x: 0, y: size.height))
        var px: CGFloat = 0
        while px <= size.width {
            let wob = sin(Double(px) * 0.04 + time * 1.6) * (scene == .inertia ? 8 : 3)
            water.addLine(to: CGPoint(x: px, y: surfaceY(size, level: baseLevel) + wob))
            px += 6
        }
        water.addLine(to: CGPoint(x: size.width, y: size.height))
        water.closeSubpath()
        context.fill(water, with: .linearGradient(
            Gradient(colors: [palette.seaTop, palette.seaDeep]),
            startPoint: CGPoint(x: 0, y: surfaceY(size, level: baseLevel)),
            endPoint: CGPoint(x: 0, y: size.height)))

        let surfaceLine = surfaceY(size, level: baseLevel)
        switch scene {
        case .welcome:
            drawSymbol("drop.fill", at: CGPoint(x: size.width / 2, y: size.height * 0.32), size: 46, color: palette.accent, context: &context)
        case .drag:
            drawSymbol("hand.point.up.left.fill", at: CGPoint(x: size.width / 2, y: size.height * 0.4 + sin(time * 2) * 18), size: 40, color: palette.ink, context: &context)
            drawSymbol("arrow.up.arrow.down", at: CGPoint(x: size.width * 0.72, y: size.height * 0.4), size: 26, color: palette.accent, context: &context)
        case .inertia:
            drawSymbol("water.waves", at: CGPoint(x: size.width / 2, y: surfaceLine - 26), size: 36, color: palette.foam, context: &context)
        case .boats:
            drawSymbol("sailboat.fill", at: CGPoint(x: size.width * 0.3 + CGFloat(sin(time)) * 20, y: surfaceLine - 14), size: 34, color: palette.paper, context: &context)
            drawSymbol("flag.fill", at: CGPoint(x: size.width * 0.78, y: surfaceLine - 14), size: 24, color: palette.goal, context: &context)
        case .mills:
            drawSymbol("gearshape.fill", at: CGPoint(x: size.width / 2, y: size.height * 0.34), size: 44, color: palette.rock, context: &context)
        case .creatures:
            drawSymbol("tortoise.fill", at: CGPoint(x: size.width / 2, y: surfaceLine - 16), size: 40, color: palette.goal, context: &context)
        case .calm:
            drawSymbol("leaf.fill", at: CGPoint(x: size.width / 2, y: size.height * 0.34), size: 40, color: palette.goal, context: &context)
        }
    }

    private func drawSymbol(_ name: String, at point: CGPoint, size: CGFloat, color: Color, context: inout GraphicsContext) {
        let resolved = context.resolve(Text(Image(systemName: name)).font(.system(size: size)).foregroundColor(color))
        context.draw(resolved, at: point)
    }
}
