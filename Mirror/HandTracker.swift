import Vision

nonisolated final class HandTracker {
    private typealias Joint = VNHumanHandPoseObservation.JointName
    private let request = VNDetectHumanHandPoseRequest()
    private let gestures = GestureMachine()
    private let claps = ClapDetector()
    private var pinching = false
    private var smooth: CGPoint?

    init() { request.maximumHandCount = 2 }

    func process(_ frame: CVPixelBuffer) {
        try? VNImageRequestHandler(cvPixelBuffer: frame).perform([request])

        let w = Double(CVPixelBufferGetWidth(frame)), h = Double(CVPixelBufferGetHeight(frame))
        let hands = (request.results ?? []).compactMap { try? $0.recognizedPoints(.all) }

        claps.update(palms: hands.compactMap { p in
            guard let wrist = p[.wrist], let knuckle = p[.middleMCP],
                  wrist.confidence > 0.3, knuckle.confidence > 0.3 else { return nil }
            return ClapDetector.Palm(
                center: CGPoint(x: knuckle.x * w, y: knuckle.y * h),
                size: hypot((wrist.x - knuckle.x) * w, (wrist.y - knuckle.y) * h))
        })

        // One-hand gestures pause while two hands are in view, so claps don't touch volume
        guard hands.count == 1, let p = hands.first,
              [Joint.wrist, .middleMCP, .thumbTip, .indexTip]
                  .allSatisfy({ (p[$0]?.confidence ?? 0) > 0.4 })
        else {
            pinching = false
            smooth = nil
            gestures.update(side: nil, pinching: false, point: nil)
            return
        }

        func distance(_ a: Joint, _ b: Joint) -> Double {
            hypot((p[a]!.x - p[b]!.x) * w, (p[a]!.y - p[b]!.y) * h)
        }

        let gap = distance(.thumbTip, .indexTip) / distance(.wrist, .middleMCP)
        if !pinching && gap < 0.25 { pinching = true }
        else if pinching && gap > 0.4 { pinching = false }

        var side: HandSide?
        let others: [Joint] = [.indexMCP, .middlePIP, .middleTip, .ringPIP,
                               .ringTip, .littleMCP, .littlePIP, .littleTip]
        if others.allSatisfy({ (p[$0]?.confidence ?? 0) > 0.4 }),
           distance(.wrist, .middleTip) > distance(.wrist, .middlePIP) * 1.15,
           distance(.wrist, .ringTip) > distance(.wrist, .ringPIP) * 1.15,
           distance(.wrist, .littleTip) > distance(.wrist, .littlePIP) * 1.15 {
            let wr = p[.wrist]!, i = p[.indexMCP]!, l = p[.littleMCP]!
            let cross = (i.x - wr.x) * (l.y - wr.y) - (i.y - wr.y) * (l.x - wr.x)
            side = cross < 0 ? .palm : .back
        }

        let raw = p[.wrist]!.location
        smooth = smooth.map { CGPoint(x: $0.x * 0.7 + raw.x * 0.3,
                                      y: $0.y * 0.7 + raw.y * 0.3) } ?? raw
        gestures.update(side: side, pinching: pinching, point: smooth)
    }
}
