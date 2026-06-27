import Foundation

struct RegionBlueprint {
    var region: CoastRegion
    var levelCount: Int
    var mechanics: [BayMechanic]
}

enum LevelFactory {
    static func clamp(_ value: Double, _ lo: Double, _ hi: Double) -> Double {
        min(max(value, lo), hi)
    }

    static func stableHash(_ string: String) -> UInt64 {
        var hash: UInt64 = 1469598103934665603
        for byte in string.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 1099511628211
        }
        return hash
    }

    static func makeLevel(blueprint: RegionBlueprint, localIndex: Int, globalIndex: Int) -> LevelDefinition {
        var rng = Rng(seed: UInt64(globalIndex + 1) &* 7919 &+ stableHash(blueprint.region.id))
        let difficulty = Double(localIndex) / Double(max(1, blueprint.levelCount - 1))

        let isNight = blueprint.region.isNight
        let tideFloor = 0.07
        let tideCeiling = isNight ? 0.82 : 0.92
        let startLevel = clamp(rng.range(0.16, 0.30), tideFloor, tideCeiling)

        var mechanics = blueprint.mechanics
        var reefs: [ReefDef] = []
        var boats: [BoatDef] = []
        var mills: [MillDef] = []
        var creatures: [CreatureDef] = []
        var locks: [LockDef] = []
        var whirlpools: [WhirlpoolDef] = []
        var debris: [DebrisDef] = []

        let tide: TideModifierDef
        if isNight {
            tide = TideModifierDef(rhythm: .moon, period: rng.range(12, 17), ceilingLow: 0.42, ceilingHigh: tideCeiling, phase: rng.range(0, 2))
        } else {
            tide = .steady
        }

        if mechanics.contains(.locks) {
            let wall = clamp(rng.range(0.42, 0.55), 0.3, 0.6)
            locks.append(LockDef(id: "lock-0", x: 0.5, wallHeight: wall))
        }

        if mechanics.contains(.whirlpools) {
            let count = rng.int(1, difficulty > 0.5 ? 2 : 1)
            for w in 0..<count {
                let x = count == 1 ? 0.5 : (w == 0 ? 0.34 : 0.66)
                whirlpools.append(WhirlpoolDef(id: "whirl-\(w)", x: x, radius: rng.range(0.07, 0.13), strength: rng.range(0.45, 0.5 + difficulty * 0.7)))
            }
        }

        if mechanics.contains(.passages) || mechanics.contains(.reefs) {
            let reefCount = mechanics.contains(.reefs) ? rng.int(2, 3) : rng.int(1, 2)
            for r in 0..<reefCount {
                let slot = (Double(r) + 1) / Double(reefCount + 1)
                let jitter = rng.range(-0.05, 0.05)
                let crest = clamp(rng.range(0.40, 0.45 + difficulty * 0.25), startLevel + 0.12, tideCeiling - 0.12)
                reefs.append(ReefDef(id: "reef-\(r)", x: clamp(slot + jitter, 0.12, 0.88), halfWidth: rng.range(0.03, 0.055), crest: crest))
            }
        }

        if mechanics.contains(.passages) || mechanics.contains(.reefs) {
            let boatCount = rng.int(1, difficulty > 0.6 ? 3 : 2)
            let highestCrest = reefs.map { $0.crest }.max() ?? 0.4
            for b in 0..<boatCount {
                let leftToRight = b % 2 == 0
                let draft = 0.05
                let floatMin = clamp(rng.range(0.14, 0.24), tideFloor + 0.03, 0.3)
                let startX = leftToRight ? rng.range(0.06, 0.12) : rng.range(0.88, 0.94)
                let dockX = leftToRight ? rng.range(0.88, 0.94) : rng.range(0.06, 0.12)
                let needed = highestCrest + draft + 0.04
                _ = clamp(needed, tideFloor, tideCeiling)
                boats.append(BoatDef(id: "boat-\(b)", startX: startX, dockX: dockX, draft: draft, floatMin: floatMin, hue: rng.int(0, 5)))
            }
        }

        if mechanics.contains(.mills) {
            let millCount = rng.int(1, difficulty > 0.5 ? 2 : 1)
            for m in 0..<millCount {
                let x = millCount == 1 ? clamp(rng.range(0.35, 0.65), 0.2, 0.8) : (m == 0 ? 0.3 : 0.7)
                let mark = clamp(rng.range(0.45, 0.45 + difficulty * 0.25), tideFloor + 0.15, tideCeiling - 0.1)
                let tol = clamp(0.075 - difficulty * 0.03, 0.04, 0.08)
                mills.append(MillDef(id: "mill-\(m)", x: x, mark: mark, tolerance: tol, holdSeconds: rng.range(2.4, 3.6)))
            }
        }

        if mechanics.contains(.creatures) {
            let creatureCount = rng.int(1, difficulty > 0.5 ? 3 : 2)
            let kinds: [CreatureKind] = [.turtle, .seal, .fish]
            for c in 0..<creatureCount {
                let x = (Double(c) + 1) / Double(creatureCount + 1) + rng.range(-0.04, 0.04)
                let perch = clamp(rng.range(0.32, 0.32 + difficulty * 0.22), tideFloor + 0.2, tideCeiling - 0.18)
                creatures.append(CreatureDef(id: "creature-\(c)", kind: kinds[c % kinds.count], x: clamp(x, 0.12, 0.88), perch: perch, lift: rng.range(0.06, 0.1), holdSeconds: rng.range(1.1, 1.9)))
            }
        }

        if mechanics.contains(.debris) {
            let count = rng.int(1, 2)
            for d in 0..<count {
                debris.append(DebrisDef(id: "debris-\(d)", startX: rng.range(0.3, 0.7), width: rng.range(0.03, 0.05)))
            }
        }

        if mechanics.contains(.multiBasin) && boats.isEmpty && mills.isEmpty {
            mills.append(MillDef(id: "mill-basin-l", x: 0.28, mark: 0.55, tolerance: 0.07, holdSeconds: 2.6))
            creatures.append(CreatureDef(id: "creature-basin-r", kind: .seal, x: 0.72, perch: 0.42, lift: 0.08, holdSeconds: 1.5))
        }

        if boats.isEmpty && mills.isEmpty && creatures.isEmpty {
            creatures.append(CreatureDef(id: "creature-fallback", kind: .turtle, x: 0.5, perch: 0.4, lift: 0.08, holdSeconds: 1.5))
        }

        if !mechanics.contains(.tides) { mechanics.insert(.tides, at: 0) }

        let calmThreshold = clamp(2.6 - difficulty * 1.0, 1.3, 2.6)
        let parSeconds = 18 + Double(boats.count + mills.count + creatures.count) * 12 + difficulty * 10

        let validated = validate(
            reefs: reefs, boats: boats, mills: mills, creatures: creatures,
            tideFloor: tideFloor, tideCeiling: min(tideCeiling, tide.ceilingHigh == 0 ? tideCeiling : (isNight ? tide.ceilingHigh : tideCeiling))
        )

        return LevelDefinition(
            id: "\(blueprint.region.id)-\(localIndex + 1)",
            worldId: blueprint.region.id,
            index: localIndex + 1,
            title: title(for: blueprint.region, index: localIndex + 1, rng: &rng),
            tideFloor: tideFloor,
            tideCeiling: isNight ? tide.ceilingHigh : tideCeiling,
            startLevel: startLevel,
            mechanics: mechanics,
            reefs: validated.reefs,
            boats: validated.boats,
            mills: validated.mills,
            creatures: validated.creatures,
            locks: locks,
            whirlpools: whirlpools,
            debris: debris,
            tide: tide,
            calmThreshold: calmThreshold,
            parSeconds: parSeconds
        )
    }

    private static func validate(reefs: [ReefDef], boats: [BoatDef], mills: [MillDef], creatures: [CreatureDef], tideFloor: Double, tideCeiling: Double) -> (reefs: [ReefDef], boats: [BoatDef], mills: [MillDef], creatures: [CreatureDef]) {
        let safeCeiling = tideCeiling
        let clampedReefs = reefs.map { reef -> ReefDef in
            var r = reef
            r.crest = clamp(r.crest, tideFloor + 0.1, safeCeiling - 0.1)
            return r
        }
        let highestCrest = clampedReefs.map { $0.crest }.max() ?? 0
        let clampedBoats = boats.map { boat -> BoatDef in
            var b = boat
            b.floatMin = clamp(b.floatMin, tideFloor + 0.02, safeCeiling - 0.2)
            if highestCrest + b.draft + 0.03 > safeCeiling {
                b.draft = max(0.03, safeCeiling - highestCrest - 0.05)
            }
            return b
        }
        let clampedMills = mills.map { mill -> MillDef in
            var m = mill
            m.mark = clamp(m.mark, tideFloor + m.tolerance + 0.05, safeCeiling - m.tolerance - 0.05)
            return m
        }
        let clampedCreatures = creatures.map { creature -> CreatureDef in
            var c = creature
            c.perch = clamp(c.perch, tideFloor + 0.1, safeCeiling - c.lift - 0.05)
            return c
        }
        return (clampedReefs, clampedBoats, clampedMills, clampedCreatures)
    }

    private static func title(for region: CoastRegion, index: Int, rng: inout Rng) -> String {
        let nouns = ["Cove", "Inlet", "Reach", "Shoal", "Lagoon", "Channel", "Narrows", "Pool", "Strand", "Haven", "Bight", "Sound"]
        let adjectives = ["Quiet", "Pale", "Drifting", "Hidden", "Amber", "Misty", "Glass", "Slow", "Tidal", "Silver", "Low", "Still"]
        let adj = adjectives[rng.int(0, adjectives.count - 1)]
        let noun = nouns[rng.int(0, nouns.count - 1)]
        return "\(adj) \(noun)"
    }
}
