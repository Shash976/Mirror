//
//  ControlModel.swift
//  Mirror
//
//  Created by Shashwat Goel on 12/4/26.
//


import SwiftUI
import CoreAudio
import AudioToolbox

@MainActor @Observable
final class ControlModel {
    static let shared = ControlModel()
    var volume: Float = 0
    var symbol = "speaker.wave.2.fill"
    var visible = false { didSet { HUDPanel.shared.setVisible(visible) } }
    var keepRunning = false { didSet { CameraManager.shared.setKeepRunning(keepRunning) } }
    @ObservationIgnored private var flashTask: Task<Void, Never>?

    /// Briefly shows the HUD with `symbol`, unless gesture controls already have it open.
    func flash(_ symbol: String) {
        self.symbol = symbol
        volume = SystemVolume.level
        guard !visible || flashTask != nil else { return }
        visible = true
        flashTask?.cancel()
        flashTask = Task {
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            flashTask = nil
            if self.symbol == symbol { visible = false }  // gestures took over otherwise
        }
    }
}

nonisolated enum SystemVolume {
    private static var device: AudioDeviceID {
        var id = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &id)
        return id
    }

    private static var volumeAddress: AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: kAudioObjectPropertyElementMain)
    }

    static var level: Float {
        get {
            var value: Float = 0
            var size = UInt32(MemoryLayout<Float>.size)
            var address = volumeAddress
            AudioObjectGetPropertyData(device, &address, 0, nil, &size, &value)
            return value
        }
        set {
            var value = min(max(newValue, 0), 1)
            var address = volumeAddress
            AudioObjectSetPropertyData(device, &address, 0, nil, UInt32(MemoryLayout<Float>.size), &value)
        }
    }
}
