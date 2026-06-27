import Foundation

struct ContentLibrary {
    let regions: [CoastRegion]
    let levelsByRegion: [String: [LevelDefinition]]
    let allLevels: [LevelDefinition]
    let cosmetics: [CosmeticDef]
    let quests: [QuestDef]
    let achievements: [AchievementDef]

    static let shared = ContentLibrary.build()

    func level(id: String) -> LevelDefinition? {
        allLevels.first { $0.id == id }
    }

    func region(id: String) -> CoastRegion? {
        regions.first { $0.id == id }
    }

    func index(of levelId: String) -> Int? {
        allLevels.firstIndex { $0.id == levelId }
    }

    func nextLevel(after levelId: String) -> LevelDefinition? {
        guard let idx = index(of: levelId), idx + 1 < allLevels.count else { return nil }
        return allLevels[idx + 1]
    }

    private static func build() -> ContentLibrary {
        let blueprints: [RegionBlueprint] = [
            RegionBlueprint(region: CoastRegion(id: "harbor", name: "Harbor Shallows", subtitle: "Where the tide first speaks", paletteId: "dawn", featured: .passages, isNight: false, order: 0), levelCount: 6, mechanics: [.tides, .passages]),
            RegionBlueprint(region: CoastRegion(id: "millstone", name: "Millstone Cove", subtitle: "Old wheels waiting for water", paletteId: "morning", featured: .mills, isNight: false, order: 1), levelCount: 6, mechanics: [.tides, .mills]),
            RegionBlueprint(region: CoastRegion(id: "turtlerocks", name: "Turtle Rocks", subtitle: "Gentle hands lift the stranded", paletteId: "meadow", featured: .creatures, isNight: false, order: 2), levelCount: 6, mechanics: [.tides, .creatures]),
            RegionBlueprint(region: CoastRegion(id: "reefline", name: "The Reefline", subtitle: "Mind the stone beneath the foam", paletteId: "noon", featured: .reefs, isNight: false, order: 3), levelCount: 7, mechanics: [.tides, .reefs, .passages]),
            RegionBlueprint(region: CoastRegion(id: "thelocks", name: "The Locks", subtitle: "Two waters held apart", paletteId: "dusk", featured: .locks, isNight: false, order: 4), levelCount: 7, mechanics: [.tides, .locks, .multiBasin, .passages]),
            RegionBlueprint(region: CoastRegion(id: "whirlbay", name: "Whirl Bay", subtitle: "The water turns on itself", paletteId: "storm", featured: .whirlpools, isNight: false, order: 5), levelCount: 7, mechanics: [.tides, .whirlpools, .passages, .creatures]),
            RegionBlueprint(region: CoastRegion(id: "moonlit", name: "Moonlit Narrows", subtitle: "The moon decides the ceiling", paletteId: "night", featured: .nightTide, isNight: true, order: 6), levelCount: 7, mechanics: [.tides, .nightTide, .passages, .mills]),
            RegionBlueprint(region: CoastRegion(id: "northern", name: "Northern Cliffs", subtitle: "Everything the coast has taught", paletteId: "aurora", featured: .multiBasin, isNight: true, order: 7), levelCount: 8, mechanics: [.tides, .nightTide, .reefs, .passages, .mills, .creatures, .whirlpools, .debris])
        ]

        var regions: [CoastRegion] = []
        var byRegion: [String: [LevelDefinition]] = [:]
        var all: [LevelDefinition] = []
        var globalIndex = 0

        for blueprint in blueprints {
            regions.append(blueprint.region)
            var levels: [LevelDefinition] = []
            for local in 0..<blueprint.levelCount {
                let level = LevelFactory.makeLevel(blueprint: blueprint, localIndex: local, globalIndex: globalIndex)
                levels.append(level)
                all.append(level)
                globalIndex += 1
            }
            byRegion[blueprint.region.id] = levels
        }

        return ContentLibrary(
            regions: regions,
            levelsByRegion: byRegion,
            allLevels: all,
            cosmetics: cosmeticCatalog(),
            quests: questCatalog(),
            achievements: achievementCatalog()
        )
    }

