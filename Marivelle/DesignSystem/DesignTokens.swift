import SwiftUI

enum DS {
    enum Space {
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let m: CGFloat = 14
        static let l: CGFloat = 22
        static let xl: CGFloat = 34
        static let xxl: CGFloat = 52
    }

    enum Radius {
        static let s: CGFloat = 10
        static let m: CGFloat = 18
        static let l: CGFloat = 28
        static let pill: CGFloat = 999
    }

    enum Duration {
        static let quick: Double = 0.22
        static let gentle: Double = 0.5
        static let slow: Double = 0.9
        static let drift: Double = 6.0
    }

    static func display(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    static func text(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    static func numeric(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    static var calmSpring: Animation { .interpolatingSpring(stiffness: 90, damping: 16) }
    static var softEase: Animation { .easeInOut(duration: Duration.gentle) }
}

private struct PaletteKey: EnvironmentKey {
    static let defaultValue: Palette = Palettes.dawn
}

private struct ReducedMotionKey: EnvironmentKey {
    static let defaultValue: Bool = false
}

extension EnvironmentValues {
    var palette: Palette {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }

    var calmReducedMotion: Bool {
        get { self[ReducedMotionKey.self] }
        set { self[ReducedMotionKey.self] = newValue }
    }
}
