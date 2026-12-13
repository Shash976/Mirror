//
//  VolumeHUD.swift
//  Mirror
//
//  Created by Shashwat Goel on 12/5/26.
//


import SwiftUI

struct VolumeHUD: View {
    private let model = ControlModel.shared

    var body: some View {
        HStack {
            Image(systemName: model.symbol)
            ProgressView(value: Double(model.volume))
        }
        .padding(14)
        .frame(width: 260, height: 48)
        .background(.regularMaterial, in: .capsule)
    }
}

@MainActor
final class HUDPanel {
    static let shared = HUDPanel()
    private let panel = NSPanel(
        contentRect: NSRect(x: 0, y: 0, width: 260, height: 48),
        styleMask: [.borderless, .nonactivatingPanel],  // never steals focus
        backing: .buffered, defer: false)

    private init() {
        panel.level = .statusBar
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hidesOnDeactivate = false
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.contentView = NSHostingView(rootView: VolumeHUD())
    }

    func setVisible(_ visible: Bool) {
        guard visible else { panel.orderOut(nil); return }
        if let frame = NSScreen.main?.visibleFrame {
            panel.setFrameOrigin(NSPoint(x: frame.midX - 130, y: frame.minY + 80))
        }
        panel.orderFrontRegardless()
    }
}