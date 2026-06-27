import SwiftUI

struct ZenView: View {
    @Environment(AppServices.self) private var services
    @Environment(AppRouter.self) private var router

    private var palette: Palette { Palettes.byId(services.store.equipped.paletteId) }

    private var pools: [LevelDefinition] {
        let ids = ["harbor-3", "turtlerocks-2", "whirlbay-2"]
        let picked = ids.compactMap { services.content.level(id: $0) }
        return picked.isEmpty ? Array(services.content.allLevels.prefix(3)) : picked
    }

    var body: some View {
        ZStack {
            WatercolorBackground(palette: palette)
            ScrollView {
                VStack(alignment: .leading, spacing: DS.Space.l) {
                    SectionHeader(title: "Zen Tide", subtitle: "No goals, no pressure — just the water")
                        .padding(.top, DS.Space.l)

                    PaperPanel {
                        VStack(spacing: DS.Space.m) {
                            Image(systemName: "wind")
                                .font(.system(size: 40, weight: .light))
                                .foregroundStyle(palette.calm)
                            Text("Rest here a while. Move the tide, watch the boats drift and the creatures wake. Leave whenever you like.")
                                .font(DS.text(15))
                                .foregroundStyle(palette.ink.opacity(0.75))
                                .multilineTextAlignment(.center)
                        }
                    }

                    Text("Choose a tide pool")
                        .font(DS.display(18, weight: .semibold))
                        .foregroundStyle(palette.ink)

                    ForEach(pools) { level in
                        Button {
                            router.openLevel(level, mode: .zen)
                        } label: {
                            HStack {
                                ZStack {
                                    Circle().fill(Palettes.byId(regionPalette(level)).seaTop.opacity(0.7)).frame(width: 46, height: 46)
                                    Image(systemName: "drop.fill").foregroundStyle(.white)
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(level.title)
                                        .font(DS.text(16, weight: .semibold))
                                        .foregroundStyle(palette.ink)
                                    Text(regionName(level))
                                        .font(DS.text(12))
                                        .foregroundStyle(palette.ink.opacity(0.6))
                                }
                                Spacer()
                                Image(systemName: "chevron.right").foregroundStyle(palette.ink.opacity(0.4))
                            }
                            .padding(DS.Space.m)
                            .background(RoundedRectangle(cornerRadius: DS.Radius.m, style: .continuous).fill(palette.paper.opacity(0.8)))
                            .overlay(RoundedRectangle(cornerRadius: DS.Radius.m, style: .continuous).stroke(palette.paperEdge, lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }

                    Color.clear.frame(height: 90)
                }
                .padding(.horizontal, DS.Space.l)
            }
        }
        .environment(\.palette, palette)
    }

    private func regionName(_ level: LevelDefinition) -> String {
        services.content.region(id: level.worldId)?.name ?? "Open Bay"
    }

    private func regionPalette(_ level: LevelDefinition) -> String {
        services.content.region(id: level.worldId)?.paletteId ?? "dawn"
    }
}
