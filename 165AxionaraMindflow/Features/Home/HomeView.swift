//
//  HomeView.swift
//  165AxionaraMindflow
//

import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var progress: AppProgressStore
    var onOpenTrain: () -> Void
    var onOpenAchievements: () -> Void

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        switch h {
        case 5 ..< 12: return "Good morning"
        case 12 ..< 17: return "Good afternoon"
        case 17 ..< 22: return "Good evening"
        default: return "Welcome back"
        }
    }

    private var dailyTip: String {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 0
        let idx = abs(day) % Self.tips.count
        return Self.tips[idx]
    }

    private var achievementsUnlocked: Int {
        AchievementDefinition.all.filter { $0.isUnlocked(progress) }.count
    }

    private var achievementsTotal: Int {
        AchievementDefinition.all.count
    }

    var body: some View {
        NavigationStack {
            ZStack {
                LayeredBackground()
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        homeHero

                        LazyVGrid(
                            columns: [
                                GridItem(.flexible(), spacing: 12),
                                GridItem(.flexible(), spacing: 12),
                                GridItem(.flexible(), spacing: 12)
                            ],
                            spacing: 12
                        ) {
                            HomeStatTile(
                                icon: "star.fill",
                                value: "\(progress.totalStarsEarned)",
                                label: "Stars",
                                tint: Color.appPrimary
                            )
                            HomeStatTile(
                                icon: "flame.fill",
                                value: "\(progress.streakCount)",
                                label: "Streak",
                                tint: Color.appAccent
                            )
                            HomeStatTile(
                                icon: "clock.fill",
                                value: progress.formattedPlayTime(),
                                label: "Time",
                                tint: Color.appAccent.opacity(0.9)
                            )
                        }

                    if let act = progress.lastBrowsedActivity, let diff = progress.lastBrowsedDifficulty {
                        NavigationLink {
                            ActivityLevelSelectView(activity: act, initialDifficulty: diff)
                        } label: {
                            HomeResumeWidget(activity: act, difficulty: diff)
                        }
                        .buttonStyle(.plain)
                    }

                    HomeStreakFeatureCard(streak: progress.streakCount)

                    MindflowCard(cornerRadius: 20, padding: 16) {
                        HStack(alignment: .top, spacing: 14) {
                            Image(systemName: "lightbulb.max.fill")
                                .font(.title2)
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [Color.appAccent, Color.appPrimary],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Tip of the day")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(Color.appTextSecondary)
                                    .textCase(.uppercase)
                                Text(dailyTip)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(Color.appTextPrimary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 0)
                        }
                    }

                    MindflowSectionHeader(
                        title: "Training modes",
                        subtitle: "Jump in with a tap — artwork shows each vibe."
                    )

                    VStack(spacing: 14) {
                        ForEach(ActivityIdentifier.allCases) { activity in
                            NavigationLink {
                                ActivityLevelSelectView(activity: activity)
                            } label: {
                                HomeActivityTile(activity: activity)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    MindflowCard(cornerRadius: 20, padding: 16) {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Achievements")
                                        .font(.headline.weight(.bold))
                                        .foregroundStyle(Color.appTextPrimary)
                                    Text("\(achievementsUnlocked) / \(achievementsTotal) unlocked")
                                        .font(.caption)
                                        .foregroundStyle(Color.appTextSecondary)
                                }
                                Spacer()
                                Button {
                                    AppFeedback.tap()
                                    onOpenAchievements()
                                } label: {
                                    Text("Open")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(Color.appBackground)
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 8)
                                        .background(
                                            Capsule()
                                                .fill(
                                                    LinearGradient(
                                                        colors: [Color.appPrimary, Color.appAccent.opacity(0.9)],
                                                        startPoint: .leading,
                                                        endPoint: .trailing
                                                    )
                                                )
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                            GeometryReader { geo in
                                let ratio = achievementsTotal > 0
                                    ? CGFloat(achievementsUnlocked) / CGFloat(achievementsTotal)
                                    : 0
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(Color.appBackground.opacity(0.45))
                                    Capsule()
                                        .fill(
                                            LinearGradient(
                                                colors: [Color.appPrimary, Color.appAccent],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        )
                                        .frame(width: max(10, geo.size.width * ratio))
                                }
                            }
                            .frame(height: 8)
                        }
                    }

                        Button {
                            AppFeedback.majorAction()
                            onOpenTrain()
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "square.grid.2x2.fill")
                                Text("Full catalog")
                                    .font(.headline.weight(.semibold))
                                Spacer()
                                Image(systemName: "arrow.right.circle.fill")
                                    .font(.title3)
                            }
                            .foregroundStyle(Color.appBackground)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 14)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [Color.appPrimary.opacity(0.95), Color.appAccent.opacity(0.85)],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                        .padding(.bottom, 8)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 96)
                }
            }
            .scrollIndicators(.hidden)
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    HStack(spacing: 6) {
                        Image(systemName: "brain")
                            .foregroundStyle(Color.appAccent)
                        Text("Axionara")
                            .font(.headline.weight(.bold))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [Color.appTextPrimary, Color.appAccent.opacity(0.9)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                    }
                }
            }
        }
    }

    private var homeHero: some View {
        ZStack(alignment: .bottomLeading) {
            Image("HomeHeroBanner")
                .resizable()
                .scaledToFill()
                .frame(height: 200)
                .frame(maxWidth: .infinity)
                .clipped()

            LinearGradient(
                colors: [
                    Color.black.opacity(0.1),
                    Color.black.opacity(0.75)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: 10) {
                Text(greeting)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.white)
                Text("Flow state for your brain — quick drills, clear progress.")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color.white.opacity(0.88))
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    AppFeedback.tap()
                    onOpenTrain()
                } label: {
                    Label("Open catalog", systemImage: "rectangle.stack.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Color.appBackground)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(
                            Capsule()
                                .fill(Color.white.opacity(0.95))
                        )
                }
                .buttonStyle(.plain)
            }
            .padding(18)
        }
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.35), Color.appAccent.opacity(0.4)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .mindflowShadow(.floating)
    }

    private static let tips: [String] = [
        "Freeze pauses round timers once per attempt — use it before the last tricky question.",
        "Hints unlock after five career stars and remove wrong options; they cap stars for that clear.",
        "Swipe Quest: hint shows the winning lane and one easier snap — still counts as assist.",
        "Swipe Stars: long-press on a wrong tile for three seconds fails the run — lift early on the right pad.",
        "Mix difficulties — Normal and Hard sharpen timers without new trivia tricks.",
        "Streaks grow on wins; one failed level run resets the flame."
    ]
}

