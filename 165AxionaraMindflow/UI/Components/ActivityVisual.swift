//
//  ActivityVisual.swift
//  165AxionaraMindflow
//

import SwiftUI

extension ActivityIdentifier {
    var symbolName: String {
        switch self {
        case .quizSwipe: return "sparkles.rectangle.stack.fill"
        case .swipeQuest: return "square.grid.3x3.fill"
        case .swipeStars: return "star.circle.fill"
        }
    }

    var accentGradient: [Color] {
        switch self {
        case .quizSwipe: return [Color.appPrimary, Color.appAccent]
        case .swipeQuest: return [Color.appAccent, Color.appPrimary.opacity(0.85)]
        case .swipeStars: return [Color.appAccent, Color(hex: 0xFFD36B)]
        }
    }

    /// Asset name for Home dashboard tiles (see Assets.xcassets).
    var homeArtImageName: String {
        switch self {
        case .quizSwipe: return "HomeQuizArt"
        case .swipeQuest: return "HomeQuestArt"
        case .swipeStars: return "HomeStarsArt"
        }
    }
}

extension DifficultyLevel {
    var symbolName: String {
        switch self {
        case .easy: return "leaf.fill"
        case .normal: return "flame.fill"
        case .hard: return "bolt.fill"
        }
    }
}

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        let r = Double((hex >> 16) & 0xFF) / 255
        let g = Double((hex >> 8) & 0xFF) / 255
        let b = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}