    private static func cosmeticCatalog() -> [CosmeticDef] {
        [
            CosmeticDef(id: "pal-dawn", kind: .palette, name: "Harbor Dawn", detail: "Soft amber over pale blue", price: 0, paletteId: "dawn", boatStyleId: nil, ambienceId: nil),
            CosmeticDef(id: "pal-meadow", kind: .palette, name: "Sea Meadow", detail: "Greens of a sheltered cove", price: 120, paletteId: "meadow", boatStyleId: nil, ambienceId: nil),
            CosmeticDef(id: "pal-dusk", kind: .palette, name: "Slow Dusk", detail: "Violet light on still water", price: 180, paletteId: "dusk", boatStyleId: nil, ambienceId: nil),
            CosmeticDef(id: "pal-night", kind: .palette, name: "Moonlit Ink", detail: "Deep indigo and silver", price: 220, paletteId: "night", boatStyleId: nil, ambienceId: nil),
            CosmeticDef(id: "pal-aurora", kind: .palette, name: "Northern Aurora", detail: "Cold ribbons of light", price: 300, paletteId: "aurora", boatStyleId: nil, ambienceId: nil),
            CosmeticDef(id: "boat-cream", kind: .boat, name: "Cream Skiff", detail: "The first little boat", price: 0, paletteId: nil, boatStyleId: "cream", ambienceId: nil),
            CosmeticDef(id: "boat-rust", kind: .boat, name: "Rust Cutter", detail: "Weathered red hull", price: 90, paletteId: nil, boatStyleId: "rust", ambienceId: nil),
            CosmeticDef(id: "boat-teal", kind: .boat, name: "Teal Dory", detail: "Painted sea green", price: 140, paletteId: nil, boatStyleId: "teal", ambienceId: nil),
            CosmeticDef(id: "boat-gold", kind: .boat, name: "Gilded Launch", detail: "A touch of gold leaf", price: 260, paletteId: nil, boatStyleId: "gold", ambienceId: nil),
            CosmeticDef(id: "amb-gulls", kind: .ambience, name: "Gulls & Surf", detail: "Open shore at midday", price: 0, paletteId: nil, boatStyleId: nil, ambienceId: "gulls"),
            CosmeticDef(id: "amb-rain", kind: .ambience, name: "Soft Rain", detail: "A grey, gentle drizzle", price: 110, paletteId: nil, boatStyleId: nil, ambienceId: "rain"),
            CosmeticDef(id: "amb-night", kind: .ambience, name: "Night Tide", detail: "Lapping water under stars", price: 160, paletteId: nil, boatStyleId: nil, ambienceId: "night")
        ]
    }

    private static func questCatalog() -> [QuestDef] {
        [
            QuestDef(id: "q-clear5", title: "Find Your Calm", detail: "Clear 5 bays", metric: .baysCleared, target: 5, reward: 60),
            QuestDef(id: "q-creatures30", title: "Gentle Hands", detail: "Free 30 creatures", metric: .creaturesFreed, target: 30, reward: 90),
            QuestDef(id: "q-mills15", title: "Turning Wheels", detail: "Fill 15 mills", metric: .millsFilled, target: 15, reward: 80),
            QuestDef(id: "q-boats20", title: "Safe Harbors", detail: "Dock 20 boats", metric: .boatsDocked, target: 20, reward: 80),
            QuestDef(id: "q-calm10", title: "Barely a Ripple", detail: "Earn 10 calm clears", metric: .calmClears, target: 10, reward: 120),
            QuestDef(id: "q-stars40", title: "A Sky of Stars", detail: "Earn 40 stars", metric: .starsEarned, target: 40, reward: 140),
            QuestDef(id: "q-north", title: "Reach the Northern Cliffs", detail: "Arrive at the final region", metric: .regionReached, target: 7, reward: 200)
        ]
    }

    private static func achievementCatalog() -> [AchievementDef] {
        [
            AchievementDef(id: "a-first", title: "First Tide", detail: "Clear your first bay", metric: .baysCleared, target: 1, tier: .shell, iconSymbol: "drop.fill"),
            AchievementDef(id: "a-bays10", title: "Coastal Wanderer", detail: "Clear 10 bays", metric: .baysCleared, target: 10, tier: .shell, iconSymbol: "map.fill"),
            AchievementDef(id: "a-bays25", title: "Tidekeeper", detail: "Clear 25 bays", metric: .baysCleared, target: 25, tier: .coral, iconSymbol: "water.waves"),
            AchievementDef(id: "a-bays50", title: "Master of the Coast", detail: "Clear 50 bays", metric: .baysCleared, target: 50, tier: .pearl, iconSymbol: "crown.fill"),
            AchievementDef(id: "a-creatures10", title: "Friend to Turtles", detail: "Free 10 creatures", metric: .creaturesFreed, target: 10, tier: .shell, iconSymbol: "tortoise.fill"),
            AchievementDef(id: "a-creatures50", title: "Keeper of the Shallows", detail: "Free 50 creatures", metric: .creaturesFreed, target: 50, tier: .coral, iconSymbol: "fish.fill"),
            AchievementDef(id: "a-mills10", title: "Miller", detail: "Fill 10 mills", metric: .millsFilled, target: 10, tier: .shell, iconSymbol: "gearshape.fill"),
            AchievementDef(id: "a-boats25", title: "Harbor Master", detail: "Dock 25 boats", metric: .boatsDocked, target: 25, tier: .coral, iconSymbol: "sailboat.fill"),
            AchievementDef(id: "a-calm5", title: "Still Water", detail: "Earn 5 calm clears", metric: .calmClears, target: 5, tier: .shell, iconSymbol: "moon.stars.fill"),
            AchievementDef(id: "a-calm25", title: "Untroubled Sea", detail: "Earn 25 calm clears", metric: .calmClears, target: 25, tier: .pearl, iconSymbol: "sparkles"),
            AchievementDef(id: "a-stars30", title: "Constellation", detail: "Earn 30 stars", metric: .starsEarned, target: 30, tier: .coral, iconSymbol: "star.fill"),
            AchievementDef(id: "a-stars90", title: "The Whole Night Sky", detail: "Earn 90 stars", metric: .starsEarned, target: 90, tier: .pearl, iconSymbol: "star.circle.fill")
        ]
    }
}
