import SwiftUI

struct CoastMapView: View {
    @Environment(AppServices.self) private var services
    @Environment(AppRouter.self) private var router

    private var menuPalette: Palette {
        Palettes.byId(services.store.equipped.paletteId)
    }

    var body: some View {
        ZStack {
            WatercolorBackground(palette: menuPalette)
            ScrollView {
                VStack(spacing: DS.Space.l) {
                    header
                    resumeBanner
                    ForEach(services.content.regions) { region in
                        RegionCard(region: region)
                    }
                    Color.clear.frame(height: 90)
                }
                .padding(.horizontal, DS.Space.l)
                .padding(.top, DS.Space.l)
            }
        }
        .environment(\.palette, menuPalette)
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Marivelle")
                    .font(DS.display(34, weight: .bold))
                    .foregroundStyle(menuPalette.ink)
                Text("Tides along a quiet coast")
                    .font(DS.text(14))
                    .foregroundStyle(menuPalette.ink.opacity(0.6))
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 6) {
                CurrencyBadge(amount: services.store.currency)
                HStack(spacing: 4) {
                    Image(systemName: "star.fill").foregroundStyle(menuPalette.accent).font(.system(size: 12))
                    Text("\(services.store.totalStars)")
                        .font(DS.numeric(15, weight: .bold))
                        .foregroundStyle(menuPalette.ink)
                }
            }
        }
    }

    @ViewBuilder private var resumeBanner: some View {
        if let snapshot = services.store.inProgress, let level = services.content.level(id: snapshot.levelId) {
            Button {
                router.openLevel(level, mode: .campaign, resume: snapshot)
            } label: {
                HStack {
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 24))
                        .foregroundStyle(menuPalette.accent)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Resume \(level.title)")
                            .font(DS.text(15, weight: .semibold))
                            .foregroundStyle(menuPalette.ink)
                        Text("Bay \(level.index) is still in motion")
                            .font(DS.text(12))
                            .foregroundStyle(menuPalette.ink.opacity(0.6))
                    }
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(menuPalette.ink.opacity(0.4))
                }
                .padding(DS.Space.m)
                .background(RoundedRectangle(cornerRadius: DS.Radius.m, style: .continuous).fill(menuPalette.paper.opacity(0.8)))
                .overlay(RoundedRectangle(cornerRadius: DS.Radius.m, style: .continuous).stroke(menuPalette.accent.opacity(0.5), lineWidth: 1.2))
            }
            .buttonStyle(.plain)
        }
    }
}

struct RegionCard: View {
    @Environment(AppServices.self) private var services
    @Environment(AppRouter.self) private var router
    let region: CoastRegion

    private var palette: Palette { Palettes.byId(services.store.equipped.paletteId) }
    private var regionPalette: Palette { Palettes.byId(region.paletteId) }

    var body: some View {
        let unlocked = services.store.isRegionUnlocked(region)
        let levels = services.content.levelsByRegion[region.id] ?? []
        PaperPanel(padding: DS.Space.m) {
            VStack(alignment: .leading, spacing: DS.Space.m) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(region.name)
                            .font(DS.display(20, weight: .bold))
                            .foregroundStyle(palette.ink)
                        Text(region.subtitle)
                            .font(DS.text(12))
                            .foregroundStyle(palette.ink.opacity(0.6))
                    }
                    Spacer()
                    if unlocked {
                        HStack(spacing: 4) {
                            Image(systemName: "star.fill").font(.system(size: 11)).foregroundStyle(palette.accent)
                            Text("\(services.store.regionStars(region.id))/\(services.store.regionMaxStars(region.id))")
                                .font(DS.numeric(13, weight: .semibold))
                                .foregroundStyle(palette.ink.opacity(0.7))
                        }
                    } else {
                        Image(systemName: "lock.fill").foregroundStyle(palette.ink.opacity(0.4))
                    }
                }
                TagChip(text: region.featured.title, systemName: "sparkles", tint: regionPalette.seaDeep)

                if unlocked {
                    RegionPath(region: region, levels: levels)
                } else {
                    HStack {
                        Image(systemName: "lock.fill").foregroundStyle(palette.ink.opacity(0.4))
                        Text("Clear the previous coast to open this region.")
                            .font(DS.text(13))
                            .foregroundStyle(palette.ink.opacity(0.6))
                    }
                    .padding(.vertical, DS.Space.m)
                }
            }
        }
    }
}

struct RegionPath: View {
    @Environment(AppServices.self) private var services
    @Environment(AppRouter.self) private var router
    let region: CoastRegion
    let levels: [LevelDefinition]

    private var palette: Palette { Palettes.byId(services.store.equipped.paletteId) }

    var body: some View {
        GeometryReader { geo in
            let positions = nodePositions(in: geo.size)
            ZStack {
                Path { path in
                    for (index, point) in positions.enumerated() {
                        if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
                    }
                }
                .stroke(palette.calm.opacity(0.5), style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [2, 7]))

                ForEach(Array(levels.enumerated()), id: \.element.id) { index, level in
                    BayNode(level: level)
                        .position(positions[index])
                }
            }
        }
        .frame(height: rows() * 88)
    }

    private func rows() -> CGFloat {
        CGFloat((levels.count + 2) / 3)
    }

    private func nodePositions(in size: CGSize) -> [CGPoint] {
        let perRow = 3
        let rowHeight = size.height / max(1, rows())
        return levels.enumerated().map { index, _ in
            let row = index / perRow
            let col = index % perRow
            let serpentineCol = row % 2 == 0 ? col : (perRow - 1 - col)
            let x = size.width * (CGFloat(serpentineCol) + 0.5) / CGFloat(perRow)
            let y = rowHeight * (CGFloat(row) + 0.5)
            return CGPoint(x: x, y: y)
        }
    }
}

struct BayNode: View {
    @Environment(AppServices.self) private var services
    @Environment(AppRouter.self) private var router
    let level: LevelDefinition

    private var palette: Palette { Palettes.byId(services.store.equipped.paletteId) }

    var body: some View {
        let unlocked = services.store.isLevelUnlocked(level.id)
        let cleared = services.store.isLevelCleared(level.id)
        let stars = services.store.stars(for: level.id)
        Button {
            if unlocked { router.openLevel(level, mode: .campaign) }
        } label: {
            VStack(spacing: 3) {
                ZStack {
                    Circle()
                        .fill(cleared ? palette.goal.opacity(0.9) : (unlocked ? palette.paper : palette.ink.opacity(0.12)))
                        .frame(width: 48, height: 48)
                    Circle()
                        .stroke(unlocked ? palette.accent.opacity(0.6) : palette.ink.opacity(0.2), lineWidth: 1.5)
                        .frame(width: 48, height: 48)
                    if unlocked {
                        Text("\(level.index)")
                            .font(DS.numeric(18, weight: .bold))
                            .foregroundStyle(cleared ? Color.white : palette.ink)
                    } else {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(palette.ink.opacity(0.4))
                    }
                }
                StarRow(earned: stars, total: 3, size: 9, spacing: 2)
            }
        }
        .buttonStyle(.plain)
        .disabled(!unlocked)
    }
}
