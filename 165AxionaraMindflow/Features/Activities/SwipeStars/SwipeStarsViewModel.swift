//
//  SwipeStarsViewModel.swift
//  165AxionaraMindflow
//

import Foundation
import Combine

@MainActor
final class SwipeStarsViewModel: ObservableObject {
    enum Phase: Equatable {
        case idle
        case playing
        case failed
        case succeeded(avgResponse: Double)
    }

    @Published private(set) var phase: Phase = .idle
    @Published private(set) var items: [TriviaItemFour] = []
    @Published private(set) var questionIndex: Int = 0
    @Published var activePressIndex: Int?
    @Published var pressBegan: Date?

    /// Briefly highlights the wrong pad before round fails (full 3s commit).
    @Published private(set) var wrongAnswerFlashIndex: Int?

    @Published private(set) var isPaused = false
    @Published private(set) var freezesRemaining = 1
    @Published private(set) var hintAppliedThisLevel = false
    @Published private(set) var eliminatedAnswerIndices: Set<Int> = []

    private var perQuestionLimit: TimeInterval = 15
    private var questionStartedAt: Date?
    private var responseSamples: [TimeInterval] = []
    private var isFinalizingHold = false
    private var pauseBegan: Date?

    let holdCommitSeconds: TimeInterval = 3

    var totalQuestions: Int { items.count }

    var questionTimeLimit: TimeInterval { perQuestionLimit }

    struct QuestionTiming {
        let elapsed: TimeInterval
        let limit: TimeInterval
    }

    func questionTiming(now: Date) -> QuestionTiming? {
        guard case .playing = phase,
              questionIndex < items.count,
              let start = questionStartedAt else {
            return nil
        }
        let eval = (isPaused ? (pauseBegan ?? now) : now)
        return QuestionTiming(elapsed: eval.timeIntervalSince(start), limit: perQuestionLimit)
    }

    func configure(levelIndex: Int, difficulty: DifficultyLevel) {
        switch difficulty {
        case .easy: perQuestionLimit = 15
        case .normal: perQuestionLimit = 10
        case .hard: perQuestionLimit = 7
        }
        items = TriviaData.swipeStarItems(level: levelIndex, difficulty: difficulty)
        questionIndex = 0
        phase = .idle
        activePressIndex = nil
        pressBegan = nil
        questionStartedAt = nil
        responseSamples = []
        isFinalizingHold = false
        wrongAnswerFlashIndex = nil
        resetAssistState()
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
        if let qs = questionStartedAt {
            questionStartedAt = qs.addingTimeInterval(dt)
        }
        isPaused = false
        pauseBegan = nil
    }

    /// Half of wrong tiles removed (rounded up) on the current question. One hint per level attempt.
    func useHint(careerStars: Int) -> Bool {
        guard case .playing = phase, !isPaused else { return false }
        guard !hintAppliedThisLevel, careerStars >= GameProgressLayout.minCareerStarsForHint else { return false }
        guard questionIndex < items.count else { return false }
        hintAppliedThisLevel = true
        let item = items[questionIndex]
        let wrong = [0, 1, 2, 3].filter { $0 != item.correctIndex }
        let removeCount = max(1, (wrong.count + 1) / 2)
        let salt = questionIndex &* 131 &+ item.correctIndex &* 17
        var orderedWrong = wrong
        orderedWrong.sort { lhs, rhs in
            ((lhs &* 17 &+ salt) % 251) < ((rhs &* 17 &+ salt) % 251)
        }
        eliminatedAnswerIndices = Set(orderedWrong.prefix(removeCount))
        return true
    }

    func cappedStarsIfHintUsed(_ stars: Int) -> Int {
        if hintAppliedThisLevel {
            return min(stars, GameProgressLayout.maxStarsWithHintUsed)
        }
        return stars
    }

    func start() {
        questionIndex = 0
        responseSamples = []
        phase = .playing
        isFinalizingHold = false
        wrongAnswerFlashIndex = nil
        resetAssistState()
        beginQuestion()
    }

    private func beginQuestion() {
        questionStartedAt = Date()
        activePressIndex = nil
        pressBegan = nil
    }

    func tick(now: Date) {
        guard case .playing = phase, !isPaused else { return }
        guard questionIndex < items.count, let start = questionStartedAt else { return }
        if now.timeIntervalSince(start) > perQuestionLimit {
            phase = .failed
        }
    }

    func touchDown(index: Int, at date: Date) {
        guard case .playing = phase, !isPaused else { return }
        guard !eliminatedAnswerIndices.contains(index) else { return }
        guard wrongAnswerFlashIndex == nil else { return }
        if let current = activePressIndex {
            if current != index { return }
            if pressBegan != nil { return }
        }
        activePressIndex = index
        pressBegan = date
    }

    func touchUp(index: Int, at date: Date) {
        guard case .playing = phase, !isPaused else {
            activePressIndex = nil
            pressBegan = nil
            return
        }
        guard questionIndex < items.count else { return }
        guard !eliminatedAnswerIndices.contains(index) else {
            activePressIndex = nil
            pressBegan = nil
            return
        }
        guard activePressIndex == index, let began = pressBegan else {
            activePressIndex = nil
            pressBegan = nil
            return
        }

        let holdDuration = date.timeIntervalSince(began)
        if holdDuration >= holdCommitSeconds {
            completeHold(at: index, at: date)
            return
        }

        let item = items[questionIndex]
        let responseTime = questionStartedAt.map { date.timeIntervalSince($0) } ?? holdDuration

        activePressIndex = nil
        pressBegan = nil

        if index == item.correctIndex {
            responseSamples.append(responseTime)
            AppSounds.success()
            AppFeedback.success()
            AppFeedback.majorAction()
            advance(from: date)
        }
    }

    func completeHold(at index: Int, at date: Date) {
        guard case .playing = phase, !isPaused else { return }
        guard !isFinalizingHold else { return }
        guard questionIndex < items.count else { return }
        guard !eliminatedAnswerIndices.contains(index) else { return }
        isFinalizingHold = true
        let item = items[questionIndex]
        let responseTime = questionStartedAt.map { date.timeIntervalSince($0) } ?? 0
        activePressIndex = nil
        pressBegan = nil

        if index == item.correctIndex {
            responseSamples.append(responseTime)
            AppSounds.success()
            AppFeedback.success()
            AppFeedback.majorAction()
            advance(from: date)
        } else {
            wrongAnswerFlashIndex = index
            AppSounds.failure()
            AppFeedback.error()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) { [weak self] in
                guard let self else { return }
                self.wrongAnswerFlashIndex = nil
                self.isFinalizingHold = false
                self.phase = .failed
            }
        }
    }

    private func advance(from date: Date) {
        questionIndex += 1
        isFinalizingHold = false
        eliminatedAnswerIndices = []
        if questionIndex >= items.count {
            let avg = responseSamples.isEmpty ? 0 : responseSamples.reduce(0, +) / Double(responseSamples.count)
            phase = .succeeded(avgResponse: avg)
        } else {
            beginQuestion()
        }
    }

    func starRating(avgResponse: Double) -> Int {
        if avgResponse < 5 { return 3 }
        if avgResponse < 7 { return 2 }
        if avgResponse < 9 { return 1 }
        return 1
    }

    func sessionDuration(forStart start: Date?) -> Int {
        guard let start else { return 0 }
        return Int(Date().timeIntervalSince(start).rounded())
    }

    private func resetAssistState() {
        freezesRemaining = 1
        isPaused = false
        pauseBegan = nil
        hintAppliedThisLevel = false
        eliminatedAnswerIndices = []
    }
}
