import AppKit

nonisolated enum HandSide { case palm, back }

nonisolated final class GestureMachine {
    private enum State {
        case idle, armed(Date), holding(Date), fired
        case controls(drag: Drag?, lastSeen: Date)
    }
    private var state = State.idle
    private var backFrames = 0
    private var lastSkip = Date.distantPast

    private enum Axis { case undecided, horizontal, vertical, done }
    private struct Drag { var x, y: CGFloat; var volume: Float; var axis = Axis.undecided }

    private func follow(_ point: CGPoint, _ drag: inout Drag) {
        let dx = (point.x - drag.x) * 16 / 9, dy = point.y - drag.y
        switch drag.axis {
        case .undecided:
            // Both axes use the same threshold and need a clear dominant direction,
            // so slightly diagonal swipes no longer get captured as volume drags.
            guard hypot(dx, dy) > 0.05 else { break }
            if abs(dx) > abs(dy) * 1.5 {
                print("[Gesture] axis locked: horizontal (dx: \(dx))")
                drag.axis = .horizontal
            } else if abs(dy) > abs(dx) * 1.5 {
                print("[Gesture] axis locked: vertical (dy: \(dy))")
                drag.axis = .vertical
                drag.y = point.y  // avoids a volume jump
            }
        case .horizontal:
            guard abs(dx) > 0.12 else { break }
            drag.axis = .done
            // Ignore the return stroke / re-pinch right after a skip
            guard Date.now.timeIntervalSince(lastSkip) > 0.8 else { break }
            lastSkip = .now
            let next = dx < 0  // camera isn't mirrored: your right is its left
            print("[Gesture] horizontal swipe -> \(next ? "next" : "previous") (dx: \(dx))")
            MediaKey.press(next ? .next : .previous)
            publish(visible: true, symbol: next ? "forward.fill" : "backward.fill")
        case .vertical:
            SystemVolume.level = drag.volume + Float(dy) * 2.5
            print("[Gesture] volume -> \(SystemVolume.level)")
            publish(visible: true)
        case .done:
            break
        }
    }

    func update(side: HandSide?, pinching: Bool, point: CGPoint?) {
        let now = Date.now
        backFrames = side == .back ? backFrames + 1 : 0

        switch state {
        case .idle:
            if side == .palm && !pinching {
                print("[Gesture] idle -> armed (palm)")
                state = .armed(now)
            }
        case .armed(let lastSeen):
            if pinching {
                print("[Gesture] armed -> holding (pinch)")
                state = .holding(now)
            }
            else if backFrames >= 3 {
                print("[Gesture] armed -> controls (back of hand)")
                state = .controls(drag: nil, lastSeen: now)
                publish(visible: true)
            }
            else if side == .palm { state = .armed(now) }
            else if now.timeIntervalSince(lastSeen) > 1 {
                print("[Gesture] armed -> idle (timeout)")
                state = .idle
            }
        case .holding(let start):
            if !pinching {
                print("[Gesture] holding -> idle (pinch released)")
                state = .idle
            }
            else if now.timeIntervalSince(start) > 0.6 {
                print("[Gesture] holding -> fired (opening Siri)")
                state = .fired
                Task { @MainActor in
                    NSWorkspace.shared.open(URL(filePath: "/System/Applications/Siri.app"))
                }
            }
        case .fired:
            if !pinching {
                print("[Gesture] fired -> idle (pinch released)")
                state = .idle
            }
        case .controls(var drag, var lastSeen):
            if let point {
                lastSeen = now
                if pinching {
                    if drag == nil { print("[Gesture] controls: drag started at \(point)") }
                    var d = drag ?? Drag(x: point.x, y: point.y, volume: SystemVolume.level)
                    follow(point, &d)
                    drag = d
                } else {
                    if drag != nil { print("[Gesture] controls: drag ended") }
                    drag = nil
                }
            }
            if now.timeIntervalSince(lastSeen) > 1.5 {
                print("[Gesture] controls -> idle (hand lost)")
                state = .idle
                publish(visible: false)
            } else {
                state = .controls(drag: drag, lastSeen: lastSeen)
            }
        }
    }

    private func publish(visible: Bool, symbol: String = "speaker.wave.2.fill") {
        let volume = SystemVolume.level
        Task { @MainActor in
            ControlModel.shared.symbol = symbol
            ControlModel.shared.volume = volume
            ControlModel.shared.visible = visible
        }
    }
}
