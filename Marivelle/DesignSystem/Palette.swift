import SwiftUI

extension Color {
    init(hex: UInt32) {
        let r = Double((hex >> 16) & 0xFF) / 255
        let g = Double((hex >> 8) & 0xFF) / 255
        let b = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1)
    }
}

struct Palette: Equatable {
    let id: String
    let name: String
    let skyTop: Color
    let skyBottom: Color
    let seaTop: Color
    let seaBottom: Color
    let seaDeep: Color
    let foam: Color
    let sand: Color
    let rock: Color
    let ink: Color
    let paper: Color
    let paperEdge: Color
    let accent: Color
    let goal: Color
    let hazard: Color
    let calm: Color
    let isNight: Bool

    var skyGradient: LinearGradient {
        LinearGradient(colors: [skyTop, skyBottom], startPoint: .top, endPoint: .bottom)
    }

    var seaGradient: LinearGradient {
        LinearGradient(colors: [seaTop, seaBottom, seaDeep], startPoint: .top, endPoint: .bottom)
    }
}

enum Palettes {
    static let dawn = Palette(
        id: "dawn", name: "Harbor Dawn",
        skyTop: Color(hex: 0xF6E3D0), skyBottom: Color(hex: 0xFBEFE0),
        seaTop: Color(hex: 0x9FC6D4), seaBottom: Color(hex: 0x6FA6BE), seaDeep: Color(hex: 0x4E89A3),
        foam: Color(hex: 0xFBF7EF), sand: Color(hex: 0xEAD6B8), rock: Color(hex: 0x9A8C7A),
        ink: Color(hex: 0x3C4A52), paper: Color(hex: 0xFBF4E8), paperEdge: Color(hex: 0xE6D6BE),
        accent: Color(hex: 0xE39A6B), goal: Color(hex: 0x6FA98C), hazard: Color(hex: 0xC9776A), calm: Color(hex: 0x7FB0C4),
        isNight: false)

    static let morning = Palette(
        id: "morning", name: "Cove Morning",
        skyTop: Color(hex: 0xE8F1E6), skyBottom: Color(hex: 0xF4F7EC),
        seaTop: Color(hex: 0x96C3C0), seaBottom: Color(hex: 0x5F9E9C), seaDeep: Color(hex: 0x437C7C),
        foam: Color(hex: 0xF7FBF3), sand: Color(hex: 0xE4D4AE), rock: Color(hex: 0x90897A),
        ink: Color(hex: 0x37463F), paper: Color(hex: 0xF7F6E9), paperEdge: Color(hex: 0xDDD7BC),
        accent: Color(hex: 0xD8A04A), goal: Color(hex: 0x6BA882), hazard: Color(hex: 0xC07B5E), calm: Color(hex: 0x79B4AE),
        isNight: false)

    static let meadow = Palette(
        id: "meadow", name: "Sea Meadow",
        skyTop: Color(hex: 0xDFEFD8), skyBottom: Color(hex: 0xEEF6E2),
        seaTop: Color(hex: 0x8FC2A8), seaBottom: Color(hex: 0x5C9E84), seaDeep: Color(hex: 0x3F7C68),
        foam: Color(hex: 0xF5FBEE), sand: Color(hex: 0xDED2A6), rock: Color(hex: 0x877F6C),
        ink: Color(hex: 0x32443A), paper: Color(hex: 0xF4F5E6), paperEdge: Color(hex: 0xD7D6B4),
        accent: Color(hex: 0xCF9A57), goal: Color(hex: 0x5FA579), hazard: Color(hex: 0xBC7A5C), calm: Color(hex: 0x77B59A),
        isNight: false)

