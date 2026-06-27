import SwiftUI

enum JournalTab: String, CaseIterable, Identifiable {
    case quests
    case achievements
    case stats
    case cosmetics

    var id: String { rawValue }
    var title: String {
        switch self {
        case .quests: return "Quests"
        case .achievements: return "Badges"
        case .stats: return "Stats"
        case .cosmetics: return "Shop"
        }
    }
}

struct JournalView: View {
    @Environment(AppServices.self) private var services
    @State private var tab: JournalTab = .quests

    private var palette: Palette { Palettes.byId(services.store.equipped.paletteId) }

    var body: some View {
        ZStack {
            WatercolorBackground(palette: palette, showGulls: false)
            VStack(spacing: DS.Space.m) {
                HStack {
                    SectionHeader(title: "Journal", subtitle: "Your journey along the coast")
                    Spacer()
                    CurrencyBadge(amount: services.store.currency)
                }
                .padding(.horizontal, DS.Space.l)
                .padding(.top, DS.Space.l)

                segmented

                ScrollView {
                    VStack(spacing: DS.Space.m) {
                        switch tab {
                        case .quests: QuestsSection()
                        case .achievements: AchievementsSection()
                        case .stats: StatisticsSection()
                        case .cosmetics: CosmeticsSection()
                        }
                        Color.clear.frame(height: 90)
                    }
                    .padding(.horizontal, DS.Space.l)
                    .padding(.top, DS.Space.s)
                }
            }
        }
        .environment(\.palette, palette)
    }