// MARK: - Widget tiles

private struct HomeStatTile: View {
    let icon: String
    let value: String
    let label: String
    let tint: Color

    var body: some View {
        MindflowCard(cornerRadius: 16, padding: 12, elevated: false) {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: icon)
                    .font(.body.weight(.bold))
                    .foregroundStyle(tint)
                Text(value)
                    .font(.subheadline.weight(.heavy))
                    .foregroundStyle(Color.appTextPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(label.uppercased())
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Color.appTextSecondary)
                    .tracking(0.35)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct HomeResumeWidget: View {
    let activity: ActivityIdentifier
    let difficulty: DifficultyLevel

    var body: some View {
        MindflowCard(cornerRadius: 20, padding: 14) {
            HStack(spacing: 14) {
                Image(activity.homeArtImageName)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 72, height: 72)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Color.appAccent.opacity(0.35), lineWidth: 1)
                    )
                    .opacity(0.95)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Continue")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Color.appAccent)
                        .textCase(.uppercase)
                    Text(activity.title)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(Color.appTextPrimary)
                    HStack(spacing: 6) {
                        Image(systemName: difficulty.symbolName)
                        Text(difficulty.title)
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.appTextSecondary)
                }
                Spacer()
                Image(systemName: "chevron.right.circle.fill")
                    .font(.title2)
                    .foregroundStyle(Color.appPrimary)
            }
        }
    }
}

private struct HomeStreakFeatureCard: View {
    let streak: Int

    var body: some View {
        MindflowCard(cornerRadius: 22, padding: 0) {
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Win streak")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Color.appTextSecondary)
                        .textCase(.uppercase)
                    Text("\(streak)")
                        .font(.system(size: 42, weight: .heavy, design: .rounded))
                        .foregroundStyle(Color.appTextPrimary)
                    Text(streak == 0 ? "Win a level to spark the flame." : "Keep clearing levels to grow it.")
                        .font(.caption)
                        .foregroundStyle(Color.appTextSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)

                Image("HomeStreakArt")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 130, height: 130)
                    .clipped()
            }
            .frame(minHeight: 130)
        }
    }
}

private struct HomeActivityTile: View {
    let activity: ActivityIdentifier

    var body: some View {
        HStack(spacing: 16) {
            Image(activity.homeArtImageName)
                .resizable()
                .scaledToFill()
                .frame(width: 88, height: 88)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: activity.accentGradient,
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.5
                        )
                )

            VStack(alignment: .leading, spacing: 8) {
                Text(activity.title)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(Color.appTextPrimary)
                Text(activity.subtitle)
                    .font(.caption)
                    .foregroundStyle(Color.appTextSecondary)
                    .lineLimit(2)
                HStack(spacing: 6) {
                    Image(systemName: "play.circle.fill")
                    Text("Start")
                }
                .font(.caption.weight(.bold))
                .foregroundStyle(Color.appAccent)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.body.weight(.bold))
                .foregroundStyle(Color.appTextSecondary.opacity(0.6))
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.appSurface.opacity(0.98),
                            Color.appSurface.opacity(0.78)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            activity.accentGradient.first?.opacity(0.35) ?? Color.appPrimary.opacity(0.3),
                            Color.appAccent.opacity(0.15)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .mindflowShadow(.card)
    }
}
