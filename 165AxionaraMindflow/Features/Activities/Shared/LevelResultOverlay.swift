//
//  LevelResultOverlay.swift
//  165AxionaraMindflow
//

import SwiftUI

struct LevelResultOverlay: View {
    let success: Bool
    let stars: Int
    let metricTitle: String
    let metricValue: String
    let showNextLevel: Bool
    let newAchievementTitles: [String]

    var onNextLevel: () -> Void
    var onRetry: () -> Void
    var onBack: () -> Void

    @State private var displayedStars = 0
    @State private var bannerOffset: CGFloat = -260
    @State private var redFlashOpacity: Double = 0

    var body: some View {
        ZStack {
            Color.black.opacity(0.55)
                .ignoresSafeArea()

            if !success {
                Color.red.opacity(redFlashOpacity)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }

            ScrollView {
                MindflowCard(cornerRadius: 24, padding: 22) {
                    VStack(spacing: 22) {
                        if success {
                            Text("Level Complete")
                                .font(.title.weight(.bold))
                                .foregroundStyle(Color.appTextPrimary)

                            HStack(spacing: 10) {
                                ForEach(0 ..< 3, id: \.self) { index in
                                    Image(systemName: index < displayedStars ? "star.fill" : "star")
                                        .font(.system(size: 36, weight: .bold))
                                        .foregroundStyle(index < displayedStars ? Color.appPrimary : Color.appTextSecondary)
                                        .shadow(color: index < displayedStars ? Color.appAccent.opacity(0.5) : .clear, radius: 8)
                                        .scaleEffect(index < displayedStars ? 1.05 : 0.94)
                                }
                            }
                            .padding(.vertical, 6)
                        } else {
                            Text("Try Again")
                                .font(.title.weight(.bold))
                                .foregroundStyle(Color.appTextPrimary)
                            Text("Keep practicing — you will clear it.")
                                .font(.body)
                                .multilineTextAlignment(.center)
                                .foregroundStyle(Color.appTextSecondary)
                        }

                        VStack(spacing: 6) {
                            Text(metricTitle.uppercased())
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Color.appTextSecondary)
                            Text(metricValue)
                                .font(.largeTitle.weight(.heavy))
                                .foregroundStyle(Color.appAccent)
                                .minimumScaleFactor(0.5)
                                .lineLimit(1)
                        }
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(Color.appBackground.opacity(0.42))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(Color.appPrimary.opacity(0.2), lineWidth: 1)
                        )

                        VStack(spacing: 12) {
                            if success, showNextLevel {
                                Button {
                                    AppFeedback.majorAction()
                                    onNextLevel()
                                } label: {
                                    label("Next Level", primary: true)
                                }
                                .buttonStyle(.plain)
                            }

                            if success {
                                Button {
                                    AppFeedback.tap()
                                    onRetry()
                                } label: {
                                    label("Retry", primary: false)
                                }
                                .buttonStyle(.plain)
                            } else {
                                Button {
                                    AppFeedback.majorAction()
                                    onRetry()
                                } label: {
                                    label("Try Again", primary: true)
                                }
                                .buttonStyle(.plain)
                            }

                            Button {
                                AppFeedback.tap()
                                onBack()
                            } label: {
                                label("Back to Levels", primary: false)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.bottom, 4)
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(20)
                .padding(.bottom, 24)
            }

            VStack {
                if success, !newAchievementTitles.isEmpty {
                    VStack(spacing: 6) {
                        Text("Achievement unlocked")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.appTextSecondary)
                        ForEach(newAchievementTitles, id: \.self) { title in
                            Text(title)
                                .font(.headline)
                                .foregroundStyle(Color.appTextPrimary)
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color.appSurface.opacity(0.98), Color.appPrimary.opacity(0.12)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(
                                LinearGradient(
                                    colors: [Color.appPrimary, Color.appAccent.opacity(0.5)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                ),
                                lineWidth: 1.5
                            )
                    )
                    .padding(.horizontal, 18)
                    .offset(y: bannerOffset)
                }
                Spacer()
            }
            .padding(.top, 12)
        }
        .onAppear {
            handleAppear()
        }
    }

    private func label(_ title: String, primary: Bool) -> some View {
        Text(title)
            .font(.headline)
            .foregroundStyle(primary ? Color.appBackground : Color.appTextPrimary)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(
                        Group {
                            if primary {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [Color.appPrimary, Color.appAccent.opacity(0.88)],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                            } else {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(Color.appBackground.opacity(0.55))
                            }
                        }
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Color.appAccent.opacity(primary ? 0 : 0.28), lineWidth: 1)
                    )
    }

    private func handleAppear() {
        if success {
            AppFeedback.success()
            AppSounds.success()
        } else {
            AppFeedback.error()
            AppSounds.failure()
            redFlashOpacity = 0
            withAnimation(.easeInOut(duration: 0.15)) {
                redFlashOpacity = 0.6
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                withAnimation(.easeInOut(duration: 0.15)) {
                    redFlashOpacity = 0
                }
            }
        }

        guard success else { return }
        displayedStars = 0
        for index in 0 ..< min(stars, 3) {
            let delay = 0.15 * Double(index)
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                    displayedStars = index + 1
                }
                AppFeedback.success()
            }
        }

        if !newAchievementTitles.isEmpty {
            withAnimation(.easeInOut(duration: 2.0)) {
                bannerOffset = 12
            }
        }
    }
}
