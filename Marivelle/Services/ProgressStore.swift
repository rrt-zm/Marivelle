import Foundation
import Observation

struct ClearResult {
    var level: LevelDefinition
    var stars: [StarGoalKind]
    var time: Double
    var capsizes: Int
    var calm: Bool
    var newStars: Int
    var coinsEarned: Bool
    var coins: Int
    var firstClear: Bool
}

@MainActor
@Observable
final class ProgressStore {
    private var save: GameSave
    private let service: SaveService
    private let content: ContentLibrary

    var pendingAchievements: [AchievementDef] = []

    init(service: SaveService, content: ContentLibrary) {
        self.service = service
        self.content = content
        self.save = service.load()
    }

    var currency: Int { save.currency }
    var onboardingComplete: Bool { save.onboardingComplete }
    var settings: GameSettings { save.settings }
    var stats: LifetimeStats { save.stats }
    var equipped: EquippedCosmetics { save.equipped }
    var reachedRegionOrder: Int { save.reachedRegionOrder }
    var inProgress: BaySnapshot? { save.inProgress }
    var daily: DailyRecord { save.daily }

    var totalStars: Int { save.levelRecords.values.reduce(0) { $0 + $1.stars } }
    var clearedCount: Int { save.levelRecords.values.filter { $0.cleared }.count }

    func record(for levelId: String) -> LevelRecord {
        save.levelRecords[levelId] ?? LevelRecord()
    }

    func stars(for levelId: String) -> Int {
        save.levelRecords[levelId]?.stars ?? 0
    }

    func isLevelCleared(_ levelId: String) -> Bool {
        save.levelRecords[levelId]?.cleared ?? false
    }

    func isLevelUnlocked(_ levelId: String) -> Bool {
        guard let idx = content.index(of: levelId) else { return false }
        if idx == 0 { return true }
        return isLevelCleared(content.allLevels[idx - 1].id)
    }

    func isRegionUnlocked(_ region: CoastRegion) -> Bool {
        guard let levels = content.levelsByRegion[region.id], let first = levels.first else { return false }
        return isLevelUnlocked(first.id)
    }

    func regionStars(_ regionId: String) -> Int {
        (content.levelsByRegion[regionId] ?? []).reduce(0) { $0 + stars(for: $1.id) }
    }

    func regionMaxStars(_ regionId: String) -> Int {
        (content.levelsByRegion[regionId] ?? []).count * 3
    }

    @discardableResult
    func recordClear(level: LevelDefinition, stars earned: [StarGoalKind], time: Double, capsizes: Int, calm: Bool) -> ClearResult {
        var existing = save.levelRecords[level.id] ?? LevelRecord()
        let wasCleared = existing.cleared
        let previousStars = existing.stars
        let starCount = earned.count

        existing.cleared = true
        existing.stars = max(existing.stars, starCount)
        if existing.bestTime == 0 || time < existing.bestTime { existing.bestTime = time }
        existing.calmCleared = existing.calmCleared || calm
        save.levelRecords[level.id] = existing

        let gainedStars = max(0, existing.stars - previousStars)

        if !wasCleared {
            save.stats.baysCleared += 1
            save.stats.boatsDocked += level.boats.count
            save.stats.millsFilled += level.mills.count
            save.stats.creaturesFreed += level.creatures.count
        }
        save.stats.starsEarned += gainedStars
        save.stats.capsizes += capsizes
        if calm { save.stats.calmClears += 1 }

        if let region = content.region(id: level.worldId) {
            let nextOrder = region.order
            if !wasCleared && level.index == (content.levelsByRegion[level.worldId]?.count ?? 0) {
                save.reachedRegionOrder = max(save.reachedRegionOrder, nextOrder + 1)
            }
            save.reachedRegionOrder = max(save.reachedRegionOrder, nextOrder)
        }

        var coins = gainedStars * 18
        if !wasCleared { coins += 30 }
        save.currency += coins

        clearInProgress(levelId: level.id)
        refreshAchievements()
        persist()

        return ClearResult(level: level, stars: earned, time: time, capsizes: capsizes, calm: calm, newStars: gainedStars, coinsEarned: coins > 0, coins: coins, firstClear: !wasCleared)
    }

    func recordDailyClear(levelId: String, stars: Int, dateKey: String) {
        if save.daily.dateKey == dateKey && save.daily.cleared { return }
        save.daily = DailyRecord(dateKey: dateKey, levelId: levelId, cleared: true, stars: stars)
        save.stats.dailiesCleared += 1
        save.currency += 25
        persist()
    }

