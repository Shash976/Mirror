//
//  CameraManager.swift
//  Mirror
//
//  Created by Shashwat Goel on 12/4/26.
//


import AVFoundation

nonisolated final class CameraManager: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    static let shared = CameraManager()
    private var popoverVisible = false
    private var keepRunning = false
    let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "camera.session")
    private let frameQueue = DispatchQueue(label: "camera.frames")
    private let tracker = HandTracker()

    override init() {
        super.init()
        sessionQueue.sync { configure() }
    }

    func setPopoverVisible(_ on: Bool) { sessionQueue.async { self.popoverVisible = on; self.refresh() } }
    func setKeepRunning(_ on: Bool) { sessionQueue.async { self.keepRunning = on; self.refresh() } }

    private func refresh() {
        let wanted = popoverVisible || keepRunning
        if wanted && !session.isRunning { session.startRunning() }
        else if !wanted && session.isRunning { session.stopRunning() }    }

    private func configure() {
        guard let camera = AVCaptureDevice.default(for: .video),
              let input = try? AVCaptureDeviceInput(device: camera),
              session.canAddInput(input) else { return }
        session.addInput(input)

        let output = AVCaptureVideoDataOutput()
        output.alwaysDiscardsLateVideoFrames = true
        output.setSampleBufferDelegate(self, queue: frameQueue)
        if session.canAddOutput(output) { session.addOutput(output) }
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput buffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        if let frame = CMSampleBufferGetImageBuffer(buffer) { tracker.process(frame) }
    }
}
