//
//  QuizSwipeView.swift
//  165AxionaraMindflow
//

import SwiftUI

struct QuizSwipeView: View {
    let levelIndex: Int
    let difficulty: DifficultyLevel

    @EnvironmentObject private var progress: AppProgressStore
    @Environment(\.dismiss) private var dismiss

    @StateObject private var viewModel = QuizSwipeViewModel()

    @State private var sessionStart = Date()
    @State private var showResult = false
    @State private var success = false
    @State private var resultStars = 0
    @State private var metricTitle = ""
    @State private var metricValue = ""
    @State private var newAchievements: [String] = []
    @State private var activeLevel = 0
    @State private var buttonScales: [CGFloat] = [1, 1, 1]
    @State private var terminalHandled = false

    var body: some View {
        ZStack {
            LayeredBackground()

            if !viewModel.items.isEmpty, viewModel.questionIndex < viewModel.items.count {
                let item = viewModel.items[viewModel.questionIndex]
                TimelineView(.animation(minimumInterval: 0.04, paused: showResult || viewModel.isPaused)) { timeline in
                    ScrollView {
                        quizLayout(item: item, now: timeline.date)
                            .padding(.horizontal, 18)
                            .padding(.top, 12)
                            .padding(.bottom, 28)
                    }
                    .scrollIndicators(.hidden)
                    .onChange(of: timeline.date) { newDate in
                        viewModel.tick(now: newDate)
                    }
                }
                .id(viewModel.questionIndex)
                .transition(
                    .asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal: .move(edge: .leading).combined(with: .opacity)
                    )
                )
                .animation(.easeInOut(duration: 0.35), value: viewModel.questionIndex)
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

            if viewModel.isPaused, !showResult {
                pauseOverlay
            }
        }
        .navigationBarBackButtonHidden(showResult)
        .onAppear {
            activeLevel = levelIndex
            beginSession()
        }
        .onChange(of: viewModel.phase) { phase in
            handlePhase(phase)
        }
        .onChange(of: viewModel.questionIndex) { _ in
            buttonScales = [1, 1, 1]
        }
    }

    private func beginSession() {
        terminalHandled = false
        sessionStart = Date()
        viewModel.configure(levelIndex: activeLevel, difficulty: difficulty)
        viewModel.startLevel()
    }

    @ViewBuilder
    private func quizLayout(item: TriviaItem, now: Date) -> some View {
        let timing = viewModel.timingSnapshot(now: now)
        let aggregateLeft = timing.map { max(0, $0.aggregateLimit - $0.aggregateElapsed) } ?? 90
        let questionLeft = timing.map { max(0, $0.questionLimit - $0.questionElapsed) } ?? 0
        let aggregateFill = timing.map {
            max(0.04, 1 - min(1, $0.aggregateElapsed / $0.aggregateLimit))
        } ?? 1
        let questionFill = timing.map {
            max(0.04, 1 - min(1, $0.questionElapsed / $0.questionLimit))
        } ?? 1

        VStack(alignment: .leading, spacing: 20) {
            headerRow
            roundAssistBar
            progressSection(
                aggregateLeft: aggregateLeft,
                questionLeft: questionLeft,
                aggregateFill: aggregateFill,
                questionFill: questionFill
            )
            questionCard(text: item.question)
            strikesRow
            answerChoices(item: item)
        }
    }

