import SwiftUI

struct BayView: View {
    @Environment(AppServices.self) private var services
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase

    let active: ActiveBay

    @State private var vm: BayViewModel
    private let palette: Palette

    init(active: ActiveBay, services: AppServices) {
        self.active = active
        let region = ContentLibrary.shared.region(id: active.level.worldId)
        self.palette = Palettes.byId(region?.paletteId ?? "dawn")
        _vm = State(initialValue: BayViewModel(level: active.level, mode: active.mode, services: services, resume: active.resumeSnapshot))
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                let _ = vm.frameTick
                BayRenderer(
                    sim: vm.sim,
                    palette: palette,
                    boatStyleId: services.store.equipped.boatStyleId,
                    hintActive: vm.hintActive,
                    hintLevel: vm.hintLevel,
                    reducedMotion: services.store.settings.reducedMotion
                )
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            vm.beginDrag()
                            vm.updateDrag(translationHeight: value.translation.height, playHeight: geo.size.height)
                        }
                        .onEnded { _ in vm.endDrag() }
                )

                levelIndicator(height: geo.size.height)

                VStack(spacing: 0) {
                    topBar
                    objectiveBar
                    Spacer()
                    bottomHint
                }
                .padding(DS.Space.m)

                if vm.showResult, let result = vm.result {
                    ResultView(result: result, mode: vm.mode, palette: palette,
                               onRetry: { vm.restart() },
                               onNext: { goNext() },
                               onMap: { exit() })
                        .transition(.opacity)
                }
            }
        }
        .environment(\.palette, palette)
        .environment(\.calmReducedMotion, services.store.settings.reducedMotion)
        .preferredColorScheme(palette.isNight ? .dark : .light)
        .statusBarHidden(true)
        .onAppear {
            services.audio.startAmbience(palette.isNight ? "night" : services.store.equipped.ambienceId)
            vm.startLoop()
        }
        .onDisappear {
            vm.stopLoop()
            vm.addPlaytime()
            vm.persistProgress()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                vm.paused = true
                vm.persistProgress()
            } else {
                vm.paused = false
            }
        }
    }

    private var topBar: some View {
        HStack(spacing: DS.Space.s) {
            IconCircleButton(systemName: "chevron.left") { exit() }
            VStack(alignment: .leading, spacing: 0) {
                Text(active.level.title)
                    .font(DS.display(18, weight: .bold))
                    .foregroundStyle(palette.ink)
                Text(modeLabel)
                    .font(DS.text(12))
                    .foregroundStyle(palette.ink.opacity(0.6))
            }
            Spacer()
            if vm.isNight {
                Image(systemName: "moon.fill")
                    .foregroundStyle(palette.accent)
                    .padding(8)
                    .background(Circle().fill(palette.paper.opacity(0.7)))
            }
            IconCircleButton(systemName: "lightbulb") { vm.showHint() }
            IconCircleButton(systemName: "arrow.counterclockwise") { vm.restart() }
        }
        .padding(.horizontal, DS.Space.s)
        .padding(.vertical, DS.Space.s)
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.m, style: .continuous)
                .fill(palette.paper.opacity(0.55))
        )
    }

    private var objectiveBar: some View {
        HStack(spacing: DS.Space.s) {
            ForEach(vm.objectives) { objective in
                HStack(spacing: 5) {
                    Image(systemName: icon(for: objective.kind))
                        .font(.system(size: 12, weight: .semibold))
                    Text("\(objective.done)/\(objective.required)")
                        .font(DS.numeric(13, weight: .semibold))
                }
                .foregroundStyle(objective.complete ? palette.goal : palette.ink.opacity(0.85))
                .padding(.horizontal, DS.Space.m)
                .padding(.vertical, 7)
                .background(Capsule().fill(palette.paper.opacity(0.7)))
                .overlay(Capsule().stroke(objective.complete ? palette.goal : palette.paperEdge, lineWidth: 1))
            }
            Spacer()
            calmGauge
        }
        .padding(.top, DS.Space.s)
    }

    private var calmGauge: some View {
        HStack(spacing: 6) {
            Image(systemName: "water.waves")
                .font(.system(size: 12))
                .foregroundStyle(palette.calm)
            CalmProgressBar(value: vm.calmMeter, tint: palette.calm)
                .frame(width: 56)
        }
        .padding(.horizontal, DS.Space.m)
        .padding(.vertical, 7)
        .background(Capsule().fill(palette.paper.opacity(0.7)))
    }

    private func levelIndicator(height: CGFloat) -> some View {
        let fraction = (vm.targetLevel - vm.floor) / max(0.001, vm.ceiling - vm.floor)
        return VStack {
            Spacer()
            HStack {
                Spacer()
                VStack(spacing: 4) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(palette.ink.opacity(0.4))
                    ZStack(alignment: .bottom) {
                        Capsule().fill(palette.ink.opacity(0.12)).frame(width: 8, height: height * 0.42)
                        Capsule().fill(palette.accent).frame(width: 8, height: max(6, height * 0.42 * CGFloat(fraction)))
                    }
                    Image(systemName: "drop.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(palette.calm)
                }
                .padding(.trailing, DS.Space.s)
            }
            Spacer()
        }
    }

    private var bottomHint: some View {
        HStack {
            Spacer()
            Text("Drag up and down to guide the tide")
                .font(DS.text(12))
                .foregroundStyle(palette.ink.opacity(0.55))
                .padding(.horizontal, DS.Space.m)
                .padding(.vertical, DS.Space.s)
                .background(Capsule().fill(palette.paper.opacity(0.5)))
            Spacer()
        }
        .opacity(vm.sim.elapsed < 6 ? 1 : 0)
        .animation(DS.softEase, value: vm.sim.elapsed < 6)
    }

    private var modeLabel: String {
        switch vm.mode {
        case .campaign: return "Bay \(active.level.index)"
        case .zen: return "Zen Tide"
        case .daily: return "Daily Bay"
        }
    }

    private func icon(for kind: ObjectiveKind) -> String {
        switch kind {
        case .dockBoats: return "sailboat.fill"
        case .fillMills: return "gearshape.fill"
        case .freeCreatures: return "tortoise.fill"
        }
    }

    private func goNext() {
        if let next = services.content.nextLevel(after: active.level.id), services.store.isLevelUnlocked(next.id) {
            router.openLevel(next, mode: .campaign)
        } else {
            exit()
        }
    }

    private func exit() {
        router.closeLevel()
    }
}
