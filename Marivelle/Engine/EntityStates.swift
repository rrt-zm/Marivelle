import Foundation

final class BoatState: Identifiable {
    let def: BoatDef
    var id: String { def.id }
    var x: Double
    var roll: Double = 0
    var rollVelocity: Double = 0
    var capsized: Bool = false
    var rightingTimer: Double = 0
    var docked: Bool = false
    var capsizeCount: Int = 0

    init(def: BoatDef) {
        self.def = def
        self.x = def.startX
    }

    var direction: Double { def.dockX >= def.startX ? 1 : -1 }
}

final class MillState: Identifiable {
    let def: MillDef
    var id: String { def.id }
    var hold: Double = 0
    var wheelAngle: Double = 0
    var complete: Bool = false
    var spinning: Bool = false

    init(def: MillDef) { self.def = def }

    var progress: Double { min(1, hold / max(def.holdSeconds, 0.001)) }
}

final class CreatureState: Identifiable {
    let def: CreatureDef
    var id: String { def.id }
    var liftHold: Double = 0
    var freed: Bool = false
    var swimProgress: Double = 0
    var floatOffset: Double = 0

    init(def: CreatureDef) { self.def = def }

    var liftProgress: Double { min(1, liftHold / max(def.holdSeconds, 0.001)) }
}

final class DebrisState: Identifiable {
    let def: DebrisDef
    var id: String { def.id }
    var x: Double
    var drift: Double

    init(def: DebrisDef) {
        self.def = def
        self.x = def.startX
        self.drift = def.startX < 0.5 ? 0.012 : -0.012
    }
}
