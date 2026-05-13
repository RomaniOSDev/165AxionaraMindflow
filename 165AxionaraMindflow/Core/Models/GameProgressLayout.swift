//
//  GameProgressLayout.swift
//  165AxionaraMindflow
//

import Foundation

enum GameProgressLayout {
    /// Levels per activity and difficulty (indices 0 ..< levelsPerDifficulty).
    static let levelsPerDifficulty = 10

    /// MCQ rounds per Quiz Swipe / Swipe Stars level.
    static let questionsPerQuizRound = 5

    /// Career stars required before hints unlock.
    static let minCareerStarsForHint = 5

    /// If a hint was used this attempt, max stars for that level clear.
    static let maxStarsWithHintUsed = 2

    static var lastLevelIndex: Int { levelsPerDifficulty - 1 }
}
