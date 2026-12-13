import SwiftUI
import AVFoundation

struct PopoverView: View {
    @Bindable private var model = ControlModel.shared
    private let access = EventAccess.shared

    var body: some View {
        VStack {
            CameraView().frame(width: 360, height: 270)
            if !access.granted {
                VStack(alignment: .leading, spacing: 6) {
                    Label("Media keys need Accessibility access. Turn on Mirror, then relaunch.",
                          systemImage: "exclamationmark.triangle.fill")
                        .font(.callout)
                    HStack {
                        Button("Open Settings") { access.openSettings() }
                        Button("Relaunch") { access.relaunch() }
                    }
                }
                .padding(.horizontal, 12)
            }
            HStack {
                Toggle("Keep gestures on", isOn: $model.keepRunning)
                    .toggleStyle(.switch)
                Spacer()
                Button("Quit") { NSApp.terminate(nil) }
            }
            .padding([.horizontal, .bottom], 12)
        }
        .frame(width: 360)
        .onAppear { access.refresh() }
    }
}

@main
struct MirrorApp: App {
    var body: some Scene {
        MenuBarExtra("Mirror", systemImage: "person.crop.square") {
            PopoverView()
        }
        .menuBarExtraStyle(.window)
    }
}

// Bridges an AppKit view into SwiftUI
struct CameraView: NSViewRepresentable {
    func makeNSView(context: Context) -> PreviewView { PreviewView(frame: .zero) }
    func updateNSView(_ view: PreviewView, context: Context) {}
}

final class PreviewView: NSView {
    private let camera = CameraManager.shared
    override init(frame: NSRect) {
        super.init(frame: frame)
        let preview = AVCaptureVideoPreviewLayer(session: camera.session)
        preview.videoGravity = .resizeAspectFill
        preview.connection?.automaticallyAdjustsVideoMirroring = false
        preview.connection?.isVideoMirrored = true
        layer = preview
        wantsLayer = true
    }

    required init?(coder: NSCoder) { fatalError() }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        NotificationCenter.default.removeObserver(self)
        guard let window else { camera.setPopoverVisible(false); return }
        NotificationCenter.default.addObserver(
            self, selector: #selector(visibilityChanged),
            name: NSWindow.didChangeOcclusionStateNotification, object: window)
        visibilityChanged()
    }

    // Camera runs only while the popover is visible
    @objc private func visibilityChanged() {
        if window?.occlusionState.contains(.visible) == true {
            camera.setPopoverVisible(true)
        } else {
            camera.setPopoverVisible(false)
        }
    }
}
