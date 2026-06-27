import SwiftUI

struct RootView: View {
    @State private var services = AppServices()
    @State private var router = AppRouter()
    @State private var toast: AchievementDef?
    @Environment(\.scenePhase) private var scenePhase

    private var palette: Palette { Palettes.byId(services.store.equipped.paletteId) }

    var body: some View {
        ZStack(alignment: .bottom) {
            currentTab
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            CustomTabBar(selected: router.tab, palette: palette) { tab in
                router.go(to: tab)
                services.haptics.tap()
            }
            .padding(.horizontal, DS.Space.l)
            .padding(.bottom, DS.Space.s)

            if let toast {
                AchievementToast(achievement: toast, palette: palette)
                    .padding(.top, 60)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .environment(services)
        .environment(router)
        .environment(\.palette, palette)
        .environment(\.calmReducedMotion, services.store.settings.reducedMotion)
        .preferredColorScheme(colorScheme)
        .fullScreenCover(item: Binding(get: { router.activeBay }, set: { router.activeBay = $0 })) { active in
            BayView(active: active, services: services)
                .environment(services)
                .environment(router)
        }
        .fullScreenCover(isPresented: Binding(get: { router.showOnboarding }, set: { router.showOnboarding = $0 })) {
            OnboardingView {
                services.store.completeOnboarding()
                router.showOnboarding = false
            }
            .environment(services)
        }
        .task {
            services.haptics.prepare()
            if !services.store.onboardingComplete {
                router.showOnboarding = true
            }
            services.audio.startAmbience(services.store.equipped.ambienceId)
        }
        .onChange(of: services.store.pendingAchievements.count) { _, _ in
            presentNextToast()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                services.syncServicesWithSettings()
            }
        }
    }

    private var colorScheme: ColorScheme? {
        switch services.store.settings.theme {
        case .system: return nil
        case .day: return .light
        case .night: return .dark
        }
    }

    @ViewBuilder private var currentTab: some View {
        switch router.tab {
        case .coast: CoastMapView()
        case .zen: ZenView()
        case .daily: DailyView()
        case .journal: JournalView()
        case .settings: SettingsView()
        }
    }

    private func presentNextToast() {
        guard toast == nil, let next = services.store.drainPendingAchievement() else { return }
        withAnimation(DS.calmSpring) { toast = next }
        services.haptics.success()
        Task {
            try? await Task.sleep(nanoseconds: 2_600_000_000)
            withAnimation(DS.softEase) { toast = nil }
            try? await Task.sleep(nanoseconds: 400_000_000)
            presentNextToast()
        }
    }
}

struct CustomTabBar: View {
    let selected: AppTab
    let palette: Palette
    var onSelect: (AppTab) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                Button {
                    onSelect(tab)
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: selected == tab ? "\(tab.symbol).fill" : tab.symbol)
                            .font(.system(size: 18, weight: .semibold))
                            .symbolRenderingMode(.hierarchical)
                        Text(tab.title)
                            .font(DS.text(10, weight: .medium))
                    }
                    .foregroundStyle(selected == tab ? palette.accent : palette.ink.opacity(0.5))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, DS.Space.s)
                    .background(
                        Group {
                            if selected == tab {
                                RoundedRectangle(cornerRadius: DS.Radius.m, style: .continuous)
                                    .fill(palette.accent.opacity(0.14))
                            }
                        }
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, DS.Space.s)
        .padding(.vertical, DS.Space.xs)
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.l, style: .continuous)
                .fill(palette.paper.opacity(0.92))
                .shadow(color: palette.ink.opacity(0.15), radius: 14, x: 0, y: 6)
        )
        .overlay(
            RoundedRectangle(cornerRadius: DS.Radius.l, style: .continuous)
                .stroke(palette.paperEdge, lineWidth: 1)
        )
    }
}

struct AchievementToast: View {
    let achievement: AchievementDef
    let palette: Palette

    var body: some View {
        HStack(spacing: DS.Space.m) {
            ZStack {
                Circle().fill(palette.accent.opacity(0.9)).frame(width: 40, height: 40)
                Image(systemName: achievement.iconSymbol).foregroundStyle(.white)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text("Badge Earned")
                    .font(DS.text(11, weight: .semibold))
                    .foregroundStyle(palette.accent)
                Text(achievement.title)
                    .font(DS.text(15, weight: .bold))
                    .foregroundStyle(palette.ink)
            }
            Spacer()
        }
        .padding(DS.Space.m)
        .background(RoundedRectangle(cornerRadius: DS.Radius.m, style: .continuous).fill(palette.paper))
        .overlay(RoundedRectangle(cornerRadius: DS.Radius.m, style: .continuous).stroke(palette.paperEdge, lineWidth: 1))
        .shadow(color: palette.ink.opacity(0.2), radius: 12, x: 0, y: 6)
        .padding(.horizontal, DS.Space.l)
    }
}