    static let noon = Palette(
        id: "noon", name: "Reefline Noon",
        skyTop: Color(hex: 0xCDE7EE), skyBottom: Color(hex: 0xE6F4F2),
        seaTop: Color(hex: 0x73B6CC), seaBottom: Color(hex: 0x4892B0), seaDeep: Color(hex: 0x2F6E8E),
        foam: Color(hex: 0xF3FAFB), sand: Color(hex: 0xE0CFA4), rock: Color(hex: 0x7E8A8C),
        ink: Color(hex: 0x2C4350), paper: Color(hex: 0xF2F4ED), paperEdge: Color(hex: 0xCFD8C9),
        accent: Color(hex: 0xE2904F), goal: Color(hex: 0x5BA388), hazard: Color(hex: 0xCC6F60), calm: Color(hex: 0x6FB1C9),
        isNight: false)

    static let dusk = Palette(
        id: "dusk", name: "Slow Dusk",
        skyTop: Color(hex: 0xE7CFE0), skyBottom: Color(hex: 0xF3DDD0),
        seaTop: Color(hex: 0x8E9FC6), seaBottom: Color(hex: 0x66749E), seaDeep: Color(hex: 0x4A5278),
        foam: Color(hex: 0xF6EFF2), sand: Color(hex: 0xD9C4AE), rock: Color(hex: 0x847C84),
        ink: Color(hex: 0x3A3550), paper: Color(hex: 0xF4ECEA), paperEdge: Color(hex: 0xDBC9CC),
        accent: Color(hex: 0xDB8A6B), goal: Color(hex: 0x7AA890), hazard: Color(hex: 0xC56F78), calm: Color(hex: 0x8C9DC6),
        isNight: false)

    static let storm = Palette(
        id: "storm", name: "Whirl Bay",
        skyTop: Color(hex: 0xCBD3D6), skyBottom: Color(hex: 0xDDE4E2),
        seaTop: Color(hex: 0x6E94A0), seaBottom: Color(hex: 0x4A7180), seaDeep: Color(hex: 0x33545F),
        foam: Color(hex: 0xEFF4F3), sand: Color(hex: 0xC9BFA4), rock: Color(hex: 0x71777A),
        ink: Color(hex: 0x2B3940), paper: Color(hex: 0xEDF0EC), paperEdge: Color(hex: 0xC7CFC8),
        accent: Color(hex: 0xD89055), goal: Color(hex: 0x5AA189), hazard: Color(hex: 0xC76C5E), calm: Color(hex: 0x6FA0AE),
        isNight: false)

    static let night = Palette(
        id: "night", name: "Moonlit Ink",
        skyTop: Color(hex: 0x1F2A40), skyBottom: Color(hex: 0x33405C),
        seaTop: Color(hex: 0x35506E), seaBottom: Color(hex: 0x223A55), seaDeep: Color(hex: 0x152840),
        foam: Color(hex: 0xC9D8E4), sand: Color(hex: 0x6E6A66), rock: Color(hex: 0x4A4E58),
        ink: Color(hex: 0xD7E1EC), paper: Color(hex: 0x2A3650), paperEdge: Color(hex: 0x3E4C6A),
        accent: Color(hex: 0xE0B070), goal: Color(hex: 0x7FBFA6), hazard: Color(hex: 0xD98A7E), calm: Color(hex: 0x88AFD0),
        isNight: true)

    static let aurora = Palette(
        id: "aurora", name: "Northern Aurora",
        skyTop: Color(hex: 0x182A38), skyBottom: Color(hex: 0x244A4A),
        seaTop: Color(hex: 0x2E5A60), seaBottom: Color(hex: 0x1E4248), seaDeep: Color(hex: 0x122E33),
        foam: Color(hex: 0xCDEAE0), sand: Color(hex: 0x5F6661), rock: Color(hex: 0x424A4C),
        ink: Color(hex: 0xD6ECE4), paper: Color(hex: 0x223A3C), paperEdge: Color(hex: 0x335052),
        accent: Color(hex: 0x8FE0C0), goal: Color(hex: 0x8FE0C0), hazard: Color(hex: 0xE0907E), calm: Color(hex: 0x8FC6E0),
        isNight: true)

    static let all: [Palette] = [dawn, morning, meadow, noon, dusk, storm, night, aurora]

    static func byId(_ id: String) -> Palette {
        all.first { $0.id == id } ?? dawn
    }
}
