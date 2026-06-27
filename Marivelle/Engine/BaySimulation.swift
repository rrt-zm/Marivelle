import Foundation

enum BayPhase: Equatable {
    case playing
    case cleared
}

struct ObjectiveProgress: Identifiable {
    var id: String
    var kind: ObjectiveKind
    var done: Int
    var required: Int
    var complete: Bool { done >= required }
}

@MainActor
final class BaySimulation {
    let level: LevelDefinition
    let field: WaterField

    private(set) var boats: [BoatState]
    private(set) var mills: [MillState]
    private(set) var creatures: [CreatureState]
    private(set) var debris: [DebrisState]

    private(set) var phase: BayPhase = .playing
    private(set) var elapsed: Double = 0
    private(set) var moonPhase: Double = 0
    private(set) var ceiling: Double = 1

    var targetLevel: Double

    private let capsizeRoll: Double = 0.92
    private let boatSpeed: Double = 0.085
    private let rightingDelay: Double = 1.6

    init(level: LevelDefinition) {
        self.level = level
        self.field = WaterField(columns: 72, startLevel: level.startLevel)
        self.boats = level.boats.map(BoatState.init)
        self.mills = level.mills.map(MillState.init)
        self.creatures = level.creatures.map(CreatureState.init)
        self.debris = level.debris.map(DebrisState.init)
        self.targetLevel = level.startLevel
        field.configureLocks(level.locks)
        field.configureWhirlpools(level.whirlpools)
    }

    func makeSnapshot() -> BaySnapshot {
        BaySnapshot(
            levelId: level.id,
            target: targetLevel,
            elapsed: elapsed,
            heights: field.heights,
            velocities: field.velocities,
            boats: boats.map { BoatSnap(id: $0.id, x: $0.x, docked: $0.docked, capsizeCount: $0.capsizeCount) },
            mills: mills.map { MillSnap(id: $0.id, hold: $0.hold, complete: $0.complete) },
            creatures: creatures.map { CreatureSnap(id: $0.id, liftHold: $0.liftHold, freed: $0.freed, swimProgress: $0.swimProgress) }
        )
    }

    func restore(from snapshot: BaySnapshot) {
        guard snapshot.levelId == level.id else { return }
        targetLevel = snapshot.target
        elapsed = snapshot.elapsed
        field.loadState(heights: snapshot.heights, velocities: snapshot.velocities)
        for snap in snapshot.boats {
            if let boat = boats.first(where: { $0.id == snap.id }) {
                boat.x = snap.x
                boat.docked = snap.docked
                boat.capsizeCount = snap.capsizeCount
            }
        }
        for snap in snapshot.mills {
            if let mill = mills.first(where: { $0.id == snap.id }) {
                mill.hold = snap.hold
                mill.complete = snap.complete
            }
        }
        for snap in snapshot.creatures {
            if let creature = creatures.first(where: { $0.id == snap.id }) {
                creature.liftHold = snap.liftHold
                creature.freed = snap.freed
                creature.swimProgress = snap.swimProgress
            }
        }
        evaluateClear()
    }

    func advance(by delta: Double) {
        guard phase == .playing else {
            field.advance(by: delta, target: targetLevel, ceiling: ceiling)
            return
        }
        elapsed += delta
        ceiling = level.tide.ceiling(at: elapsed)
        moonPhase = level.tide.moonPhase(at: elapsed)
        let cappedTarget = min(max(targetLevel, level.tideFloor), min(level.tideCeiling, ceiling))
        field.advance(by: delta, target: cappedTarget, ceiling: min(level.tideCeiling, ceiling))
        stepDebris(delta)
        stepBoats(delta)
        stepMills(delta)
        stepCreatures(delta)
        evaluateClear()
    }

    func setTarget(_ value: Double) {
        targetLevel = min(max(value, level.tideFloor), level.tideCeiling)
    }

    private func reefAhead(of boat: BoatState) -> ReefDef? {
        let dir = boat.direction
        return level.reefs
            .filter { reef in
                let ahead = dir > 0 ? reef.x >= boat.x - reef.halfWidth : reef.x <= boat.x + reef.halfWidth
                let beforeDock = dir > 0 ? reef.x <= boat.def.dockX : reef.x >= boat.def.dockX
                return ahead && beforeDock
            }
            .min { abs($0.x - boat.x) < abs($1.x - boat.x) }
    }

    private func debrisBlocking(_ boat: BoatState) -> Bool {
        for piece in debris {
            let dir = boat.direction
            let ahead = dir > 0 ? piece.x > boat.x : piece.x < boat.x
            if ahead && abs(piece.x - boat.x) < piece.def.width + 0.02 {
                return true
            }
        }
        return false
    }

