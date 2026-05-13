//
//  SwipeQuestViewModel.swift
//  165AxionaraMindflow
//

import Foundation
import Combine

struct SwipeQuestCell: Identifiable, Equatable {
    let id: Int
    let question: String
    let answers: [String]
    let correctIndex: Int
    var dragOffset: CGFloat
    var isLocked: Bool
}

@MainActor
final class SwipeQuestViewModel: ObservableObject {
    enum Phase: Equatable {
        case idle
        case playing
        case failed
        case succeeded(elapsed: TimeInterval)
    }

    @Published private(set) var phase: Phase = .idle
    @Published private(set) var cells: [SwipeQuestCell] = []

    @Published private(set) var isPaused = false
    @Published private(set) var freezesRemaining = 1
    @Published private(set) var hintAppliedThisLevel = false
    @Published private(set) var revealCorrectLanes = false
    /// Next lock uses doubled alignment tolerance once (after hint).
    @Published private(set) var easeNextFinalize = false

    private var threshold: CGFloat = 20
    private var sessionStart: Date?
    private let roundTimeLimit: TimeInterval = 60
    private var pauseBegan: Date?

    struct RoundTiming {
        let elapsed: TimeInterval
        let limit: TimeInterval
    }

    func roundTiming(now: Date) -> RoundTiming? {
        guard case .playing = phase, let start = sessionStart else { return nil }
        let eval = (isPaused ? (pauseBegan ?? now) : now)
        return RoundTiming(elapsed: eval.timeIntervalSince(start), limit: roundTimeLimit)
    }

    var lockedCount: Int { cells.filter(\.isLocked).count }
    var totalCells: Int { cells.count }

    var alignmentTolerance: CGFloat { threshold }

    func configure(levelIndex: Int, difficulty: DifficultyLevel) {
        switch difficulty {
        case .easy: threshold = 20
        case .normal: threshold = 15
        case .hard: threshold = 10
        }
        let grid = TriviaData.questGrid(level: levelIndex, difficulty: difficulty)
        cells = grid.enumerated().map { index, item in
            SwipeQuestCell(
                id: index,
                question: item.question,
                answers: item.answers,
                correctIndex: item.correctIndex,
                dragOffset: 0,
                isLocked: false
            )
        }
        phase = .idle
        resetAssistState()
    }

    static func targetOffset(correctIndex: Int, width: CGFloat) -> CGFloat {
        -CGFloat(correctIndex) * width
    }

    func start() {
        sessionStart = Date()
        phase = .playing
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
        if let ss = sessionStart {
            sessionStart = ss.addingTimeInterval(dt)
        }
        isPaused = false
        pauseBegan = nil
    }

    func useHint(careerStars: Int) -> Bool {
        guard case .playing = phase, !isPaused else { return false }
        guard !hintAppliedThisLevel, careerStars >= GameProgressLayout.minCareerStarsForHint else { return false }
        hintAppliedThisLevel = true
        revealCorrectLanes = true
        easeNextFinalize = true
        return true
    }

    func tick(now: Date) {
        guard case .playing = phase, !isPaused, let start = sessionStart else { return }
        if now.timeIntervalSince(start) > roundTimeLimit {
            phase = .failed
        }
    }

    func clampOffset(_ offset: CGFloat, width: CGFloat) -> CGFloat {
        let maxOffset: CGFloat = 0
        let minOffset = -2 * width
        return min(maxOffset, max(minOffset, offset))
    }

    func updateOffset(cellID: Int, offset: CGFloat, width: CGFloat) {
        guard case .playing = phase, !isPaused else { return }
        guard let idx = cells.firstIndex(where: { $0.id == cellID }) else { return }
        guard !cells[idx].isLocked else { return }
        cells[idx].dragOffset = clampOffset(offset, width: width)
    }

    func finalizeDrag(cellID: Int, width: CGFloat) {
        guard case .playing = phase, !isPaused else { return }
        guard let idx = cells.firstIndex(where: { $0.id == cellID }) else { return }
        var cell = cells[idx]
        guard !cell.isLocked else { return }

        var activeThreshold = threshold
        if easeNextFinalize {
            activeThreshold *= 2
        }

        let target = Self.targetOffset(correctIndex: cell.correctIndex, width: width)
        if abs(cell.dragOffset - target) <= activeThreshold {
            if easeNextFinalize {
                easeNextFinalize = false
            }
            cell.dragOffset = target
            cell.isLocked = true
            cells[idx] = cell
            AppFeedback.majorAction()
            AppSounds.success()
            if cells.allSatisfy(\.isLocked), let start = sessionStart {
                let elapsed = Date().timeIntervalSince(start)
                phase = .succeeded(elapsed: elapsed)
            }
        } else {
            if easeNextFinalize {
                easeNextFinalize = false
            }
            AppFeedback.majorAction()
        }
    }

    func starRating(elapsed: TimeInterval) -> Int {
        let ratio = max(0, min(1, (roundTimeLimit - elapsed) / roundTimeLimit))
        if ratio >= 0.95 { return 3 }
        if ratio >= 0.85 { return 2 }
        if ratio >= 0.70 { return 1 }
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

    private func resetAssistState() {
        freezesRemaining = 1
        isPaused = false
        pauseBegan = nil
        hintAppliedThisLevel = false
        revealCorrectLanes = false
        easeNextFinalize = false
    }
}