    private var headerRow: some View {
        HStack(alignment: .center) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles.rectangle.stack.fill")
                    .font(.title3)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.appPrimary, Color.appAccent],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                VStack(alignment: .leading, spacing: 2) {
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
            VStack(alignment: .trailing, spacing: 4) {
                Text("Question")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Color.appTextSecondary)
                Text("\(viewModel.questionIndex + 1) / \(max(viewModel.totalQuestions, 1))")
                    .font(.title3.weight(.heavy))
                    .foregroundStyle(Color.appAccent)
                    .monospacedDigit()
                questionStepDots
            }
        }
    }

    private var questionStepDots: some View {
        HStack(spacing: 5) {
            ForEach(0 ..< min(GameProgressLayout.questionsPerQuizRound, viewModel.totalQuestions), id: \.self) { i in
                Capsule()
                    .fill(dotColor(for: i))
                    .frame(width: i == viewModel.questionIndex ? 14 : 6, height: 6)
                    .animation(.spring(response: 0.35, dampingFraction: 0.72), value: viewModel.questionIndex)
            }
        }
    }

    private func dotColor(for index: Int) -> Color {
        if index < viewModel.questionIndex {
            return Color.appPrimary
        }
        if index == viewModel.questionIndex {
            return Color.appAccent
        }
        return Color.appSurface.opacity(0.9)
    }

    private func progressSection(
        aggregateLeft: TimeInterval,
        questionLeft: TimeInterval,
        aggregateFill: CGFloat,
        questionFill: CGFloat
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            QuizTimerBar(
                title: "Round budget",
                subtitle: formatSeconds(aggregateLeft),
                fill: aggregateFill,
                gradient: [Color.appPrimary.opacity(0.85), Color.appAccent]
            )
            QuizTimerBar(
                title: "This question",
                subtitle: formatSeconds(questionLeft),
                fill: questionFill,
                gradient: [Color.appAccent, Color.appPrimary.opacity(0.7)]
            )
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.appSurface.opacity(0.55))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.appAccent.opacity(0.12), lineWidth: 1)
        )
    }

    private var roundAssistBar: some View {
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
            } else if !viewModel.hintAppliedThisLevel {
                Text("Hint removes half of wrong answers on this question. One per attempt; max \(GameProgressLayout.maxStarsWithHintUsed)★ for the level if used.")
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

    private var pauseOverlay: some View {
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
                Text("Take a breath. Round and question clocks stop until you resume. One freeze per attempt.")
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
    }

    private func formatSeconds(_ value: TimeInterval) -> String {
        let s = Int(ceil(value))
        return "\(max(0, s))s"
    }

    private func questionCard(text: String) -> some View {
        Text(text)
            .font(.title3.weight(.bold))
            .foregroundStyle(Color.appTextPrimary)
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 26)
            .padding(.horizontal, 20)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.appSurface,
                                Color.appSurface.opacity(0.88)
                            ],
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
                                Color.appPrimary.opacity(0.92),
                                Color.appAccent.opacity(0.55),
                                Color.appPrimary.opacity(0.65)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1.5
                    )
            )
            .mindflowShadow(.card)
    }

    private var strikesRow: some View {
        HStack(spacing: 6) {
            Text("Mistake streak")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color.appTextSecondary)
            HStack(spacing: 4) {
                ForEach(0 ..< 3, id: \.self) { i in
                    Circle()
                        .fill(i < viewModel.consecutiveWrong ? Color.red.opacity(0.85) : Color.appSurface.opacity(0.7))
                        .frame(width: 10, height: 10)
                        .overlay(
                            Circle()
                                .strokeBorder(Color.appTextSecondary.opacity(0.35), lineWidth: i < viewModel.consecutiveWrong ? 0 : 1)
                        )
                }
            }
            Spacer(minLength: 0)
        }
    }

    private func answerChoices(item: TriviaItem) -> some View {
        HStack(alignment: .top, spacing: 10) {
            ForEach(0 ..< 3, id: \.self) { idx in
                quizAnswerButton(item: item, index: idx)
            }
        }
    }

    private func quizAnswerButton(item: TriviaItem, index: Int) -> some View {
        let eliminated = viewModel.eliminatedAnswerIndices.contains(index)
        let isSelected = viewModel.selectedHighlight == index
        let borderColors: [Color] = {
            if eliminated {
                return [Color.appTextSecondary.opacity(0.25), Color.appTextSecondary.opacity(0.12)]
            }
            if isSelected, viewModel.highlightCorrect {
                return [Color.green.opacity(0.95), Color.green.opacity(0.55)]
            }
            if viewModel.wrongFlash, isSelected {
                return [Color.red.opacity(0.95), Color.red.opacity(0.5)]
            }
            return [Color.appAccent.opacity(0.45), Color.appPrimary.opacity(0.35)]
        }()

        return Button {
            pulseButton(index)
            viewModel.selectAnswer(index: index)
        } label: {
            VStack(spacing: 10) {
                Text(letterBadge(index))
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(Color.appBackground)
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(Color.appPrimary))
                Text(item.answers[index])
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(eliminated ? Color.appTextSecondary : Color.appTextPrimary)
                    .strikethrough(eliminated, color: Color.appTextSecondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(4)
                    .minimumScaleFactor(0.68)
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 120)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.appSurface.opacity(0.98),
                                Color.appSurface.opacity(0.82)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(
                        LinearGradient(colors: borderColors, startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: isSelected ? 3 : 1.2
                    )
            )
            .shadow(color: isSelected ? Color.appAccent.opacity(0.22) : Color.black.opacity(0.16), radius: isSelected ? 9 : 6, y: isSelected ? 4 : 3)
        }
        .scaleEffect(eliminated ? 0.96 : buttonScales[index])
        .opacity(eliminated ? 0.42 : 1)
        .disabled(eliminated || viewModel.isPaused)
        .buttonStyle(.plain)
    }

    private func letterBadge(_ index: Int) -> String {
        switch index {
        case 0: return "A"
        case 1: return "B"
        default: return "C"
        }
    }

    private func pulseButton(_ index: Int) {
        withAnimation(.spring(response: 0.25, dampingFraction: 0.65)) {
            buttonScales[index] = 1.08
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.72)) {
                buttonScales[index] = 1
            }
        }
    }

    private func handlePhase(_ phase: QuizSwipeViewModel.Phase) {
        guard !showResult else { return }
        switch phase {
        case .failed:
            guard !terminalHandled else { return }
            terminalHandled = true
            presentFailure()
        case let .succeeded(total):
            guard !terminalHandled else { return }
            terminalHandled = true
            presentSuccess(total: total)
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
        metricTitle = "Round duration"
        metricValue = "\(seconds)s"
        newAchievements = fresh
        withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) {
            showResult = true
        }
    }

    private func presentSuccess(total: TimeInterval) {
        let unlockedBefore = Set(AchievementDefinition.all.filter { $0.isUnlocked(progress) }.map(\.id))
        let seconds = viewModel.sessionDuration(forStart: sessionStart)
        progress.recordLevelAttempt(sessionSeconds: seconds)
        let rawEarned = viewModel.starRating(forSuccess: total)
        let earned = viewModel.cappedStarsIfHintUsed(rawEarned)
        progress.applyLevelVictory(
            activity: .quizSwipe,
            difficulty: difficulty,
            levelIndex: activeLevel,
            earnedStars: earned
        )
        progress.registerStreakAfterVictory()
        let unlockedAfter = Set(AchievementDefinition.all.filter { $0.isUnlocked(progress) }.map(\.id))
        let fresh = AchievementDefinition.all.filter { unlockedAfter.contains($0.id) && !unlockedBefore.contains($0.id) }.map(\.title)

        success = true
        resultStars = earned
        metricTitle = "Total time"
        metricValue = String(format: "%.1fs", total)
        newAchievements = fresh
        withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) {
            showResult = true
        }
    }

    private func restartLevel() {
        AppFeedback.tap()
        withAnimation {
            showResult = false
        }
        beginSession()
    }

    private func advanceLevel() {
        AppFeedback.majorAction()
        guard activeLevel < GameProgressLayout.lastLevelIndex else { return }
        activeLevel += 1
        withAnimation {
            showResult = false
        }
        beginSession()
    }
}

private struct QuizTimerBar: View {
    let title: String
    let subtitle: String
    let fill: CGFloat
    let gradient: [Color]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.appTextSecondary)
                Spacer()
                Text(subtitle)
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
                                colors: gradient,
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(8, geo.size.width * min(1, fill)))
                        .animation(.easeInOut(duration: 0.12), value: fill)
                }
            }
            .frame(height: 8)
        }
    }
}
