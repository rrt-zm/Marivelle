import Foundation

enum ThemePreference: String, Codable, CaseIterable {
    case system
    case day
    case night

    var label: String {
        switch self {
        case .system: return "System"
        case .day: return "Day"
        case .night: return "Night"
        }
    }
}

struct GameSettings: Codable {
    var soundEnabled: Bool = true
    var musicEnabled: Bool = true
    var ambienceEnabled: Bool = true
    var hapticsEnabled: Bool = true
    var reducedMotion: Bool = false
    var theme: ThemePreference = .system
}

struct LifetimeStats: Codable {
    var baysCleared: Int = 0
    var starsEarned: Int = 0
    var boatsDocked: Int = 0
    var millsFilled: Int = 0
    var creaturesFreed: Int = 0
    var calmClears: Int = 0
    var capsizes: Int = 0
    var secondsPlayed: Double = 0
    var dailiesCleared: Int = 0
}

struct LevelRecord: Codable {
    var stars: Int = 0
    var cleared: Bool = false
    var bestTime: Double = 0
    var calmCleared: Bool = false
}

struct DailyRecord: Codable {
    var dateKey: String = ""
    var levelId: String = ""
    var cleared: Bool = false
    var stars: Int = 0
}

struct EquippedCosmetics: Codable {
    var paletteId: String = "dawn"
    var boatStyleId: String = "cream"
    var ambienceId: String = "gulls"
}

struct GameSave: Codable {
    var schemaVersion: Int = 1
    var onboardingComplete: Bool = false
    var currency: Int = 0
    var levelRecords: [String: LevelRecord] = [:]
    var unlockedCosmetics: Set<String> = ["pal-dawn", "boat-cream", "amb-gulls"]
    var equipped: EquippedCosmetics = EquippedCosmetics()
    var questProgress: [String: Int] = [:]
    var claimedQuests: Set<String> = []
    var achievementUnlocked: Set<String> = []
    var settings: GameSettings = GameSettings()
    var stats: LifetimeStats = LifetimeStats()
    var daily: DailyRecord = DailyRecord()
    var inProgress: BaySnapshot?
    var reachedRegionOrder: Int = 0

    static let `default` = GameSave()
}
