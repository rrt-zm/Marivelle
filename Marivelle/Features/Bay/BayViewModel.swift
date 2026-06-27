import SwiftUI
import Observation
import QuartzCore

@MainActor
final class DisplayLinkProxy: NSObject {
    var onTick: ((CFTimeInterval) -> Void)?
    private var link: CADisplayLink?

    func start() {
        guard link == nil else { return }
        let display = CADisplayLink(target: self, selector: #selector(handle(_:)))
        display.add(to: .main, forMode: .common)
        link = display
    }

    func stop() {
        link?.invalidate()
        link = nil
    }

    @objc private func handle(_ sender: CADisplayLink) {
        onTick?(sender.timestamp)
    }
}

@MainActor
@Observable
final class BayViewModel {
    let level: LevelDefinition
    let mode: PlayMode
    private let services: AppServices
    private(set) var sim: BaySimulation

    var objectives: [ObjectiveProgress] = []
    var calmMeter: Double = 0
    var elapsedText: String = "0.0s"
    var cleared: Bool = false
    var result: ClearResult?
    var showResult: Bool = false
    var hintActive: Bool = false
    var hintLevel: Double = 0
    var frameTick: Int = 0
    var paused: Bool = false

    @ObservationIgnored private let loop = DisplayLinkProxy()
    private var lastTime: Double?
    private var dragStartTarget: Double?
    private var previousDocked = 0
    private var previousMills = 0
    private var previousCreatures = 0
    private var previousCapsizes = 0
    private var rippleAccumulator: Double = 0
    private var hintTimer: Double = 0

    init(level: LevelDefinition, mode: PlayMode, services: AppServices, resume: BaySnapshot?) {
        self.level = level
        self.mode = mode
        self.services = services
        self.sim = BaySimulation(level: level)
        if let resume, resume.levelId == level.id {
            sim.restore(from: resume)
        }
        objectives = sim.objectiveProgress
        computeHintLevel()
    }

    var targetLevel: Double { sim.targetLevel }
    var ceiling: Double { min(level.tideCeiling, sim.ceiling) }
    var floor: Double { level.tideFloor }
    var moonPhase: Double { sim.moonPhase }
    var isNight: Bool { level.tide.rhythm == .moon }

    func startLoop() {
        loop.onTick = { [weak self] timestamp in
            self?.tick(timestamp)
        }
        loop.start()
    }

    func stopLoop() {
        loop.stop()
        loop.onTick = nil
    }

    private func tick(_ now: CFTimeInterval) {
        guard !paused else { lastTime = now; return }
        guard let last = lastTime else {
            lastTime = now
            return
        }
        let delta = min(now - last, 0.05)
        lastTime = now
        frameTick &+= 1
        guard !showResult else {
            sim.advance(by: delta)
            return
        }

        sim.advance(by: delta)
        objectives = sim.objectiveProgress
        calmMeter = 1 - min(1, sim.field.instantaneousAgitation() / 0.18)
        elapsedText = String(format: "%.1fs", sim.elapsed)
        detectEvents()

        if hintActive {
            hintTimer -= delta
            if hintTimer <= 0 { hintActive = false }
        }

        rippleAccumulator += delta

        if sim.phase == .cleared && !cleared {
            cleared = true
            finishClear()
        }
    }

    private func detectEvents() {
        let docked = sim.boats.filter { $0.docked }.count
        if docked > previousDocked {
            services.audio.play(.dock)
            services.haptics.success()
        }
        previousDocked = docked

        let mills = sim.mills.filter { $0.complete }.count
        if mills > previousMills {
            services.audio.play(.millChime)
            services.haptics.success()
        }
        previousMills = mills

        let creatures = sim.creatures.filter { $0.freed }.count
        if creatures > previousCreatures {
            services.audio.play(.freeChime)
            services.haptics.success()
        }
        previousCreatures = creatures

        let capsizes = sim.totalCapsizes
        if capsizes > previousCapsizes {
            services.audio.play(.splash)
            services.haptics.splash()
        }
        previousCapsizes = capsizes
    }

    private func finishClear() {
        services.audio.play(.star)
        services.haptics.success()
        let stars = sim.earnedStars()
        let calm = sim.calmScore <= level.calmThreshold
        switch mode {
        case .campaign:
            let outcome = services.store.recordClear(level: level, stars: stars, time: sim.elapsed, capsizes: sim.totalCapsizes, calm: calm)
            result = outcome
        case .daily:
            let dateKey = services.daily.dateKey()
            services.store.recordDailyClear(levelId: level.id, stars: stars.count, dateKey: dateKey)
            result = ClearResult(level: level, stars: stars, time: sim.elapsed, capsizes: sim.totalCapsizes, calm: calm, newStars: stars.count, coinsEarned: true, coins: 25, firstClear: true)
        case .zen:
            result = ClearResult(level: level, stars: stars, time: sim.elapsed, capsizes: sim.totalCapsizes, calm: calm, newStars: 0, coinsEarned: false, coins: 0, firstClear: false)
        }
        withAnimation(DS.softEase) {
            showResult = true
        }
    }

    func beginDrag() {
        if dragStartTarget == nil {
            dragStartTarget = sim.targetLevel
        }
    }

    func updateDrag(translationHeight: CGFloat, playHeight: CGFloat) {
        guard playHeight > 0 else { return }
        let start = dragStartTarget ?? sim.targetLevel
        let proposed = start - Double(translationHeight) / Double(playHeight)
        let previous = sim.targetLevel
        sim.setTarget(proposed)
        let change = abs(sim.targetLevel - previous)
        rippleAccumulator += change
        if rippleAccumulator > 0.04 {
            services.haptics.ripple(intensity: min(1, change * 8))
            services.audio.play(.soft)
            rippleAccumulator = 0
        }
    }

    func endDrag() {
        dragStartTarget = nil
    }

    func computeHintLevel() {
        var needed: [Double] = []
        for reef in level.reefs { needed.append(reef.crest + 0.07) }
        for mill in level.mills { needed.append(mill.mark) }
        for creature in level.creatures { needed.append(creature.perch + creature.lift + 0.02) }
        if needed.isEmpty {
            hintLevel = (level.tideFloor + level.tideCeiling) / 2
        } else {
            hintLevel = min(level.tideCeiling, needed.max() ?? 0.5)
        }
    }

    func showHint() {
        computeHintLevel()
        hintActive = true
        hintTimer = 4
        services.haptics.gentle()
    }

    func restart() {
        sim = BaySimulation(level: level)
        objectives = sim.objectiveProgress
        cleared = false
        result = nil
        showResult = false
        hintActive = false
        lastTime = nil
        previousDocked = 0
        previousMills = 0
        previousCreatures = 0
        previousCapsizes = 0
        if mode == .campaign {
            services.store.clearInProgress(levelId: level.id)
        }
    }

    func persistProgress() {
        guard mode == .campaign, !showResult, sim.elapsed > 0.3 else { return }
        services.store.saveInProgress(sim.makeSnapshot())
    }

    func addPlaytime() {
        services.store.addPlaytime(sim.elapsed)
    }
}
