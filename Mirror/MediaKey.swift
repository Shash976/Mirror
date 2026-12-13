//
//  MediaKey.swift
//  Mirror
//
//  Created by Shashwat Goel on 12/5/26.
//


import AppKit

nonisolated enum MediaKey: Int {
    case playPause = 16, next = 17, previous = 18

    static func press(_ key: MediaKey) {
        let code = key.rawValue
        Task { @MainActor in
            EventAccess.shared.requestIfNeeded()
            // Post even if the preflight check says no: that check can be stale until the app
            // relaunches, and without access the system just drops the event.
            for state in [0xA, 0xB] {  // key down, key up
                NSEvent.otherEvent(
                    with: .systemDefined, location: .zero,
                    modifierFlags: .init(rawValue: UInt(state << 8)),
                    timestamp: 0, windowNumber: 0, context: nil, subtype: 8,
                    data1: (code << 16) | (state << 8), data2: -1
                )?.cgEvent?.post(tap: .cghidEventTap)
            }
        }
    }
}

/// Tracks whether Mirror may post media-key events (Privacy & Security > Accessibility).
@MainActor @Observable
final class EventAccess {
    static let shared = EventAccess()
    private(set) var granted = CGPreflightPostEventAccess()
    @ObservationIgnored private var requested = false

    func refresh() { granted = CGPreflightPostEventAccess() }

    /// Shows the system prompt at most once per launch, instead of on every gesture.
    func requestIfNeeded() {
        refresh()
        guard !granted, !requested else { return }
        requested = true
        print("[MediaKey] no permission to post events - enable Mirror in System Settings > Privacy & Security > Accessibility, then relaunch")
        _ = CGRequestPostEventAccess()
    }

    func openSettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }

    /// macOS may only pick up a new grant in a fresh process.
    func relaunch() {
        let config = NSWorkspace.OpenConfiguration()
        config.createsNewApplicationInstance = true
        NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: config) { _, _ in
            Task { @MainActor in NSApp.terminate(nil) }
        }
    }
}
