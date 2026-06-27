import Foundation

struct BoatSnap: Codable {
    var id: String
    var x: Double
    var docked: Bool
    var capsizeCount: Int
}

struct MillSnap: Codable {
    var id: String
    var hold: Double
    var complete: Bool
}

struct CreatureSnap: Codable {
    var id: String
    var liftHold: Double
    var freed: Bool
    var swimProgress: Double
}

struct BaySnapshot: Codable {
    var levelId: String
    var target: Double
    var elapsed: Double
    var heights: [Double]
    var velocities: [Double]
    var boats: [BoatSnap]
    var mills: [MillSnap]
    var creatures: [CreatureSnap]
}
