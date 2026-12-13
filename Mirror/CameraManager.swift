//
//  CameraManager.swift
//  Mirror
//
//  Created by Shashwat Goel on 12/4/26.
//


import AVFoundation

nonisolated final class CameraManager: NSObject, @unchecked Sendable {
    static let shared = CameraManager()
    private var popoverVisible = false
    let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "camera.session")

    override init() {
        super.init()
        sessionQueue.sync { configure() }
    }

    func setPopoverVisible(_ on: Bool) { sessionQueue.async { self.popoverVisible = on; self.refresh() } }

    private func refresh() {
        let wanted = popoverVisible
        if wanted && !session.isRunning { session.startRunning() }
        else if !wanted && session.isRunning { session.stopRunning() }    }

    private func configure() {
        guard let camera = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: camera),
              session.canAddInput(input) else { return }
        session.addInput(input)
    }
}
