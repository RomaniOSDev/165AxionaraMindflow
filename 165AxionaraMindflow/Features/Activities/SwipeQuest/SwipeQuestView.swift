//
//  SwipeQuestView.swift
//  165AxionaraMindflow
//

import SwiftUI

struct SwipeQuestView: View {
    let levelIndex: Int
    let difficulty: DifficultyLevel

    @EnvironmentObject private var progress: AppProgressStore
    @Environment(\.dismiss) private var dismiss

    @StateObject private var viewModel = SwipeQuestViewModel()

    @State private var sessionStart = Date()
    @State private var showResult = false
    @State private var success = false
    @State private var resultStars = 0
    @State private var metricTitle = ""
    @State private var metricValue = ""
    @State private var newAchievements: [String] = []
    @State private var activeLevel = 0
    @State private var terminalHandled = false
    @State private var dragAnchors: [Int: CGFloat] = [:]

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        ZStack {
            LayeredBackground()

            TimelineView(.animation(minimumInterval: 0.05, paused: showResult || viewModel.isPaused)) { timeline in
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        headerSection(now: timeline.date)
                        instructionCard
                        LazyVGrid(columns: columns, spacing: 14) {
                            ForEach(viewModel.cells) { cell in
                                SwipeQuestCellView(
                                    cell: cell,
                                    viewModel: viewModel,
                                    dragAnchors: $dragAnchors
                                )
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 36)
                }
                .scrollIndicators(.hidden)
                .onChange(of: timeline.date) { newDate in
                    viewModel.tick(now: newDate)
                }
            }

            if viewModel.isPaused, !showResult {
                pauseOverlay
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

    private func headerSection(now: Date) -> some View {
        let timing = viewModel.roundTiming(now: now)
        let remaining = timing.map { max(0, $0.limit - $0.elapsed) } ?? 60
        let fill = timing.map { max(0.05, 1 - min(1, $0.elapsed / $0.limit)) } ?? 1
        let tol = Int(viewModel.alignmentTolerance.rounded())

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                HStack(spacing: 10) {
                    Image(systemName: "square.grid.3x3.fill")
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
                    Text("Aligned")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Color.appTextSecondary)
                    Text("\(viewModel.lockedCount) / \(max(viewModel.totalCells, 1))")
                        .font(.title3.weight(.heavy))
                        .foregroundStyle(Color.appAccent)
                        .monospacedDigit()
                        .animation(.spring(response: 0.35, dampingFraction: 0.78), value: viewModel.lockedCount)
                    miniLockDots
                }
            }

            QuestTimerRibbon(
                secondsLeft: remaining,
                fill: fill
            )

            HStack(spacing: 6) {
                Image(systemName: "scope")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.appPrimary)
                Text("Alignment window ±\(tol) pt on this difficulty.")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Color.appTextSecondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.appSurface.opacity(0.55))
            )

            questAssistBar
        }
    }

    private var questAssistBar: some View {
        let hintAllowed = progress.hintUnlockedByStars

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Button {
                    AppFeedback.tap()
                    if viewModel.isPaused {
                        viewModel.resumeRound(at: Date())
                    } else {
                        viewModel.pauseRound(at: Date())
                    }
                } label: {
                    Label(
                        viewModel.isPaused ? "Resume" : "Freeze",
                        systemImage: viewModel.isPaused ? "play.fill" : "pause.fill"
                    )
                    .font(.caption.weight(.semibold))
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.appPrimary)
                .disabled(viewModel.freezesRemaining == 0 && !viewModel.isPaused)

                Button {
                    AppFeedback.tap()
                    _ = viewModel.useHint(careerStars: progress.totalStarsEarned)
                } label: {
                    Label("Hint", systemImage: "lightbulb.fill")
                        .font(.caption.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(Color.appAccent)
                .disabled(!hintAllowed || viewModel.hintAppliedThisLevel || viewModel.isPaused)
            }
            Text(
                hintAllowed
                    ? "One hint per round reveals the target lane and grants a one-time wider snap. Caps stars to \(GameProgressLayout.maxStarsWithHintUsed)★ if used."
                    : "Hint unlocks after \(GameProgressLayout.minCareerStarsForHint) career ★."
            )
            .font(.caption2)
            .foregroundStyle(Color.appTextSecondary)
            if viewModel.easeNextFinalize {
                Text("Easier snap is armed for your next align attempt.")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Color.appAccent)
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
                Text("Round clock stops until you resume. One freeze per attempt.")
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

    private var miniLockDots: some View {
        HStack(spacing: 4) {
            ForEach(0 ..< min(9, viewModel.totalCells), id: \.self) { i in
                let locked = i < viewModel.lockedCount
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(locked ? Color.appPrimary : Color.appSurface.opacity(0.85))
                    .frame(width: locked ? 10 : 6, height: 6)
                    .animation(.spring(response: 0.3, dampingFraction: 0.75), value: viewModel.lockedCount)
            }
        }
    }

    private var instructionCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "hand.draw.fill")
                .font(.title3)
                .foregroundStyle(Color.appAccent)
            VStack(alignment: .leading, spacing: 4) {
                Text("Swipe the answer strip")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Color.appTextPrimary)
                Text("Drag horizontally until the correct choice sits in the window. Lock all nine before time runs out.")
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

    private func startSession() {
        terminalHandled = false
        dragAnchors = [:]
        sessionStart = Date()
        viewModel.configure(levelIndex: activeLevel, difficulty: difficulty)
        viewModel.start()
    }

    private func handlePhase(_ phase: SwipeQuestViewModel.Phase) {
        guard !showResult else { return }
        switch phase {
        case .failed:
            guard !terminalHandled else { return }
            terminalHandled = true
            presentFailure()
        case let .succeeded(elapsed):
            guard !terminalHandled else { return }
            terminalHandled = true
            presentSuccess(elapsed: elapsed)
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
        metricTitle = "Time used"
        metricValue = "\(seconds)s"
        newAchievements = fresh
        withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) {
            showResult = true
        }
    }

    private func presentSuccess(elapsed: TimeInterval) {
        let unlockedBefore = Set(AchievementDefinition.all.filter { $0.isUnlocked(progress) }.map(\.id))
        let seconds = viewModel.sessionDuration(forStart: sessionStart)
        progress.recordLevelAttempt(sessionSeconds: seconds)
        let earned = viewModel.starRating(elapsed: elapsed)
        let capped = viewModel.cappedStarsIfHintUsed(earned)
        progress.applyLevelVictory(
            activity: .swipeQuest,
            difficulty: difficulty,
            levelIndex: activeLevel,
            earnedStars: capped
        )
        progress.registerStreakAfterVictory()
        let unlockedAfter = Set(AchievementDefinition.all.filter { $0.isUnlocked(progress) }.map(\.id))
        let fresh = AchievementDefinition.all.filter { unlockedAfter.contains($0.id) && !unlockedBefore.contains($0.id) }.map(\.title)

        success = true
        resultStars = capped
        metricTitle = "Time to finish"
        metricValue = String(format: "%.1fs", elapsed)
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

private struct QuestTimerRibbon: View {
    let secondsLeft: TimeInterval
    let fill: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Round time", systemImage: "timer")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.appTextSecondary)
                    .labelStyle(.titleAndIcon)
                    .tint(Color.appAccent.opacity(0.8))
                Spacer()
                Text("\(Int(ceil(max(0, secondsLeft))))s left")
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
                                colors: [Color.appPrimary.opacity(0.9), Color.appAccent],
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
                .strokeBorder(Color.appAccent.opacity(0.15), lineWidth: 1)
        )
    }
}

