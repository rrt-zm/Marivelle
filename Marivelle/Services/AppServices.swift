import Foundation
import Observation

@MainActor
@Observable
final class AppServices {
    let content: ContentLibrary
    let store: ProgressStore
    let audio: AudioService
    let haptics: HapticsService
    let daily: DailyService

    init() {
        let content = ContentLibrary.shared
        let saveService = SaveService()
        self.content = content
        self.store = ProgressStore(service: saveService, content: content)
        self.audio = AudioService()
        self.haptics = HapticsService()
        self.daily = DailyService(content: content)
        syncServicesWithSettings()
    }

    func syncServicesWithSettings() {
        audio.settings = store.settings
        haptics.enabled = store.settings.hapticsEnabled
        audio.refreshAmbience()
    }

    func ambienceForCurrentEquip() -> String {
        store.equipped.ambienceId
    }
}
