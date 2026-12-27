import UIKit

final class HapticsManager {
    static let shared = HapticsManager()

    var isEnabled: Bool = true

    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)
    private let selectionFeedback = UISelectionFeedbackGenerator()
    private let notificationFeedback = UINotificationFeedbackGenerator()

    private init() {
        prepare()
    }

    func prepare() {
        lightImpact.prepare()
        mediumImpact.prepare()
        heavyImpact.prepare()
        selectionFeedback.prepare()
        notificationFeedback.prepare()
    }

    func light() {
        guard isEnabled else { return }
        lightImpact.impactOccurred(intensity: 0.75)
    }

    func medium() {
        guard isEnabled else { return }
        mediumImpact.impactOccurred()
    }

    func heavy() {
        guard isEnabled else { return }
        heavyImpact.impactOccurred()
    }

    func selection() {
        guard isEnabled else { return }
        selectionFeedback.selectionChanged()
    }

    func success() {
        guard isEnabled else { return }
        notificationFeedback.notificationOccurred(.success)
    }

    func warning() {
        guard isEnabled else { return }
        notificationFeedback.notificationOccurred(.warning)
    }

    func error() {
        guard isEnabled else { return }
        notificationFeedback.notificationOccurred(.error)
    }
}
