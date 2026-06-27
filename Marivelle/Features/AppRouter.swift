import SwiftUI
import Observation

enum AppTab: String, CaseIterable, Identifiable {
    case coast
    case zen
    case daily
    case journal
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .coast: return "Coast"
        case .zen: return "Zen"
        case .daily: return "Daily"
        case .journal: return "Journal"
        case .settings: return "Settings"
        }
    }

    var symbol: String {
        switch self {
        case .coast: return "map"
        case .zen: return "wind"
        case .daily: return "sun.max"
        case .journal: return "book"
        case .settings: return "gearshape"
        }
    }
}

enum PlayMode {
    case campaign
    case zen
    case daily
}

struct ActiveBay: Identifiable {
    let id = UUID()
    var level: LevelDefinition
    var mode: PlayMode
    var resumeSnapshot: BaySnapshot?
}

@MainActor
@Observable
final class AppRouter {
    var tab: AppTab = .coast
    var activeBay: ActiveBay?
    var showOnboarding: Bool = false

    func openLevel(_ level: LevelDefinition, mode: PlayMode, resume: BaySnapshot? = nil) {
        activeBay = ActiveBay(level: level, mode: mode, resumeSnapshot: resume)
    }

    func closeLevel() {
        activeBay = nil
    }

    func go(to tab: AppTab) {
        self.tab = tab
    }
}
