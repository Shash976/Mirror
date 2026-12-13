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
            guard CGPreflightPostEventAccess() else {
                print("[MediaKey] not allowed to post events - enable Mirror in System Settings > Privacy & Security > Accessibility")
                _ = CGRequestPostEventAccess()
                return
            }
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
