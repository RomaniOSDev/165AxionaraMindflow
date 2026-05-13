//
//  SwipeStarsView.swift
//  165AxionaraMindflow
//

import SwiftUI

struct SwipeStarsView: View {
    let levelIndex: Int
    let difficulty: DifficultyLevel

    @EnvironmentObject private var progress: AppProgressStore
    @Environment(\.dismiss) private var dismiss

    @StateObject private var viewModel = SwipeStarsViewModel()

    @State private var sessionStart = Date()
    @State private var showResult = false
    @State private var success = false
    @State private var resultStars = 0
    @State private var metricTitle = ""
    @State private var metricValue = ""
    @State private var newAchievements: [String] = []
    @State private var activeLevel = 0
    @State private var terminalHandled = false

    private let gridColumns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        ZStack {
            LayeredBackground()

            TimelineView(.animation(minimumInterval: 1 / 45, paused: showResult || viewModel.isPaused)) { timeline in
                ScrollView {
                    Group {
                        if viewModel.questionIndex < viewModel.items.count {
                            let item = viewModel.items[viewModel.questionIndex]
                            mainQuizContent(item: item, now: timeline.date)
                                .id(viewModel.questionIndex)
                                .transition(
                                    .asymmetric(
                                        insertion: .move(edge: .trailing).combined(with: .opacity),
                                        removal: .move(edge: .leading).combined(with: .opacity)
                                    )
                                )
                                .animation(.easeInOut(duration: 0.32), value: viewModel.questionIndex)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 36)
                }
                .scrollIndicators(.hidden)
                .onChange(of: timeline.date) { newDate in
                    viewModel.tick(now: newDate)
                    autoFinalizeHold(at: newDate)
                }
            }

            if viewModel.isPaused, !showResult {
                starsPauseOverlay
            }

            if showResult {
                LevelResultOverlay(
                    success: success,
                    stars: resultStars,
                    metricTitle: metricTitle,
                    metricValue: metricValue,
                    showNextLevel: success && activeLevel < GameProgressLayout.lastLevelIndex,
                    newAchievementTitles: newAchievements,
                    onNextLevel: advanceLevel,
                    onRetry: restartLevel,
                    onBack: { dismiss() }
                )
                .transition(.opacity.combined(with: .scale))
            }
        }
        .navigationBarBackButtonHidden(showResult)
        .onAppear {
            activeLevel = levelIndex
            startSession()
        }
        .onChange(of: viewModel.phase) { phase in
            handlePhase(phase)
        }
    }

    private func mainQuizContent(item: TriviaItemFour, now: Date) -> some View {
        let timing = viewModel.questionTiming(now: now)
        let qLimit = viewModel.questionTimeLimit
        let remaining = timing.map { max(0, $0.limit - $0.elapsed) } ?? qLimit
        let fill = timing.map { max(0.06, 1 - min(1, $0.elapsed / $0.limit)) } ?? 1

        return VStack(alignment: .leading, spacing: 18) {
            headerRow
            starsAssistBar
            StarsQuestionTimerBar(
                secondsLeft: remaining,
                fill: fill,
                limitSeconds: Int(qLimit.rounded())
            )
            instructionStrip
            questionCard(text: item.question)
            LazyVGrid(columns: gridColumns, spacing: 12) {
                ForEach(0 ..< 4, id: \.self) { idx in
                    answerPad(item: item, index: idx, now: now)
                }
            }
        }
    }

