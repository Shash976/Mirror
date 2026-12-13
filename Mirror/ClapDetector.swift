import Foundation

/// Detects a clap from two tracked hands: palms that were apart come together quickly.
/// Distances are measured in "palm lengths" (wrist -> middle knuckle) so it works at any distance from the camera.
nonisolated final class ClapDetector {
    struct Palm { var center: CGPoint; var size: Double }

    private var samples: [(time: Date, gap: Double)] = []
    private var cooldownUntil = Date.distantPast

    func update(palms: [Palm]) {
        let now = Date.now
        samples.removeAll { now.timeIntervalSince($0.time) > 0.6 }

        if palms.count == 2 {
            let a = palms[0], b = palms[1]
            let gap = hypot(a.center.x - b.center.x, a.center.y - b.center.y) / ((a.size + b.size) / 2)
            samples.append((now, gap))
            if gap < 1.0 && wereApart { fire() }
        } else if let last = samples.last, now.timeIntervalSince(last.time) < 0.2,
                  last.gap < 1.8, wereApart {
            // Vision often loses a hand at the moment of contact, when the palms overlap
            fire()
        }
    }

    /// Hands were clearly separated within the last 0.6 s
    private var wereApart: Bool { samples.contains { $0.gap > 2.0 } }

    private func fire() {
        samples.removeAll()
        guard Date.now > cooldownUntil else { return }
        cooldownUntil = Date.now.addingTimeInterval(1)
        print("[Clap] clap -> play/pause")
        MediaKey.press(.playPause)
        Task { @MainActor in ControlModel.shared.flash("playpause.fill") }
    }
}
