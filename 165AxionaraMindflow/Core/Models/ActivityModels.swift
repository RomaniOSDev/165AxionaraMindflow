//
//  ActivityModels.swift
//  165AxionaraMindflow
//

import Foundation

enum ActivityIdentifier: String, CaseIterable, Identifiable {
    case quizSwipe = "quiz_swipe"
    case swipeQuest = "swipe_quest"
    case swipeStars = "swipe_stars"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .quizSwipe: return "Quiz Swipe"
        case .swipeQuest: return "Swipe Quest"
        case .swipeStars: return "Swipe Stars"
        }
    }

    var subtitle: String {
        switch self {
        case .quizSwipe: return "Fast taps, \(GameProgressLayout.questionsPerQuizRound) questions, tight timers."
        case .swipeQuest: return "Slide cards to align every answer."
        case .swipeStars: return "Hold with confidence to lock answers."
        }
    }
}

enum DifficultyLevel: String, CaseIterable, Identifiable {
    case easy
    case normal
    case hard

    var id: String { rawValue }

    var title: String {
        switch self {
        case .easy: return "Easy"
        case .normal: return "Normal"
        case .hard: return "Hard"
        }
    }
}

struct TriviaItem: Equatable {
    let question: String
    let answers: [String]
    let correctIndex: Int
}

struct TriviaItemFour: Equatable {
    let question: String
    let answers: [String]
    let correctIndex: Int
}
