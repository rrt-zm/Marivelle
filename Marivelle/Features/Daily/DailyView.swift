import SwiftUI

struct DailyView: View {
    @Environment(AppServices.self) private var services
    @Environment(AppRouter.self) private var router

    private var palette: Palette { Palettes.byId(services.store.equipped.paletteId) }
    private var todayLevel: LevelDefinition { services.daily.dailyLevel() }
    private var dateKey: String { services.daily.dateKey() }
    private var clearedToday: Bool {
        services.store.daily.dateKey == dateKey && services.store.daily.cleared
    }

    var body: some View {
        ZStack {
            WatercolorBackground(palette: palette)
            ScrollView {
                VStack(alignment: .leading, spacing: DS.Space.l) {
                    SectionHeader(title: "Daily Bay", subtitle: prettyDate())
                        .padding(.top, DS.Space.l)

                    PaperPanel {
                        VStack(spacing: DS.Space.l) {
                            HStack {
                                Image(systemName: "sun.max.fill")
                                    .font(.system(size: 28))
                                    .foregroundStyle(palette.accent)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(todayLevel.title)
                                        .font(DS.display(20, weight: .bold))
                                        .foregroundStyle(palette.ink)
                                    Text(services.content.region(id: todayLevel.worldId)?.name ?? "Open Bay")
                                        .font(DS.text(13))
                                        .foregroundStyle(palette.ink.opacity(0.6))
                                }
                                Spacer()
                            }

                            HStack(spacing: DS.Space.s) {
                                ForEach(todayLevel.mechanics) { mechanic in
                                    TagChip(text: mechanic.title, systemName: "sparkles")
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)

                            if clearedToday {
                                VStack(spacing: DS.Space.s) {
                                    Text("Today's bay is calm")
                                        .font(DS.text(15, weight: .semibold))
                                        .foregroundStyle(palette.goal)
                                    StarRow(earned: services.store.daily.stars, total: 3, size: 22, spacing: 8)
                                }
                            }

                            Button(action: { router.openLevel(todayLevel, mode: .daily) }) {
                                Text(clearedToday ? "Play Again" : "Play Today's Bay")
                            }
                            .buttonStyle(SoftButtonStyle(palette: palette, tint: clearedToday ? nil : palette.goal))
                        }
                    }

                    PaperPanel {
                        HStack {
                            Image(systemName: "calendar")
                                .foregroundStyle(palette.calm)
                            Text("A new bay drifts in each day, chosen by the date. Cleared dailies add a few drops to your tide.")
                                .font(DS.text(13))
                                .foregroundStyle(palette.ink.opacity(0.7))
                        }
                    }

                    Color.clear.frame(height: 90)
                }
                .padding(.horizontal, DS.Space.l)
            }
        }
        .environment(\.palette, palette)
    }

    private func prettyDate() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMMM d"
        return formatter.string(from: Date())
    }
}