    private var segmented: some View {
        HStack(spacing: 6) {
            ForEach(JournalTab.allCases) { item in
                Button {
                    withAnimation(DS.calmSpring) { tab = item }
                    services.haptics.tap()
                } label: {
                    Text(item.title)
                        .font(DS.text(14, weight: .semibold))
                        .foregroundStyle(tab == item ? Color.white : palette.ink.opacity(0.7))
                        .padding(.vertical, DS.Space.s)
                        .frame(maxWidth: .infinity)
                        .background(
                            Capsule().fill(tab == item ? palette.accent : palette.paper.opacity(0.6))
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, DS.Space.l)
    }
}

struct QuestsSection: View {
    @Environment(AppServices.self) private var services
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(spacing: DS.Space.m) {
            ForEach(services.content.quests) { quest in
                let progress = services.store.questProgress(quest)
                let complete = services.store.isQuestComplete(quest)
                let claimed = services.store.isQuestClaimed(quest)
                PaperPanel(padding: DS.Space.m) {
                    VStack(alignment: .leading, spacing: DS.Space.s) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(quest.title)
                                    .font(DS.text(16, weight: .semibold))
                                    .foregroundStyle(palette.ink)
                                Text(quest.detail)
                                    .font(DS.text(12))
                                    .foregroundStyle(palette.ink.opacity(0.6))
                            }
                            Spacer()
                            HStack(spacing: 4) {
                                Image(systemName: "drop.fill").font(.system(size: 11)).foregroundStyle(palette.calm)
                                Text("\(quest.reward)").font(DS.numeric(13, weight: .bold)).foregroundStyle(palette.ink)
                            }
                        }
                        CalmProgressBar(value: Double(progress) / Double(quest.target), tint: complete ? palette.goal : palette.accent)
                        HStack {
                            Text("\(progress)/\(quest.target)")
                                .font(DS.numeric(12, weight: .medium))
                                .foregroundStyle(palette.ink.opacity(0.6))
                            Spacer()
                            if claimed {
                                Label("Claimed", systemImage: "checkmark.seal.fill")
                                    .font(DS.text(12, weight: .semibold))
                                    .foregroundStyle(palette.goal)
                            } else if complete {
                                Button {
                                    services.store.claimQuest(quest)
                                    services.haptics.success()
                                } label: {
                                    Text("Claim")
                                        .font(DS.text(13, weight: .bold))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, DS.Space.m)
                                        .padding(.vertical, 6)
                                        .background(Capsule().fill(palette.goal))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
        }
    }
}

struct AchievementsSection: View {
    @Environment(AppServices.self) private var services
    @Environment(\.palette) private var palette

    private let columns = [GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        LazyVGrid(columns: columns, spacing: DS.Space.m) {
            ForEach(services.content.achievements) { achievement in
                let unlocked = services.store.isAchievementUnlocked(achievement)
                let progress = services.store.achievementProgress(achievement)
                PaperPanel(padding: DS.Space.m) {
                    VStack(spacing: DS.Space.s) {
                        ZStack {
                            Circle()
                                .fill(unlocked ? tierColor(achievement.tier).opacity(0.85) : palette.ink.opacity(0.1))
                                .frame(width: 52, height: 52)
                            Image(systemName: achievement.iconSymbol)
                                .font(.system(size: 22))
                                .foregroundStyle(unlocked ? .white : palette.ink.opacity(0.4))
                        }
                        Text(achievement.title)
                            .font(DS.text(14, weight: .semibold))
                            .foregroundStyle(palette.ink)
                            .multilineTextAlignment(.center)
                        Text(achievement.detail)
                            .font(DS.text(11))
                            .foregroundStyle(palette.ink.opacity(0.6))
                            .multilineTextAlignment(.center)
                        if !unlocked {
                            CalmProgressBar(value: Double(progress) / Double(achievement.target), tint: tierColor(achievement.tier))
                            Text("\(progress)/\(achievement.target)")
                                .font(DS.numeric(11, weight: .medium))
                                .foregroundStyle(palette.ink.opacity(0.5))
                        } else {
                            Label("Earned", systemImage: "checkmark")
                                .font(DS.text(11, weight: .semibold))
                                .foregroundStyle(palette.goal)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }

    private func tierColor(_ tier: AchievementTier) -> Color {
        switch tier {
        case .shell: return palette.calm
        case .coral: return palette.accent
        case .pearl: return palette.goal
        }
    }
}

struct StatisticsSection: View {
    @Environment(AppServices.self) private var services
    @Environment(\.palette) private var palette

    var body: some View {
        let stats = services.store.stats
        VStack(spacing: DS.Space.m) {
            PaperPanel(padding: DS.Space.m) {
                VStack(alignment: .leading, spacing: DS.Space.m) {
                    Text("Lifetime")
                        .font(DS.display(18, weight: .bold))
                        .foregroundStyle(palette.ink)
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: DS.Space.m) {
                        statTile("Bays Cleared", "\(stats.baysCleared)", "map.fill")
                        statTile("Stars Earned", "\(stats.starsEarned)", "star.fill")
                        statTile("Boats Docked", "\(stats.boatsDocked)", "sailboat.fill")
                        statTile("Mills Filled", "\(stats.millsFilled)", "gearshape.fill")
                        statTile("Creatures Freed", "\(stats.creaturesFreed)", "tortoise.fill")
                        statTile("Calm Clears", "\(stats.calmClears)", "leaf.fill")
                        statTile("Dailies", "\(stats.dailiesCleared)", "sun.max.fill")
                        statTile("Time Played", timeString(stats.secondsPlayed), "clock.fill")
                    }
                }
            }

            PaperPanel(padding: DS.Space.m) {
                VStack(alignment: .leading, spacing: DS.Space.m) {
                    Text("Stars by Region")
                        .font(DS.display(18, weight: .bold))
                        .foregroundStyle(palette.ink)
                    ForEach(services.content.regions) { region in
                        let earned = services.store.regionStars(region.id)
                        let total = services.store.regionMaxStars(region.id)
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(region.name).font(DS.text(13)).foregroundStyle(palette.ink.opacity(0.8))
                                Spacer()
                                Text("\(earned)/\(total)").font(DS.numeric(12, weight: .medium)).foregroundStyle(palette.ink.opacity(0.6))
                            }
                            CalmProgressBar(value: total == 0 ? 0 : Double(earned) / Double(total), tint: Palettes.byId(region.paletteId).seaDeep)
                        }
                    }
                }
            }
        }
    }

    private func statTile(_ title: String, _ value: String, _ symbol: String) -> some View {
        HStack(spacing: DS.Space.s) {
            Image(systemName: symbol)
                .font(.system(size: 18))
                .foregroundStyle(palette.calm)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 0) {
                Text(value).font(DS.numeric(18, weight: .bold)).foregroundStyle(palette.ink)
                Text(title).font(DS.text(11)).foregroundStyle(palette.ink.opacity(0.55))
            }
            Spacer()
        }
    }

    private func timeString(_ seconds: Double) -> String {
        let total = Int(seconds)
        let h = total / 3600
        let m = (total % 3600) / 60
        if h > 0 { return "\(h)h \(m)m" }
        return "\(m)m"
    }
}

struct CosmeticsSection: View {
    @Environment(AppServices.self) private var services
    @Environment(\.palette) private var palette

    private let columns = [GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        VStack(spacing: DS.Space.l) {
            ForEach(CosmeticKind.allCases, id: \.self) { kind in
                VStack(alignment: .leading, spacing: DS.Space.s) {
                    Text(kind.title)
                        .font(DS.display(18, weight: .bold))
                        .foregroundStyle(palette.ink)
                    LazyVGrid(columns: columns, spacing: DS.Space.m) {
                        ForEach(services.content.cosmetics.filter { $0.kind == kind }) { cosmetic in
                            CosmeticCard(cosmetic: cosmetic)
                        }
                    }
                }
            }
        }
    }
}

struct CosmeticCard: View {
    @Environment(AppServices.self) private var services
    @Environment(\.palette) private var palette
    let cosmetic: CosmeticDef

    var body: some View {
        let unlocked = services.store.isCosmeticUnlocked(cosmetic)
        let equipped = services.store.isCosmeticEquipped(cosmetic)
        PaperPanel(padding: DS.Space.m) {
            VStack(spacing: DS.Space.s) {
                preview
                Text(cosmetic.name)
                    .font(DS.text(14, weight: .semibold))
                    .foregroundStyle(palette.ink)
                    .multilineTextAlignment(.center)
                Text(cosmetic.detail)
                    .font(DS.text(11))
                    .foregroundStyle(palette.ink.opacity(0.6))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                action(unlocked: unlocked, equipped: equipped)
            }
            .frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder private var preview: some View {
        switch cosmetic.kind {
        case .palette:
            let p = Palettes.byId(cosmetic.paletteId ?? "dawn")
            RoundedRectangle(cornerRadius: DS.Radius.s, style: .continuous)
                .fill(LinearGradient(colors: [p.skyTop, p.seaTop, p.seaDeep], startPoint: .top, endPoint: .bottom))
                .frame(height: 52)
                .overlay(RoundedRectangle(cornerRadius: DS.Radius.s).stroke(palette.paperEdge, lineWidth: 1))
        case .boat:
            ZStack {
                RoundedRectangle(cornerRadius: DS.Radius.s).fill(palette.seaTop.opacity(0.3)).frame(height: 52)
                Image(systemName: "sailboat.fill")
                    .font(.system(size: 26))
                    .foregroundStyle(boatColor)
            }
        case .ambience:
            ZStack {
                RoundedRectangle(cornerRadius: DS.Radius.s).fill(palette.calm.opacity(0.25)).frame(height: 52)
                Image(systemName: ambienceSymbol)
                    .font(.system(size: 24))
                    .foregroundStyle(palette.calm)
            }
        }
    }

    private var boatColor: Color {
        switch cosmetic.boatStyleId {
        case "rust": return Color(hex: 0xC0654F)
        case "teal": return Color(hex: 0x3E8E8A)
        case "gold": return Color(hex: 0xD9A441)
        default: return palette.paper
        }
    }

    private var ambienceSymbol: String {
        switch cosmetic.ambienceId {
        case "rain": return "cloud.rain.fill"
        case "night": return "moon.stars.fill"
        default: return "bird.fill"
        }
    }

    @ViewBuilder private func action(unlocked: Bool, equipped: Bool) -> some View {
        if equipped {
            Label("Equipped", systemImage: "checkmark.circle.fill")
                .font(DS.text(12, weight: .semibold))
                .foregroundStyle(palette.goal)
        } else if unlocked {
            Button {
                services.store.equip(cosmetic)
                services.syncServicesWithSettings()
                if cosmetic.kind == .ambience { services.audio.startAmbience(cosmetic.ambienceId ?? "gulls") }
                services.haptics.tap()
            } label: {
                Text("Equip")
                    .font(DS.text(13, weight: .bold))
                    .foregroundStyle(palette.ink)
                    .padding(.horizontal, DS.Space.l)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(palette.paper.opacity(0.8)))
                    .overlay(Capsule().stroke(palette.paperEdge, lineWidth: 1))
            }
            .buttonStyle(.plain)
        } else {
            Button {
                if services.store.purchase(cosmetic) {
                    services.haptics.success()
                } else {
                    services.haptics.tap()
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "drop.fill").font(.system(size: 11))
                    Text("\(cosmetic.price)").font(DS.numeric(13, weight: .bold))
                }
                .foregroundStyle(services.store.canAfford(cosmetic) ? .white : palette.ink.opacity(0.5))
                .padding(.horizontal, DS.Space.l)
                .padding(.vertical, 6)
                .background(Capsule().fill(services.store.canAfford(cosmetic) ? palette.accent : palette.ink.opacity(0.12)))
            }
            .buttonStyle(.plain)
            .disabled(!services.store.canAfford(cosmetic))
        }
    }
}
