import Foundation

struct CoastRegion: Codable, Hashable, Identifiable {
    var id: String
    var name: String
    var subtitle: String
    var paletteId: String
    var featured: BayMechanic
    var isNight: Bool
    var order: Int
}

struct WorldMapNode: Hashable, Identifiable {
    var id: String
    var level: LevelDefinition
    var anchorX: Double
    var anchorY: Double
}
