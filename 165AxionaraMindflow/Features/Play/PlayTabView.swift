//
//  PlayTabView.swift
//  165AxionaraMindflow
//

import SwiftUI

struct PlayTabView: View {
    @EnvironmentObject private var progress: AppProgressStore
    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                LayeredBackground()
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        playHeroCard

                        MindflowSectionHeader(
                            title: "Activities",
                            subtitle: "Each mode trains reflexes and recall differently."
                        )

                        ZStack {
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .fill(Color.appSurface.opacity(0.35))
                            PlayCanvasBackdrop()
                                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        }
                        .frame(height: 148)
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .strokeBorder(Color.appAccent.opacity(0.18), lineWidth: 1)
                        )

                        VStack(spacing: 14) {
                            ForEach(ActivityIdentifier.allCases) { activity in
                                NavigationLink(value: activity) {
                                    ActivityPlayCell(activity: activity)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(20)
                    .padding(.bottom, 96)
                }
                .scrollIndicators(.hidden)
                .navigationBarTitleDisplayMode(.inline)
                .toolbarBackground(.hidden, for: .navigationBar)
                .toolbar {
                    ToolbarItem(placement: .principal) {
                        Text("Mindflow")
                            .font(.headline.weight(.bold))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [Color.appPrimary, Color.appAccent],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                    }
                }
                .navigationDestination(for: ActivityIdentifier.self) { activity in
                    ActivityLevelSelectView(activity: activity)
                }
            }
        }
    }

    private var playHeroCard: some View {
        MindflowCard(cornerRadius: 22, padding: 18) {
            VStack(alignment: .leading, spacing: 14) {
                Text("Train fast. Answer sharper.")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Color.appTextPrimary)

                Text("Pick an activity and climb through \(GameProgressLayout.levelsPerDifficulty) handcrafted levels.")
                    .font(.subheadline)
                    .foregroundStyle(Color.appTextSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 10) {
                    heroChip(
                        icon: "star.fill",
                        title: "\(progress.totalStarsEarned)",
                        caption: "Stars"
                    )
                    heroChip(
                        icon: "flame.fill",
                        title: "\(progress.streakCount)",
                        caption: "Streak"
                    )
                    heroChip(
                        icon: "clock.fill",
                        title: progress.formattedPlayTime(),
                        caption: "Played"
                    )
                }
            }
        }
    }

    private func heroChip(icon: String, title: String, caption: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.appAccent)
                Text(title)
                    .font(.subheadline.weight(.heavy))
                    .foregroundStyle(Color.appTextPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Text(caption.uppercased())
                .font(.caption2.weight(.bold))
                .foregroundStyle(Color.appTextSecondary.opacity(0.85))
                .tracking(0.4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.appBackground.opacity(0.4))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.appPrimary.opacity(0.15), lineWidth: 1)
        )
    }
}

private struct ActivityPlayCell: View {
    let activity: ActivityIdentifier

    var body: some View {
        MindflowCard(cornerRadius: 20, padding: 16) {
            HStack(alignment: .center, spacing: 16) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: activity.accentGradient,
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 58, height: 58)

                    Image(systemName: activity.symbolName)
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundStyle(Color.appBackground)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(activity.title)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(Color.appTextPrimary)
                    Text(activity.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(Color.appTextSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .lineLimit(3)
                }
                Spacer(minLength: 8)

                Image(systemName: "chevron.right.circle.fill")
                    .font(.title2)
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(Color.appAccent, Color.appSurface.opacity(0.5))
            }
        }
    }
}

private struct PlayCanvasBackdrop: View {
    @State private var phase: CGFloat = 0

    var body: some View {
        Canvas { context, size in
            let cols = 8
            let rows = 5
            for row in 0 ..< rows {
                for col in 0 ..< cols {
                    let x = CGFloat(col) / CGFloat(max(cols - 1, 1)) * size.width
                    let y = CGFloat(row) / CGFloat(max(rows - 1, 1)) * size.height
                    let wave = sin(phase + CGFloat(col) * 0.4) * 5
                    let rect = CGRect(x: x + wave, y: y, width: 3, height: 3)
                    context.fill(Path(ellipseIn: rect), with: .color(Color.appAccent.opacity(0.14)))
                }
            }
        }
        .onAppear {
            withAnimation(.linear(duration: 5).repeatForever(autoreverses: false)) {
                phase = 12
            }
        }
    }
}
