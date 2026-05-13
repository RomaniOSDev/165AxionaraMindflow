//
//  AchievementsView.swift
//  165AxionaraMindflow
//

import SwiftUI

struct AchievementsView: View {
    @EnvironmentObject private var progress: AppProgressStore

    private let columns = [
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14)
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                LayeredBackground()
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        MindflowCard(cornerRadius: 22, padding: 16) {
                            HStack(spacing: 14) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(
                                            LinearGradient(
                                                colors: [Color.appPrimary.opacity(0.35), Color.appAccent.opacity(0.2)],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            )
                                        )
                                        .frame(width: 52, height: 52)
                                    Image(systemName: "medal.fill")
                                        .font(.title2.weight(.bold))
                                        .foregroundStyle(Color.appPrimary)
                                }
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Trophies")
                                        .font(.headline.weight(.bold))
                                        .foregroundStyle(Color.appTextPrimary)
                                    let n = AchievementDefinition.all.filter { $0.isUnlocked(progress) }.count
                                    Text("\(n) of \(AchievementDefinition.all.count) unlocked")
                                        .font(.subheadline)
                                        .foregroundStyle(Color.appTextSecondary)
                                }
                                Spacer()
                            }
                        }

                        LazyVGrid(columns: columns, spacing: 14) {
                            ForEach(AchievementDefinition.all) { achievement in
                                AchievementBadgeCard(
                                    systemImage: achievement.systemImage,
                                    title: achievement.title,
                                    detail: achievement.description,
                                    unlocked: achievement.isUnlocked(progress)
                                )
                            }
                        }
                    }
                    .padding(20)
                    .padding(.bottom, 96)
                }
                .scrollIndicators(.hidden)
                .navigationTitle("Achievements")
                .navigationBarTitleDisplayMode(.large)
                .toolbarBackground(.hidden, for: .navigationBar)
                .background(Color.clear)
            }
        }
        .background(Color.clear)
    }
}

private struct AchievementBadgeCard: View {
    let systemImage: String
    let title: String
    let detail: String
    let unlocked: Bool
    @State private var previousUnlocked = false
    @State private var glow = false

    var body: some View {
        MindflowCard(cornerRadius: 20, padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: unlocked
                                    ? [Color.appPrimary.opacity(0.35), Color.appAccent.opacity(0.12)]
                                    : [Color.appBackground.opacity(0.45), Color.appBackground.opacity(0.28)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(height: 100)
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(
                                    Color.appAccent.opacity(unlocked ? 0.55 : 0.2),
                                    lineWidth: unlocked ? 1.5 : 1
                                )
                        )
                        .shadow(color: glow ? Color.appAccent.opacity(0.35) : .clear, radius: glow ? 10 : 0)

                    Image(systemName: unlocked ? systemImage : "lock.fill")
                        .font(.system(size: 40, weight: .bold))
                        .foregroundStyle(
                            unlocked
                                ? Color.appPrimary
                                : Color.appTextSecondary.opacity(0.55)
                        )
                        .scaleEffect(glow ? 1.06 : 1)
                }

                Text(title)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(Color.appTextPrimary)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)

                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(Color.appTextSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .scaleEffect(unlocked ? 1 : 0.97)
        .animation(.spring(response: 0.45, dampingFraction: 0.68), value: unlocked)
        .onAppear {
            previousUnlocked = unlocked
        }
        .onChange(of: unlocked) { newValue in
            if newValue, newValue != previousUnlocked {
                previousUnlocked = newValue
                withAnimation(.spring(response: 0.4, dampingFraction: 0.65)) {
                    glow = true
                }
                AppFeedback.success()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                    glow = false
                }
            } else {
                previousUnlocked = newValue
            }
        }
    }
}
