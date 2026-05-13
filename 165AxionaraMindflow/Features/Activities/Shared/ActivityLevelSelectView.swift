//
//  ActivityLevelSelectView.swift
//  165AxionaraMindflow
//

import SwiftUI

struct ActivityLevelSelectView: View {
    let activity: ActivityIdentifier
    @EnvironmentObject private var progress: AppProgressStore
    @State private var difficulty: DifficultyLevel

    init(activity: ActivityIdentifier, initialDifficulty: DifficultyLevel? = nil) {
        self.activity = activity
        _difficulty = State(initialValue: initialDifficulty ?? .easy)
    }

    private var clearedLevels: Int {
        (0 ..< GameProgressLayout.levelsPerDifficulty).filter { idx in
            progress.stars(for: activity, difficulty: difficulty, levelIndex: idx) >= 1
        }.count
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                MindflowCard(cornerRadius: 20, padding: 16) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .center, spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(
                                        LinearGradient(
                                            colors: activity.accentGradient,
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .frame(width: 48, height: 48)
                                Image(systemName: activity.symbolName)
                                    .font(.title3.weight(.semibold))
                                    .foregroundStyle(Color.appBackground)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text(activity.title)
                                    .font(.headline.weight(.bold))
                                    .foregroundStyle(Color.appTextPrimary)
                                Text("\(clearedLevels)/\(GameProgressLayout.levelsPerDifficulty) levels cleared on \(difficulty.title)")
                                    .font(.caption)
                                    .foregroundStyle(Color.appTextSecondary)
                            }
                            Spacer()
                        }

                        FlowDifficultyPicker(selection: $difficulty)
                    }
                }

                MindflowSectionHeader(
                    title: "Levels",
                    subtitle: "Unlock the next stage by earning any star on the current one."
                )

                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: 14),
                        GridItem(.flexible(), spacing: 14)
                    ],
                    spacing: 14
                ) {
                    ForEach(0 ..< GameProgressLayout.levelsPerDifficulty, id: \.self) { levelIndex in
                        let stars = progress.stars(for: activity, difficulty: difficulty, levelIndex: levelIndex)
                        let locked = !progress.isLevelUnlocked(activity: activity, difficulty: difficulty, levelIndex: levelIndex)
                        NavigationLink {
                            destination(levelIndex: levelIndex)
                        } label: {
                            LevelGridCell(
                                level: levelIndex + 1,
                                stars: stars,
                                locked: locked,
                                accent: activity.accentGradient
                            )
                        }
                        .buttonStyle(.plain)
                        .disabled(locked)
                        .opacity(locked ? 0.5 : 1)
                    }
                }
            }
            .padding(20)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        .background(Color.clear)
        .navigationTitle(activity.title)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            progress.noteBrowsedLevelPicker(activity: activity, difficulty: difficulty)
        }
        .onChange(of: difficulty) { _, newValue in
            progress.noteBrowsedLevelPicker(activity: activity, difficulty: newValue)
        }
    }

    @ViewBuilder
    private func destination(levelIndex: Int) -> some View {
        switch activity {
        case .quizSwipe:
            QuizSwipeView(levelIndex: levelIndex, difficulty: difficulty)
        case .swipeQuest:
            SwipeQuestView(levelIndex: levelIndex, difficulty: difficulty)
        case .swipeStars:
            SwipeStarsView(levelIndex: levelIndex, difficulty: difficulty)
        }
    }
}

private struct LevelGridCell: View {
    let level: Int
    let stars: Int
    let locked: Bool
    let accent: [Color]

    private var starRatio: CGFloat {
        CGFloat(stars) / 3.0
    }

    private var ringStroke: LinearGradient {
        LinearGradient(
            colors: [
                accent.first ?? Color.appPrimary,
                accent.last ?? Color.appAccent
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                ZStack {
                    Circle()
                        .stroke(Color.appBackground.opacity(0.5), lineWidth: 3)
                        .frame(width: 44, height: 44)
                    Circle()
                        .trim(from: 0, to: locked ? 0 : starRatio)
                        .stroke(
                            ringStroke,
                            style: StrokeStyle(lineWidth: 3, lineCap: .round)
                        )
                        .frame(width: 44, height: 44)
                        .rotationEffect(.degrees(-90))
                    Text("\(level)")
                        .font(.title2.weight(.heavy))
                        .foregroundStyle(locked ? Color.appTextSecondary : Color.appTextPrimary)
                }

                Spacer()

                if locked {
                    Image(systemName: "lock.fill")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Color.appTextSecondary)
                        .padding(8)
                        .background(
                            Circle()
                                .fill(Color.appBackground.opacity(0.45))
                        )
                } else if stars >= 3 {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.title3)
                        .foregroundStyle(Color.appPrimary)
                        .symbolRenderingMode(.hierarchical)
                }
            }

            HStack(spacing: 5) {
                ForEach(0 ..< 3, id: \.self) { index in
                    Image(systemName: index < stars ? "star.fill" : "star")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(
                            index < stars
                                ? Color.appPrimary
                                : Color.appTextSecondary.opacity(0.4)
                        )
                }
                Spacer()
                Text(locked ? "Locked" : "\(stars)/3 ★")
                    .font(.caption2.weight(.heavy))
                    .foregroundStyle(Color.appTextSecondary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                Capsule()
                    .fill(Color.appBackground.opacity(0.38))
            )

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.appBackground.opacity(0.45))
                    Capsule()
                        .fill(
                            LinearGradient(colors: accent, startPoint: .leading, endPoint: .trailing)
                        )
                        .frame(width: max(8, geo.size.width * starRatio))
                }
            }
            .frame(height: 6)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.appSurface.opacity(locked ? 0.72 : 0.95),
                            Color.appSurface.opacity(locked ? 0.55 : 0.82)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            accent.first?.opacity(locked ? 0.15 : 0.45) ?? Color.appPrimary.opacity(0.3),
                            Color.appAccent.opacity(locked ? 0.1 : 0.25)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .mindflowShadow(locked ? .inset : .card)
    }
}
