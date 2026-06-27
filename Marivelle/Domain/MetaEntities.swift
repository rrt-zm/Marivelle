import Foundation

enum QuestMetric: String, Codable {
    case baysCleared
    case creaturesFreed
    case millsFilled
    case boatsDocked
    case calmClears
    case starsEarned
    case regionReached
}

struct QuestDef: Codable, Hashable, Identifiable {
    var id: String
    var title: String
    var detail: String
    var metric: QuestMetric
    var target: Int
    var reward: Int
}

enum AchievementTier: String, Codable {
    case shell
    case coral
    case pearl
}

struct AchievementDef: Codable, Hashable, Identifiable {
    var id: String
    var title: String
    var detail: String
    var metric: QuestMetric
    var target: Int
    var tier: AchievementTier
    var iconSymbol: String
}

enum CosmeticKind: String, Codable, CaseIterable {
    case palette
    case boat
    case ambience

    var title: String {
        switch self {
        case .palette: return "Palettes"
        case .boat: return "Boat Styles"
        case .ambience: return "Soundscapes"
        }
    }
}

struct CosmeticDef: Codable, Hashable, Identifiable {
    var id: String
    var kind: CosmeticKind
    var name: String
    var detail: String
    var price: Int
    var paletteId: String?
    var boatStyleId: String?
    var ambienceId: String?
}
