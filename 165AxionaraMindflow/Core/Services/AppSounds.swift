//
//  AppSounds.swift
//  165AxionaraMindflow
//

import AudioToolbox

enum AppSounds {
    static func success() {
        AudioServicesPlaySystemSound(1057)
    }

    static func failure() {
        AudioServicesPlaySystemSound(1521)
    }
}