    private func stepBoats(_ delta: Double) {
        for boat in boats {
            let surface = field.height(at: boat.x)
            let vertical = field.velocity(at: boat.x)
            let slope = field.slope(at: boat.x)

            let drive = slope * 5.2 + vertical * 3.4
            boat.rollVelocity += (drive - boat.roll * 9.0 - boat.rollVelocity * 3.2) * delta
            boat.roll += boat.rollVelocity * delta

            if abs(boat.roll) > capsizeRoll && !boat.capsized && !boat.docked {
                boat.capsized = true
                boat.capsizeCount += 1
                boat.rightingTimer = 0
            }

            if boat.capsized {
                boat.rightingTimer += delta
                let calm = field.instantaneousAgitation() < 0.04
                if calm && boat.rightingTimer > rightingDelay {
                    boat.capsized = false
                    boat.roll = 0
                    boat.rollVelocity = 0
                }
                continue
            }

            if boat.docked { continue }

            let floating = surface >= boat.def.floatMin
            var blocked = false
            if let reef = reefAhead(of: boat) {
                let clearance = surface - (reef.crest + boat.def.draft)
                if abs(reef.x - boat.x) < reef.halfWidth + 0.03 && clearance < 0 {
                    blocked = true
                    if abs(vertical) > 0.05 {
                        boat.rollVelocity += boat.direction * 0.6 * delta * 60
                    }
                }
            }
            if debrisBlocking(boat) { blocked = true }

            let steady = abs(boat.roll) < 0.4
            if floating && !blocked && steady {
                boat.x += boat.direction * boatSpeed * delta
            }

            if (boat.direction > 0 && boat.x >= boat.def.dockX) || (boat.direction < 0 && boat.x <= boat.def.dockX) {
                boat.x = boat.def.dockX
                if floating && abs(boat.roll) < 0.3 {
                    boat.docked = true
                }
            }
        }
    }

    private func stepMills(_ delta: Double) {
        for mill in mills where !mill.complete {
            let surface = field.height(at: mill.def.x)
            let lower = mill.def.mark - mill.def.tolerance
            let upper = mill.def.mark + mill.def.tolerance
            if surface >= lower && surface <= upper {
                mill.hold += delta
                mill.spinning = true
                mill.wheelAngle += delta * 2.4
            } else {
                mill.spinning = false
                if surface > upper {
                    mill.hold = max(0, mill.hold - delta * 1.5)
                } else {
                    mill.hold = max(0, mill.hold - delta * 0.6)
                }
            }
            if mill.hold >= mill.def.holdSeconds {
                mill.complete = true
                mill.spinning = true
            }
        }
        for mill in mills where mill.complete {
            mill.wheelAngle += delta * 1.4
        }
    }

    private func stepCreatures(_ delta: Double) {
        for creature in creatures {
            if creature.freed {
                creature.swimProgress = min(1, creature.swimProgress + delta * 0.5)
                creature.floatOffset = sin(elapsed * 2 + creature.def.x * 6) * 0.01
                continue
            }
            let surface = field.height(at: creature.def.x)
            if surface >= creature.def.perch + creature.def.lift {
                creature.liftHold += delta
                creature.floatOffset = sin(elapsed * 3) * 0.008
            } else {
                creature.liftHold = max(0, creature.liftHold - delta * 0.8)
            }
            if creature.liftHold >= creature.def.holdSeconds {
                creature.freed = true
            }
        }
    }

    private func stepDebris(_ delta: Double) {
        for piece in debris {
            piece.x += piece.drift * delta
            if piece.x < 0.05 { piece.x = 0.05; piece.drift = abs(piece.drift) }
            if piece.x > 0.95 { piece.x = 0.95; piece.drift = -abs(piece.drift) }
        }
    }

    private func evaluateClear() {
        let boatsDone = boats.allSatisfy { $0.docked }
        let millsDone = mills.allSatisfy { $0.complete }
        let creaturesDone = creatures.allSatisfy { $0.freed }
        if boatsDone && millsDone && creaturesDone {
            phase = .cleared
        }
    }

    var objectiveProgress: [ObjectiveProgress] {
        var result: [ObjectiveProgress] = []
        if !boats.isEmpty {
            result.append(ObjectiveProgress(id: "boats", kind: .dockBoats, done: boats.filter { $0.docked }.count, required: boats.count))
        }
        if !mills.isEmpty {
            result.append(ObjectiveProgress(id: "mills", kind: .fillMills, done: mills.filter { $0.complete }.count, required: mills.count))
        }
        if !creatures.isEmpty {
            result.append(ObjectiveProgress(id: "creatures", kind: .freeCreatures, done: creatures.filter { $0.freed }.count, required: creatures.count))
        }
        return result
    }

    var totalCapsizes: Int { boats.reduce(0) { $0 + $1.capsizeCount } }
    var calmScore: Double { field.disturbance }

    func earnedStars() -> [StarGoalKind] {
        guard phase == .cleared else { return [] }
        var stars: [StarGoalKind] = [.clear]
        for goal in level.starGoals where goal.kind != .clear {
            switch goal.kind {
            case .noCapsize:
                if totalCapsizes == 0 { stars.append(.noCapsize) }
            case .calmWater:
                if calmScore <= goal.threshold { stars.append(.calmWater) }
            case .efficient:
                if elapsed <= goal.threshold { stars.append(.efficient) }
            case .clear:
                break
            }
        }
        return stars
    }
}
