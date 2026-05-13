//
//  QuizSwipeViewModel.swift
//  165AxionaraMindflow
//

import Foundation
import Combine

@MainActor
final class QuizSwipeViewModel: ObservableObject {
    enum Phase: Equatable {
        case idle
        case playing
        case failed(reason: FailReason)
        case succeeded(totalSeconds: TimeInterval)
    }

    enum FailReason: Equatable {
        case wrongStreak
        case questionTimeout
        case aggregateTimeout
    }

    @Published private(set) var phase: Phase = .idle
    @Published private(set) var items: [TriviaItem] = []
    @Published private(set) var questionIndex: Int = 0
    @Published private(set) var consecutiveWrong: Int = 0
    @Published private(set) var wrongFlash: Bool = false
    @Published private(set) var selectedHighlight: Int?
    @Published private(set) var highlightCorrect: Bool = false

    @Published private(set) var isPaused = false
    @Published private(set) var freezesRemaining = 1
    @Published private(set) var hintAppliedThisLevel = false
    @Published private(set) var eliminatedAnswerIndices: Set<Int> = []

    private var levelIndex: Int = 0
    private var difficulty: DifficultyLevel = .easy
    private var perQuestionLimit: TimeInterval = 30
    private var levelStartedAt: Date?
    private var questionStartedAt: Date?
    private var pauseBegan: Date?

    private let aggregateTimeLimit: TimeInterval = 90

    struct TimingSnapshot {
        let aggregateElapsed: TimeInterval
        let questionElapsed: TimeInterval
        let questionLimit: TimeInterval
        let aggregateLimit: TimeInterval
    }

    func timingSnapshot(now: Date) -> TimingSnapshot? {
        guard case .playing = phase,
              let levelStart = levelStartedAt,
              let qStart = questionStartedAt else {
            return nil
        }
        let eval = (isPaused ? (pauseBegan ?? now) : now)
        return TimingSnapshot(
            aggregateElapsed: eval.timeIntervalSince(levelStart),
            questionElapsed: eval.timeIntervalSince(qStart),
            questionLimit: perQuestionLimit,
            aggregateLimit: aggregateTimeLimit
        )
    }

    var totalQuestions: Int { items.count }

    func configure(levelIndex: Int, difficulty: DifficultyLevel) {
        self.levelIndex = levelIndex
        self.difficulty = difficulty
        switch difficulty {
        case .easy: perQuestionLimit = 30
        case .normal: perQuestionLimit = 20
        case .hard: perQuestionLimit = 15
        }
        items = TriviaData.quizItems(level: levelIndex, difficulty: difficulty)
        resetRoundState()
        resetAssistState()
        phase = .idle
    }

    func startLevel() {
        resetRoundState()
        resetAssistState()
        levelStartedAt = Date()
        questionStartedAt = Date()
        phase = .playing
    }

    func pauseRound(at now: Date) {
        guard case .playing = phase, !isPaused, freezesRemaining > 0 else { return }
        freezesRemaining -= 1
        isPaused = true
        pauseBegan = now
    }

    func resumeRound(at now: Date) {
        guard isPaused, let pb = pauseBegan else { return }
        let dt = now.timeIntervalSince(pb)
        if let ls = levelStartedAt {
            levelStartedAt = ls.addingTimeInterval(dt)
        }
        if let qs = questionStartedAt {
            questionStartedAt = qs.addingTimeInterval(dt)
        }
        isPaused = false
        pauseBegan = nil
    }

    /// Removes half of wrong options (rounded up) on the current question. One use per level.
    func useHint(careerStars: Int) -> Bool {
        guard case .playing = phase, !isPaused else { return false }
        guard !hintAppliedThisLevel, careerStars >= GameProgressLayout.minCareerStarsForHint else { return false }
        guard questionIndex < items.count else { return false }
        hintAppliedThisLevel = true
        let item = items[questionIndex]
        let wrong = [0, 1, 2].filter { $0 != item.correctIndex }
        let removeCount = max(1, (wrong.count + 1) / 2)
        eliminatedAnswerIndices = Set(wrong.prefix(removeCount))
        return true
    }

    func tick(now: Date) {
        guard case .playing = phase, !isPaused else { return }
        guard let levelStart = levelStartedAt, let qStart = questionStartedAt else { return }

        let aggregate = now.timeIntervalSince(levelStart)
        if aggregate > aggregateTimeLimit {
            phase = .failed(reason: .aggregateTimeout)
            return
        }

        let questionElapsed = now.timeIntervalSince(qStart)
        if questionElapsed > perQuestionLimit {
            phase = .failed(reason: .questionTimeout)
            return
        }
    }

    func selectAnswer(index: Int) {
        guard case .playing = phase, !isPaused else { return }
        guard questionIndex < items.count else { return }
        if eliminatedAnswerIndices.contains(index) { return }
        let item = items[questionIndex]

        AppFeedback.majorAction()

        if index == item.correctIndex {
            AppSounds.success()
            consecutiveWrong = 0
            selectedHighlight = index
            highlightCorrect = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                self.advanceAfterCorrect()
            }
        } else {
            consecutiveWrong += 1
            wrongFlash = true
            selectedHighlight = index
            highlightCorrect = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                self.wrongFlash = false
                self.selectedHighlight = nil
            }
            if consecutiveWrong >= 3 {
                phase = .failed(reason: .wrongStreak)
            }
        }
    }

    private func advanceAfterCorrect() {
        selectedHighlight = nil
        highlightCorrect = false
        eliminatedAnswerIndices = []
        questionIndex += 1
        if questionIndex >= items.count {
            let total = Date().timeIntervalSince(levelStartedAt ?? Date())
            phase = .succeeded(totalSeconds: total)
        } else {
            questionStartedAt = Date()
        }
    }

    private func resetRoundState() {
        questionIndex = 0
        consecutiveWrong = 0
        wrongFlash = false
        selectedHighlight = nil
        highlightCorrect = false
        eliminatedAnswerIndices = []
    }

    private func resetAssistState() {
        freezesRemaining = 1
        isPaused = false
        pauseBegan = nil
        hintAppliedThisLevel = false
        eliminatedAnswerIndices = []
    }

    func starRating(forSuccess total: TimeInterval) -> Int {
        if total < 30 { return 3 }
        if total < 45 { return 2 }
        if total < 60 { return 1 }
        return 1
    }

    func cappedStarsIfHintUsed(_ stars: Int) -> Int {
        if hintAppliedThisLevel {
            return min(stars, GameProgressLayout.maxStarsWithHintUsed)
        }
        return stars
    }

    func sessionDuration(forStart start: Date?) -> Int {
        guard let start else { return 0 }
        return Int(Date().timeIntervalSince(start).rounded())
    }
}
