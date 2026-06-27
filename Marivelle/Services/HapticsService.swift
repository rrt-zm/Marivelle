import Foundation
import UIKit

@MainActor
final class HapticsService {
    var enabled = true

    private let light = UIImpactFeedbackGenerator(style: .light)
    private let soft = UIImpactFeedbackGenerator(style: .soft)
    private let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private let notify = UINotificationFeedbackGenerator()

    func prepare() {
        light.prepare()
        soft.prepare()
    }

    func tap() {
        guard enabled else { return }
        light.impactOccurred(intensity: 0.5)
    }

    func ripple(intensity: Double) {
        guard enabled else { return }
        soft.impactOccurred(intensity: CGFloat(min(max(intensity, 0.2), 1)))
    }

    func splash() {
        guard enabled else { return }
        rigid.impactOccurred(intensity: 0.7)
    }

    func success() {
        guard enabled else { return }
        notify.notificationOccurred(.success)
    }

    func gentle() {
        guard enabled else { return }
        soft.impactOccurred(intensity: 0.35)
    }
}
