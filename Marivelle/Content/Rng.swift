import Foundation

struct Rng {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed &* 2862933555777941757 &+ 3037000493
        if state == 0 { state = 0x9E3779B97F4A7C15 }
    }

    mutating func next() -> Double {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        let bits = state >> 11
        return Double(bits) / Double(1 << 53)
    }

    mutating func range(_ lo: Double, _ hi: Double) -> Double {
        lo + (hi - lo) * next()
    }

    mutating func int(_ lo: Int, _ hi: Int) -> Int {
        guard hi > lo else { return lo }
        return lo + Int(next() * Double(hi - lo + 1))
    }

    mutating func chance(_ p: Double) -> Bool {
        next() < p
    }
}