    private var headerRow: some View {
        HStack(alignment: .top) {
            HStack(spacing: 10) {
                Image(systemName: "star.circle.fill")
                    .font(.title2)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.appPrimary, Color.appAccent],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                VStack(alignment: .leading, spacing: 3) {
                    Text("Mode")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.appTextSecondary)
                        .textCase(.uppercase)
                    Text(difficulty.title)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Color.appTextPrimary)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 6) {
                Text("Question")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Color.appTextSecondary)
                Text("\(viewModel.questionIndex + 1) / \(max(viewModel.totalQuestions, 1))")
                    .font(.title3.weight(.heavy))
                    .foregroundStyle(Color.appAccent)
                    .monospacedDigit()
                questionDots
            }
        }
    }

    private var starsAssistBar: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Button {
                    AppFeedback.tap()
                    if viewModel.isPaused {
                        viewModel.resumeRound(at: Date())
                    } else {
                        viewModel.pauseRound(at: Date())
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: viewModel.isPaused ? "play.fill" : "pause.circle.fill")
                        Text(viewModel.isPaused ? "Resume" : "Freeze")
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.appBackground)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Color.appPrimary, in: Capsule())
                }
                .buttonStyle(.plain)
                .disabled(!viewModel.isPaused && viewModel.freezesRemaining == 0)

                Button {
                    AppFeedback.majorAction()
                    if viewModel.useHint(careerStars: progress.totalStarsEarned) {
                        AppSounds.success()
                        AppFeedback.success()
                    }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "lightbulb.fill")
                        Text(viewModel.hintAppliedThisLevel ? "Hint used" : "Hint")
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.appBackground)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Color.appAccent, in: Capsule())
                }
                .buttonStyle(.plain)
                .disabled(viewModel.hintAppliedThisLevel || !progress.hintUnlockedByStars || viewModel.isPaused)

                Spacer(minLength: 8)
            }

            if !progress.hintUnlockedByStars {
                Text("Earn \(GameProgressLayout.minCareerStarsForHint) total stars to unlock hints. Using a hint caps this level at \(GameProgressLayout.maxStarsWithHintUsed)★.")
                    .font(.caption2)
                    .foregroundStyle(Color.appTextSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("Hint removes half of wrong tiles on this question. One hint per attempt.")
                    .font(.caption2)
                    .foregroundStyle(Color.appTextSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.appSurface.opacity(0.5))
        )
    }

    private var starsPauseOverlay: some View {
        ZStack {
            Color.black.opacity(0.52)
                .ignoresSafeArea()
            VStack(spacing: 18) {
                Image(systemName: "snowflake")
                    .font(.system(size: 44, weight: .medium))
                    .foregroundStyle(Color.appAccent)
                Text("Timers frozen")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.appTextPrimary)
                Text("Question countdown pauses until you resume. One freeze per attempt.")
                    .font(.subheadline)
                    .foregroundStyle(Color.appTextSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
                Button {
                    AppFeedback.tap()
                    viewModel.resumeRound(at: Date())
                } label: {
                    Text("Resume")
                        .font(.headline)
                        .foregroundStyle(Color.appBackground)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(Color.appPrimary, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 12)
            }
            .padding(26)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color.appSurface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Color.appAccent.opacity(0.35), lineWidth: 1)
            )
            .padding(.horizontal, 28)
        }
        .transition(.opacity.combined(with: .scale))
    }

    private var questionDots: some View {
        HStack(spacing: 5) {
            ForEach(0 ..< min(GameProgressLayout.questionsPerQuizRound, viewModel.totalQuestions), id: \.self) { i in
                Circle()
                    .fill(dotColor(for: i))
                    .frame(width: i == viewModel.questionIndex ? 9 : 6, height: i == viewModel.questionIndex ? 9 : 6)
                    .animation(.spring(response: 0.35, dampingFraction: 0.72), value: viewModel.questionIndex)
            }
        }
    }

    private func dotColor(for index: Int) -> Color {
        if index < viewModel.questionIndex { return Color.appPrimary }
        if index == viewModel.questionIndex { return Color.appAccent }
        return Color.appSurface.opacity(0.9)
    }

    private var instructionStrip: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "hand.tap.fill")
                .font(.title3)
                .foregroundStyle(Color.appAccent)
            VStack(alignment: .leading, spacing: 4) {
                Text("Hold to commit")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Color.appTextPrimary)
                Text("Release early on the correct tile for a quick clear. A full \(Int(viewModel.holdCommitSeconds))s hold on a wrong tile ends the round.")
                    .font(.caption)
                    .foregroundStyle(Color.appTextSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.appSurface.opacity(0.65))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.appPrimary.opacity(0.35), Color.appAccent.opacity(0.2)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
    }

    private func questionCard(text: String) -> some View {
        Text(text)
            .font(.title3.weight(.bold))
            .foregroundStyle(Color.appTextPrimary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 22)
            .padding(.horizontal, 18)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.appSurface, Color.appSurface.opacity(0.88)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.appPrimary.opacity(0.88),
                                Color.appAccent.opacity(0.65),
                                Color.appPrimary.opacity(0.55)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.5
                    )
            )
            .mindflowShadow(.card)
    }

    private func answerPad(item: TriviaItemFour, index: Int, now: Date) -> some View {
        let pressing = viewModel.activePressIndex == index
        let began = viewModel.pressBegan
        let holdSeconds = viewModel.holdCommitSeconds
        let progress: CGFloat = {
            guard pressing, let began else { return 0 }
            return CGFloat(min(1, now.timeIntervalSince(began) / holdSeconds))
        }()
        let pct = Int((progress * 100).rounded(.down))
        let lockedOut = viewModel.activePressIndex != nil && viewModel.activePressIndex != index
        let eliminated = viewModel.eliminatedAnswerIndices.contains(index)
        let isWrongFlash = viewModel.wrongAnswerFlashIndex == index
        let inputFrozen = viewModel.wrongAnswerFlashIndex != nil

        return ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.appSurface.opacity(pressing ? 1 : 0.96),
                            Color.appSurface.opacity(pressing ? 0.9 : 0.78)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            VStack(spacing: 8) {
                letterBadge(index)
                Text(item.answers[index])
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.appTextPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(5)
                    .minimumScaleFactor(0.58)
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 14)

            ZStack {
                Circle()
                    .stroke(Color.appBackground.opacity(0.55), lineWidth: 3)
                    .padding(5)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        LinearGradient(
                            colors: [Color.appAccent, Color.appPrimary],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        style: StrokeStyle(lineWidth: 3.2, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .padding(5)
                if pressing, progress > 0.04, progress < 0.995 {
                    Text("\(pct)%")
                        .font(.caption2.weight(.heavy))
                        .foregroundStyle(Color.appAccent)
                        .monospacedDigit()
                }
            }
            .opacity(pressing ? 1 : 0)
            .allowsHitTesting(false)
        }
        .frame(minHeight: 132)
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: borderColors(
                            pressing: pressing,
                            wrongFlash: isWrongFlash,
                            lockedOut: lockedOut,
                            eliminated: eliminated
                        ),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: isWrongFlash ? 3 : (pressing ? 2 : 1.1)
                )
        )
        .scaleEffect(pressing && !eliminated ? 1.03 : (eliminated ? 0.92 : 1))
        .opacity(eliminated ? 0.38 : 1)
        .shadow(color: pressing ? Color.appAccent.opacity(0.2) : Color.black.opacity(0.14), radius: pressing ? 8 : 5, y: pressing ? 4 : 3)
        .animation(.spring(response: 0.32, dampingFraction: 0.74), value: pressing)
        .animation(.easeInOut(duration: 0.15), value: isWrongFlash)
        .contentShape(Rectangle())
        .allowsHitTesting(!lockedOut && !inputFrozen && !eliminated && !viewModel.isPaused)
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !lockedOut, !inputFrozen, !eliminated, !viewModel.isPaused,
                       viewModel.activePressIndex == nil || viewModel.activePressIndex == index {
                        viewModel.touchDown(index: index, at: Date())
                    }
                }
                .onEnded { _ in
                    viewModel.touchUp(index: index, at: Date())
                }
        )
    }

    private func letterBadge(_ index: Int) -> some View {
        let letters = ["A", "B", "C", "D"]
        let letter = index < letters.count ? letters[index] : "?"
        return Text(letter)
            .font(.caption.weight(.heavy))
            .foregroundStyle(Color.appBackground)
            .frame(width: 28, height: 28)
            .background(Circle().fill(Color.appPrimary))
    }

    private func borderColors(pressing: Bool, wrongFlash: Bool, lockedOut: Bool, eliminated: Bool) -> [Color] {
        if eliminated {
            return [Color.appTextSecondary.opacity(0.25), Color.appTextSecondary.opacity(0.12)]
        }
        if wrongFlash {
            return [Color.red.opacity(0.95), Color.red.opacity(0.45)]
        }
        if pressing {
            return [Color.appAccent.opacity(0.95), Color.appPrimary.opacity(0.65)]
        }
        if lockedOut {
            return [Color.appTextSecondary.opacity(0.2), Color.appTextSecondary.opacity(0.1)]
        }
        return [Color.appAccent.opacity(0.38), Color.appPrimary.opacity(0.2)]
    }

    private func autoFinalizeHold(at date: Date) {
        guard !viewModel.isPaused else { return }
        guard let began = viewModel.pressBegan, let idx = viewModel.activePressIndex else { return }
        guard date.timeIntervalSince(began) >= viewModel.holdCommitSeconds else { return }
        viewModel.completeHold(at: idx, at: date)
    }

    private func startSession() {
        terminalHandled = false
        sessionStart = Date()
        viewModel.configure(levelIndex: activeLevel, difficulty: difficulty)
        viewModel.start()
    }

    private func handlePhase(_ phase: SwipeStarsViewModel.Phase) {
        guard !showResult else { return }
        switch phase {
        case .failed:
            guard !terminalHandled else { return }
            terminalHandled = true
            presentFailure()
        case let .succeeded(avg):
            guard !terminalHandled else { return }
            terminalHandled = true
            presentSuccess(avg: avg)
        default:
            break
        }
    }

    private func presentFailure() {
        let unlockedBefore = Set(AchievementDefinition.all.filter { $0.isUnlocked(progress) }.map(\.id))
        let seconds = viewModel.sessionDuration(forStart: sessionStart)
        progress.recordLevelAttempt(sessionSeconds: seconds)
        progress.clearStreakAfterFailure()
        let unlockedAfter = Set(AchievementDefinition.all.filter { $0.isUnlocked(progress) }.map(\.id))
        let fresh = AchievementDefinition.all.filter { unlockedAfter.contains($0.id) && !unlockedBefore.contains($0.id) }.map(\.title)

        success = false
        resultStars = 0
        metricTitle = "Avg response"
        metricValue = "—"
        newAchievements = fresh
        withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) {
            showResult = true
        }
    }

    private func presentSuccess(avg: Double) {
        let unlockedBefore = Set(AchievementDefinition.all.filter { $0.isUnlocked(progress) }.map(\.id))
        let seconds = viewModel.sessionDuration(forStart: sessionStart)
        progress.recordLevelAttempt(sessionSeconds: seconds)
        let earned = viewModel.starRating(avgResponse: avg)
        let capped = viewModel.cappedStarsIfHintUsed(earned)
        progress.applyLevelVictory(
            activity: .swipeStars,
            difficulty: difficulty,
            levelIndex: activeLevel,
            earnedStars: capped
        )
        progress.registerStreakAfterVictory()
        let unlockedAfter = Set(AchievementDefinition.all.filter { $0.isUnlocked(progress) }.map(\.id))
        let fresh = AchievementDefinition.all.filter { unlockedAfter.contains($0.id) && !unlockedBefore.contains($0.id) }.map(\.title)

        success = true
        resultStars = capped
        metricTitle = "Avg response time"
        metricValue = String(format: "%.2fs", avg)
        newAchievements = fresh
        withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) {
            showResult = true
        }
    }

    private func restartLevel() {
        AppFeedback.tap()
        withAnimation { showResult = false }
        startSession()
    }

    private func advanceLevel() {
        AppFeedback.majorAction()
        guard activeLevel < GameProgressLayout.lastLevelIndex else { return }
        activeLevel += 1
        withAnimation { showResult = false }
        startSession()
    }
}

private struct StarsQuestionTimerBar: View {
    let secondsLeft: TimeInterval
    let fill: CGFloat
    let limitSeconds: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Question timer", systemImage: "bolt.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.appTextSecondary)
                    .labelStyle(.titleAndIcon)
                    .tint(Color.appAccent.opacity(0.85))
                Spacer()
                Text("\(Int(ceil(max(0, secondsLeft))))s · max \(limitSeconds)s")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.appAccent)
                    .monospacedDigit()
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.appBackground.opacity(0.55))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [Color.appAccent.opacity(0.95), Color.appPrimary.opacity(0.75)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(10, geo.size.width * min(1, fill)))
                        .animation(.easeInOut(duration: 0.1), value: fill)
                }
            }
            .frame(height: 9)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.appSurface.opacity(0.55))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.appAccent.opacity(0.14), lineWidth: 1)
        )
    }
}