    func addPlaytime(_ seconds: Double) {
        save.stats.secondsPlayed += seconds
        persist()
    }

    func completeOnboarding() {
        save.onboardingComplete = true
        persist()
    }

    func resetOnboarding() {
        save.onboardingComplete = false
        persist()
    }

    func saveInProgress(_ snapshot: BaySnapshot) {
        save.inProgress = snapshot
        persist()
    }

    func clearInProgress(levelId: String) {
        if save.inProgress?.levelId == levelId {
            save.inProgress = nil
            persist()
        }
    }

    func clearAnyInProgress() {
        save.inProgress = nil
        persist()
    }

    func metricValue(_ metric: QuestMetric) -> Int {
        switch metric {
        case .baysCleared: return save.stats.baysCleared
        case .creaturesFreed: return save.stats.creaturesFreed
        case .millsFilled: return save.stats.millsFilled
        case .boatsDocked: return save.stats.boatsDocked
        case .calmClears: return save.stats.calmClears
        case .starsEarned: return save.stats.starsEarned
        case .regionReached: return save.reachedRegionOrder + 1
        }
    }

    func questProgress(_ quest: QuestDef) -> Int { min(metricValue(quest.metric), quest.target) }
    func isQuestComplete(_ quest: QuestDef) -> Bool { metricValue(quest.metric) >= quest.target }
    func isQuestClaimed(_ quest: QuestDef) -> Bool { save.claimedQuests.contains(quest.id) }
    func canClaimQuest(_ quest: QuestDef) -> Bool { isQuestComplete(quest) && !isQuestClaimed(quest) }

    func claimQuest(_ quest: QuestDef) {
        guard canClaimQuest(quest) else { return }
        save.claimedQuests.insert(quest.id)
        save.currency += quest.reward
        persist()
    }

    func achievementProgress(_ achievement: AchievementDef) -> Int { min(metricValue(achievement.metric), achievement.target) }
    func isAchievementUnlocked(_ achievement: AchievementDef) -> Bool { metricValue(achievement.metric) >= achievement.target }

    private func refreshAchievements() {
        for achievement in content.achievements where isAchievementUnlocked(achievement) {
            if !save.achievementUnlocked.contains(achievement.id) {
                save.achievementUnlocked.insert(achievement.id)
                pendingAchievements.append(achievement)
            }
        }
    }

    func drainPendingAchievement() -> AchievementDef? {
        guard !pendingAchievements.isEmpty else { return nil }
        return pendingAchievements.removeFirst()
    }

    func isCosmeticUnlocked(_ cosmetic: CosmeticDef) -> Bool {
        cosmetic.price == 0 || save.unlockedCosmetics.contains(cosmetic.id)
    }

    func isCosmeticEquipped(_ cosmetic: CosmeticDef) -> Bool {
        switch cosmetic.kind {
        case .palette: return save.equipped.paletteId == cosmetic.paletteId
        case .boat: return save.equipped.boatStyleId == cosmetic.boatStyleId
        case .ambience: return save.equipped.ambienceId == cosmetic.ambienceId
        }
    }

    func canAfford(_ cosmetic: CosmeticDef) -> Bool { save.currency >= cosmetic.price }

    @discardableResult
    func purchase(_ cosmetic: CosmeticDef) -> Bool {
        guard !isCosmeticUnlocked(cosmetic), canAfford(cosmetic) else { return false }
        save.currency -= cosmetic.price
        save.unlockedCosmetics.insert(cosmetic.id)
        persist()
        return true
    }

    func equip(_ cosmetic: CosmeticDef) {
        guard isCosmeticUnlocked(cosmetic) else { return }
        switch cosmetic.kind {
        case .palette: if let id = cosmetic.paletteId { save.equipped.paletteId = id }
        case .boat: if let id = cosmetic.boatStyleId { save.equipped.boatStyleId = id }
        case .ambience: if let id = cosmetic.ambienceId { save.equipped.ambienceId = id }
        }
        persist()
    }

    func updateSettings(_ transform: (inout GameSettings) -> Void) {
        var copy = save.settings
        transform(&copy)
        save.settings = copy
        persist()
    }

    func resetAllProgress() {
        let keepSettings = save.settings
        save = GameSave()
        save.settings = keepSettings
        persist()
    }

    private func persist() {
        service.save(save)
    }
}
