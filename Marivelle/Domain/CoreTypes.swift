import Foundation

enum BayMechanic: String, Codable, CaseIterable, Identifiable {
    case tides
    case passages
    case mills
    case creatures
    case reefs
    case locks
    case whirlpools
    case nightTide
    case debris
    case multiBasin

    var id: String { rawValue }

    var title: String {
        switch self {
        case .tides: return "Tides"
        case .passages: return "Passages"
        case .mills: return "Water Mills"
        case .creatures: return "Sea Creatures"
        case .reefs: return "Reefs"
        case .locks: return "Locks"
        case .whirlpools: return "Whirlpools"
        case .nightTide: return "Night Tides"
        case .debris: return "Drifting Debris"
        case .multiBasin: return "Twin Basins"
        }
    }

    var blurb: String {
        switch self {
        case .tides: return "Rest a finger and drag to raise or lower the whole bay."
        case .passages: return "Float boats through gaps that open only at the right height."
        case .mills: return "Hold the water at a mark to turn the mill wheels."
        case .creatures: return "Lift stranded creatures gently off the rocks."
        case .reefs: return "Keep boats off the reefs, especially when waves roll."
        case .locks: return "Sluice walls trap water and hold separate levels."
        case .whirlpools: return "Swirling water rocks anything that drifts near."
        case .nightTide: return "The moon caps how high the tide can reach."
        case .debris: return "Floating debris drifts on the surface and blocks lanes."
        case .multiBasin: return "Two basins, one tide — balance them together."
        }
    }
}

enum CreatureKind: String, Codable, CaseIterable {
    case turtle
    case seal
    case fish

    var displayName: String {
        switch self {
        case .turtle: return "Turtle"
        case .seal: return "Seal"
        case .fish: return "Fish"
        }
    }
}

enum ObjectiveKind: String, Codable {
    case dockBoats
    case fillMills
    case freeCreatures

    func phrase(_ count: Int) -> String {
        switch self {
        case .dockBoats: return count == 1 ? "Dock the boat" : "Dock \(count) boats"
        case .fillMills: return count == 1 ? "Fill the mill" : "Fill \(count) mills"
        case .freeCreatures: return count == 1 ? "Free the creature" : "Free \(count) creatures"
        }
    }
}

struct Objective: Codable, Identifiable, Hashable {
    var id: String
    var kind: ObjectiveKind
    var required: Int
}

enum StarGoalKind: String, Codable, CaseIterable {
    case clear
    case noCapsize
    case calmWater
    case efficient

    var label: String {
        switch self {
        case .clear: return "Clear the bay"
        case .noCapsize: return "No boats capsized"
        case .calmWater: return "Keep the water calm"
        case .efficient: return "Settle it swiftly"
        }
    }
}

struct StarGoal: Codable, Hashable {
    var kind: StarGoalKind
    var threshold: Double
}

enum TideRhythm: String, Codable {
    case steady
    case moon

    var isNight: Bool { self == .moon }
}

struct TideModifierDef: Codable, Hashable {
    var rhythm: TideRhythm
    var period: Double
    var ceilingLow: Double
    var ceilingHigh: Double
    var phase: Double

    static let steady = TideModifierDef(rhythm: .steady, period: 0, ceilingLow: 1, ceilingHigh: 1, phase: 0)

    func ceiling(at time: Double) -> Double {
        switch rhythm {
        case .steady:
            return ceilingHigh
        case .moon:
            let t = (time / max(period, 0.001)) * 2 * Double.pi + phase
            let wave = (sin(t) + 1) / 2
            return ceilingLow + (ceilingHigh - ceilingLow) * wave
        }
    }

    func moonPhase(at time: Double) -> Double {
        guard rhythm == .moon else { return 0 }
        let t = (time / max(period, 0.001)) * 2 * Double.pi + phase
        return (sin(t) + 1) / 2
    }
}
