import SwiftUI

struct ResultView: View {
    let result: ClearResult
    let mode: PlayMode
    let palette: Palette
    var onRetry: () -> Void
    var onNext: () -> Void
    var onMap: () -> Void

    @State private var appeared = false

    var body: some View {
        ZStack {
            palette.ink.opacity(0.35).ignoresSafeArea()
                .onTapGesture { }

            PaperPanel {
                VStack(spacing: DS.Space.l) {
                    Text(headline)
                        .font(DS.display(26, weight: .bold))
                        .foregroundStyle(palette.ink)

                    StarRow(earned: result.stars.count, total: 3, size: 34, spacing: 10)
                        .scaleEffect(appeared ? 1 : 0.6)
                        .animation(DS.calmSpring.delay(0.1), value: appeared)

                    VStack(spacing: DS.Space.s) {
                        ForEach(result.level.starGoals, id: \.kind) { goal in
                            HStack {
                                Image(systemName: result.stars.contains(goal.kind) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(result.stars.contains(goal.kind) ? palette.goal : palette.ink.opacity(0.3))
                                Text(goal.kind.label)
                                    .font(DS.text(14))
                                    .foregroundStyle(palette.ink.opacity(0.8))
                                Spacer()
                            }
                        }
                    }

                    HStack(spacing: DS.Space.l) {
                        statTile(title: "Time", value: String(format: "%.1fs", result.time), symbol: "clock")
                        if result.coinsEarned {
                            statTile(title: "Drops", value: "+\(result.coins)", symbol: "drop.fill")
                        }
                        if mode != .zen {
                            statTile(title: "Capsizes", value: "\(result.capsizes)", symbol: "sailboat")
                        }
                    }

                    VStack(spacing: DS.Space.s) {
                        if mode == .campaign {
                            Button(action: onNext) {
                                Text("Next Bay")
                            }
                            .buttonStyle(SoftButtonStyle(palette: palette, tint: palette.goal))
                        }
                        HStack(spacing: DS.Space.s) {
                            Button(action: onRetry) { Text("Again") }
                                .buttonStyle(SoftButtonStyle(palette: palette, prominent: false))
                            Button(action: onMap) { Text(mode == .campaign ? "Coast" : "Done") }
                                .buttonStyle(SoftButtonStyle(palette: palette, prominent: false))
                        }
                    }
                }
            }
            .frame(maxWidth: 360)
            .padding(DS.Space.xl)
            .scaleEffect(appeared ? 1 : 0.92)
            .opacity(appeared ? 1 : 0)
        }
        .environment(\.palette, palette)
        .onAppear { withAnimation(DS.calmSpring) { appeared = true } }
    }

    private var headline: String {
        switch mode {
        case .campaign: return result.firstClear ? "Bay Cleared" : "Cleared Again"
        case .daily: return "Daily Done"
        case .zen: return "All Calm"
        }
    }

    private func statTile(title: String, value: String, symbol: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: symbol)
                .font(.system(size: 15))
                .foregroundStyle(palette.calm)
            Text(value)
                .font(DS.numeric(16, weight: .bold))
                .foregroundStyle(palette.ink)
            Text(title)
                .font(DS.text(11))
                .foregroundStyle(palette.ink.opacity(0.55))
        }
        .frame(minWidth: 64)
    }
}
