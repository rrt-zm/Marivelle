import Foundation

final class WaterField {
    let columnCount: Int
    private(set) var heights: [Double]
    private(set) var velocities: [Double]

    private var barrierBelow: [(index: Int, height: Double)] = []
    private var whirlpools: [(index: Int, span: Int, strength: Double, phase: Double)] = []

    private let pull: Double = 7.0
    private let waveSpeed: Double = 18.0
    private let damping: Double = 0.62
    private let fixedStep: Double = 1.0 / 120.0
    private var accumulator: Double = 0
    private var simulationTime: Double = 0

    private(set) var disturbance: Double = 0

    init(columns: Int, startLevel: Double) {
        columnCount = max(8, columns)
        heights = Array(repeating: startLevel, count: columnCount)
        velocities = Array(repeating: 0, count: columnCount)
    }

    func configureLocks(_ locks: [LockDef]) {
        barrierBelow = locks.map { lock in
            let idx = columnIndex(for: lock.x)
            return (index: idx, height: lock.wallHeight)
        }
    }

    func configureWhirlpools(_ pools: [WhirlpoolDef]) {
        whirlpools = pools.enumerated().map { pair in
            let idx = columnIndex(for: pair.element.x)
            let span = max(1, Int(pair.element.radius * Double(columnCount)))
            return (index: idx, span: span, strength: pair.element.strength, phase: Double(pair.offset) * 1.3)
        }
    }

    func columnIndex(for x: Double) -> Int {
        let clamped = min(max(x, 0), 1)
        return Int((clamped * Double(columnCount - 1)).rounded())
    }

    func height(at x: Double) -> Double {
        let clamped = min(max(x, 0), 1)
        let pos = clamped * Double(columnCount - 1)
        let lower = Int(pos)
        let upper = min(lower + 1, columnCount - 1)
        let t = pos - Double(lower)
        return heights[lower] * (1 - t) + heights[upper] * t
    }

    func velocity(at x: Double) -> Double {
        let clamped = min(max(x, 0), 1)
        let pos = clamped * Double(columnCount - 1)
        let lower = Int(pos)
        let upper = min(lower + 1, columnCount - 1)
        let t = pos - Double(lower)
        return velocities[lower] * (1 - t) + velocities[upper] * t
    }

    func slope(at x: Double) -> Double {
        let idx = columnIndex(for: x)
        let left = max(0, idx - 1)
        let right = min(columnCount - 1, idx + 1)
        return (heights[right] - heights[left]) / 2
    }

    private func barrierBetween(_ a: Int, _ b: Int) -> Bool {
        for wall in barrierBelow {
            let boundary = wall.index
            let crosses = (a < boundary && b >= boundary) || (b < boundary && a >= boundary)
            if crosses {
                let level = min(heights[max(0, min(a, columnCount - 1))], heights[max(0, min(b, columnCount - 1))])
                if level < wall.height { return true }
            }
        }
        return false
    }

    func advance(by delta: Double, target: Double, ceiling: Double) {
        accumulator += min(delta, 0.1)
        let clampedTarget = min(max(target, 0), ceiling)
        while accumulator >= fixedStep {
            integrate(target: clampedTarget, ceiling: ceiling)
            accumulator -= fixedStep
            simulationTime += fixedStep
        }
    }

    private func integrate(target: Double, ceiling: Double) {
        let dt = fixedStep
        var nextVelocities = velocities
        var stepDisturbance: Double = 0
        for i in 0..<columnCount {
            let leftIndex = i - 1
            let rightIndex = i + 1
            let leftHeight = leftIndex >= 0 && !barrierBetween(i, leftIndex) ? heights[leftIndex] : heights[i]
            let rightHeight = rightIndex < columnCount && !barrierBetween(i, rightIndex) ? heights[rightIndex] : heights[i]
            let laplacian = leftHeight - 2 * heights[i] + rightHeight
            var accel = waveSpeed * laplacian
            accel += pull * (target - heights[i])
            var v = velocities[i] + accel * dt
            v *= (1 - damping * dt)
            nextVelocities[i] = v
        }
        for pool in whirlpools {
            let center = pool.index
            for offset in -pool.span...pool.span {
                let idx = center + offset
                guard idx >= 0 && idx < columnCount else { continue }
                let falloff = 1 - abs(Double(offset)) / Double(pool.span + 1)
                let wobble = sin(simulationTime * 6 + pool.phase + Double(offset) * 0.6)
                nextVelocities[idx] += pool.strength * wobble * falloff * dt
            }
        }
        velocities = nextVelocities
        for i in 0..<columnCount {
            heights[i] += velocities[i] * dt
            if heights[i] < 0 { heights[i] = 0; velocities[i] *= -0.2 }
            if heights[i] > 1 { heights[i] = 1; velocities[i] *= -0.2 }
            stepDisturbance += abs(velocities[i])
        }
        disturbance += (stepDisturbance / Double(columnCount)) * dt
    }

    func loadState(heights newHeights: [Double], velocities newVelocities: [Double]) {
        guard newHeights.count == columnCount, newVelocities.count == columnCount else { return }
        heights = newHeights
        velocities = newVelocities
    }

    func nudge(at x: Double, amount: Double) {
        let idx = columnIndex(for: x)
        velocities[idx] += amount
    }

    func averageLevel() -> Double {
        heights.reduce(0, +) / Double(columnCount)
    }

    func instantaneousAgitation() -> Double {
        velocities.reduce(0) { $0 + abs($1) } / Double(columnCount)
    }
}
