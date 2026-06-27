import Foundation

struct ReefDef: Codable, Hashable, Identifiable {
    var id: String
    var x: Double
    var halfWidth: Double
    var crest: Double
}

struct BoatDef: Codable, Hashable, Identifiable {
    var id: String
    var startX: Double
    var dockX: Double
    var draft: Double
    var floatMin: Double
    var hue: Int
}

struct MillDef: Codable, Hashable, Identifiable {
    var id: String
    var x: Double
    var mark: Double
    var tolerance: Double
    var holdSeconds: Double
}

struct CreatureDef: Codable, Hashable, Identifiable {
    var id: String
    var kind: CreatureKind
    var x: Double
    var perch: Double
    var lift: Double
    var holdSeconds: Double
}

struct LockDef: Codable, Hashable, Identifiable {
    var id: String
    var x: Double
    var wallHeight: Double
}

struct WhirlpoolDef: Codable, Hashable, Identifiable {
    var id: String
    var x: Double
    var radius: Double
    var strength: Double
}

struct DebrisDef: Codable, Hashable, Identifiable {
    var id: String
    var startX: Double
    var width: Double
}

struct LevelDefinition: Codable, Hashable, Identifiable {
    var id: String
    var worldId: String
    var index: Int
    var title: String
    var tideFloor: Double
    var tideCeiling: Double
    var startLevel: Double
    var mechanics: [BayMechanic]
    var reefs: [ReefDef]
    var boats: [BoatDef]
    var mills: [MillDef]
    var creatures: [CreatureDef]
    var locks: [LockDef]
    var whirlpools: [WhirlpoolDef]
    var debris: [DebrisDef]
    var tide: TideModifierDef
    var calmThreshold: Double
    var parSeconds: Double

    var objectives: [Objective] {
        var result: [Objective] = []
        if !boats.isEmpty {
            result.append(Objective(id: "\(id).boats", kind: .dockBoats, required: boats.count))
        }
        if !mills.isEmpty {
            result.append(Objective(id: "\(id).mills", kind: .fillMills, required: mills.count))
        }
        if !creatures.isEmpty {
            result.append(Objective(id: "\(id).creatures", kind: .freeCreatures, required: creatures.count))
        }
        return result
    }

    var starGoals: [StarGoal] {
        var goals: [StarGoal] = [StarGoal(kind: .clear, threshold: 0)]
        if !boats.isEmpty {
            goals.append(StarGoal(kind: .noCapsize, threshold: 0))
        } else {
            goals.append(StarGoal(kind: .calmWater, threshold: calmThreshold))
        }
        goals.append(StarGoal(kind: .efficient, threshold: parSeconds))
        return goals
    }
}
