import SwiftUI

struct SettingsView: View {
    @Environment(AppServices.self) private var services
    @Environment(AppRouter.self) private var router

    @State private var showResetConfirm = false
    @State private var showPrivacy = false

    private var palette: Palette { Palettes.byId(services.store.equipped.paletteId) }

    var body: some View {
        ZStack {
            WatercolorBackground(palette: palette, showGulls: false)
            ScrollView {
                VStack(alignment: .leading, spacing: DS.Space.l) {
                    SectionHeader(title: "Settings", subtitle: "Tune the calm to your liking")
                        .padding(.top, DS.Space.l)

                    PaperPanel {
                        VStack(spacing: DS.Space.s) {
                            toggleRow("Water Sounds", symbol: "speaker.wave.2.fill", isOn: binding(\.soundEnabled))
                            divider
                            toggleRow("Ambience", symbol: "bird.fill", isOn: binding(\.ambienceEnabled))
                            divider
                            toggleRow("Gentle Music", symbol: "music.note", isOn: binding(\.musicEnabled))
                            divider
                            toggleRow("Haptics", symbol: "hand.tap.fill", isOn: binding(\.hapticsEnabled))
                            divider
                            toggleRow("Reduced Motion", symbol: "wind", isOn: binding(\.reducedMotion))
                        }
                    }

                    PaperPanel {
                        VStack(alignment: .leading, spacing: DS.Space.m) {
                            Text("Theme")
                                .font(DS.text(15, weight: .semibold))
                                .foregroundStyle(palette.ink)
                            HStack(spacing: DS.Space.s) {
                                ForEach(ThemePreference.allCases, id: \.self) { theme in
                                    Button {
                                        services.store.updateSettings { $0.theme = theme }
                                        services.haptics.tap()
                                    } label: {
                                        Text(theme.label)
                                            .font(DS.text(14, weight: .semibold))
                                            .foregroundStyle(services.store.settings.theme == theme ? .white : palette.ink.opacity(0.7))
                                            .padding(.vertical, DS.Space.s)
                                            .frame(maxWidth: .infinity)
                                            .background(Capsule().fill(services.store.settings.theme == theme ? palette.accent : palette.paper.opacity(0.6)))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    PaperPanel {
                        VStack(spacing: DS.Space.s) {
                            actionRow("Replay Tutorial", symbol: "book.fill") {
                                services.store.resetOnboarding()
                                router.showOnboarding = true
                            }
                            divider
                            actionRow("Privacy Policy", symbol: "hand.raised.fill") {
                                showPrivacy = true
                            }
                            divider
                            actionRow("Reset All Progress", symbol: "trash.fill", destructive: true) {
                                showResetConfirm = true
                            }
                        }
                    }

                    PaperPanel {
                        VStack(alignment: .leading, spacing: DS.Space.s) {
                            Text("About")
                                .font(DS.text(15, weight: .semibold))
                                .foregroundStyle(palette.ink)
                            Text("Marivelle is a meditative tide puzzle. Rest a finger on the bay and let the water carry boats home, turn old mills, and lift the stranded gently off the rocks.")
                                .font(DS.text(13))
                                .foregroundStyle(palette.ink.opacity(0.65))
                            Text("Made to think and unwind.")
                                .font(DS.text(12))
                                .foregroundStyle(palette.ink.opacity(0.45))
                        }
                    }

                    Color.clear.frame(height: 90)
                }
                .padding(.horizontal, DS.Space.l)
            }
        }
        .environment(\.palette, palette)
        .sheet(isPresented: $showPrivacy) {
            PrivacyPolicyView()
        }
        .alert("Reset all progress?", isPresented: $showResetConfirm) {
            Button("Cancel", role: .cancel) {}
            Button("Reset", role: .destructive) {
                services.store.resetAllProgress()
                services.haptics.success()
            }
        } message: {
            Text("This clears every bay, star, drop, and unlock. Your settings stay. This cannot be undone.")
        }
    }

    private var divider: some View {
        Rectangle().fill(palette.paperEdge.opacity(0.5)).frame(height: 1)
    }

    private func binding(_ keyPath: WritableKeyPath<GameSettings, Bool>) -> Binding<Bool> {
        Binding(
            get: { services.store.settings[keyPath: keyPath] },
            set: { newValue in
                services.store.updateSettings { $0[keyPath: keyPath] = newValue }
                services.syncServicesWithSettings()
                services.haptics.tap()
            }
        )
    }

    private func toggleRow(_ title: String, symbol: String, isOn: Binding<Bool>) -> some View {
        HStack {
            Image(systemName: symbol).foregroundStyle(palette.calm).frame(width: 26)
            Text(title).font(DS.text(15)).foregroundStyle(palette.ink)
            Spacer()
            Toggle("", isOn: isOn).labelsHidden().tint(palette.accent)
        }
        .padding(.vertical, 4)
    }

    private func actionRow(_ title: String, symbol: String, destructive: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Image(systemName: symbol).foregroundStyle(destructive ? palette.hazard : palette.calm).frame(width: 26)
                Text(title).font(DS.text(15)).foregroundStyle(destructive ? palette.hazard : palette.ink)
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(palette.ink.opacity(0.3))
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }
}