private struct SwipeQuestCellView: View {
    let cell: SwipeQuestCell
    @ObservedObject var viewModel: SwipeQuestViewModel
    @Binding var dragAnchors: [Int: CGFloat]

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let displayOffset = cell.isLocked
                ? SwipeQuestViewModel.targetOffset(correctIndex: cell.correctIndex, width: width)
                : cell.dragOffset

            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 8) {
                    Text("\(cell.id + 1)")
                        .font(.caption2.weight(.heavy))
                        .foregroundStyle(cell.isLocked ? Color.appBackground : Color.appTextPrimary)
                        .frame(width: 24, height: 24)
                        .background(
                            Circle()
                                .fill(
                                    cell.isLocked
                                        ? LinearGradient(colors: [Color.appPrimary, Color.appAccent], startPoint: .top, endPoint: .bottom)
                                        : LinearGradient(colors: [Color.appSurface, Color.appSurface.opacity(0.9)], startPoint: .top, endPoint: .bottom)
                                )
                        )
                        .overlay(
                            Circle()
                                .strokeBorder(Color.appAccent.opacity(cell.isLocked ? 0 : 0.35), lineWidth: 1)
                        )

                    Text(cell.question)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.appTextPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .lineLimit(5)
                        .minimumScaleFactor(0.78)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    if cell.isLocked {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.body)
                            .foregroundStyle(Color.appPrimary)
                            .symbolRenderingMode(.hierarchical)
                            .transition(.scale.combined(with: .opacity))
                    }
                }

                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.appBackground.opacity(0.35))

                    if viewModel.revealCorrectLanes {
                        HStack(spacing: 0) {
                            ForEach(0 ..< 3, id: \.self) { lane in
                                Rectangle()
                                    .fill(lane == cell.correctIndex ? Color.appPrimary.opacity(0.28) : Color.clear)
                                    .frame(width: width / 3, height: 68)
                            }
                        }
                        .allowsHitTesting(false)
                    }

                    HStack(spacing: 0) {
                        ForEach(0 ..< 3, id: \.self) { index in
                            Text(cell.answers[index])
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(Color.appTextPrimary)
                                .multilineTextAlignment(.center)
                                .frame(width: width, height: 68, alignment: .center)
                                .lineLimit(4)
                                .minimumScaleFactor(0.62)
                                .padding(.horizontal, 6)
                        }
                    }
                    .offset(x: displayOffset)
                    .frame(width: width, height: 68, alignment: .leading)
                    .clipped()

                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    Color.appAccent.opacity(0.82),
                                    Color.appPrimary.opacity(0.55),
                                    Color.appAccent.opacity(0.45)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: cell.isLocked ? 2 : 1.2
                        )
                        .allowsHitTesting(false)

                    if !cell.isLocked {
                        HStack {
                            Image(systemName: "chevron.left")
                            Spacer()
                            Image(systemName: "chevron.right")
                        }
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Color.appTextSecondary.opacity(0.45))
                        .padding(.horizontal, 4)
                        .allowsHitTesting(false)
                    }
                }
                .frame(height: 68)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            guard !viewModel.isPaused else { return }
                            guard !cell.isLocked else { return }
                            if dragAnchors[cell.id] == nil {
                                let current = viewModel.cells.first(where: { $0.id == cell.id })?.dragOffset ?? 0
                                dragAnchors[cell.id] = current
                            }
                            let base = dragAnchors[cell.id] ?? 0
                            let next = base + value.translation.width
                            viewModel.updateOffset(cellID: cell.id, offset: next, width: width)
                        }
                        .onEnded { _ in
                            guard !viewModel.isPaused else { return }
                            guard !cell.isLocked else { return }
                            dragAnchors[cell.id] = nil
                            viewModel.finalizeDrag(cellID: cell.id, width: width)
                        }
                )
            }
            .padding(11)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.appSurface.opacity(0.98),
                                Color.appSurface.opacity(0.82)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: cell.isLocked
                                ? [Color.appPrimary.opacity(0.75), Color.appAccent.opacity(0.5)]
                                : [Color.appAccent.opacity(0.22), Color.appPrimary.opacity(0.12)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .mindflowShadow(.card)
            .animation(.spring(response: 0.4, dampingFraction: 0.72), value: cell.isLocked)
        }
        .frame(height: 178)
    }
}
