//
//  OnboardingView.swift
//  165AxionaraMindflow
//

import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var progress: AppProgressStore
    @State private var pageIndex = 0

    var onFinished: () -> Void

    var body: some View {
        ZStack {
            LayeredBackground()
                .ignoresSafeArea()

            VStack(spacing: 18) {
                topBar
                    .padding(.horizontal, 20)
                    .padding(.top, 12)

                TabView(selection: $pageIndex) {
                    ForEach(Array(Self.pages.enumerated()), id: \.offset) { index, page in
                        OnboardingPageView(page: page, isCurrent: index == pageIndex)
                            .padding(.horizontal, 20)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.spring(response: 0.42, dampingFraction: 0.78), value: pageIndex)

                bottomPanel
                    .padding(.horizontal, 20)
                    .padding(.bottom, 18)
            }
        }
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "brain")
                    .font(.body.weight(.bold))
                    .foregroundStyle(Color.appAccent)
                Text("Axionara Mindflow")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Color.appTextPrimary)
            }

            Spacer()

            if pageIndex < Self.pages.count - 1 {
                Button("Skip") {
                    AppFeedback.tap()
                    withAnimation(.easeInOut(duration: 0.28)) {
                        pageIndex = Self.pages.count - 1
                    }
                }
                .font(.footnote.weight(.bold))
                .foregroundStyle(Color.appTextSecondary)
                .buttonStyle(.plain)
            }
        }
    }

    private var bottomPanel: some View {
        MindflowCard(cornerRadius: 20, padding: 14, elevated: false) {
            VStack(spacing: 12) {
                HStack(spacing: 8) {
                    ForEach(0 ..< Self.pages.count, id: \.self) { index in
                        Capsule()
                            .fill(index == pageIndex ? Color.appPrimary : Color.appSurface.opacity(0.66))
                            .frame(width: index == pageIndex ? 30 : 8, height: 8)
                            .animation(.easeInOut(duration: 0.22), value: pageIndex)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .center)

                HStack(spacing: 10) {
                    if pageIndex > 0 {
                        Button {
                            AppFeedback.tap()
                            withAnimation(.easeInOut(duration: 0.25)) {
                                pageIndex -= 1
                            }
                        } label: {
                            Label("Back", systemImage: "chevron.left")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(Color.appTextPrimary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                                .background(
                                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                                        .fill(Color.appSurface.opacity(0.72))
                                )
                        }
                        .buttonStyle(ScaleButtonStyle())
                    }

                    Button(action: advance) {
                        Label(footerButtonTitle, systemImage: pageIndex == Self.pages.count - 1 ? "sparkles" : "arrow.right")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Color.appBackground)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(
                                RoundedRectangle(cornerRadius: 13, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [Color.appPrimary, Color.appAccent.opacity(0.9)],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                            )
                    }
                    .buttonStyle(ScaleButtonStyle())
                }
            }
        }
    }

    private var footerButtonTitle: String {
        pageIndex == Self.pages.count - 1 ? "Get Started" : "Next"
    }

    private func advance() {
        AppFeedback.majorAction()
        if pageIndex < Self.pages.count - 1 {
            withAnimation(.easeInOut(duration: 0.3)) {
                pageIndex += 1
            }
        } else {
            progress.markOnboardingSeen()
            onFinished()
        }
    }

    struct OnboardingPageData {
        let title: String
        let subtitle: String
        let points: [String]
        let badge: String
        let badgeColor: Color
        let illustration: OnboardingArtType
    }

    enum OnboardingArtType {
        case swipe
        case stars
        case play
    }

    private static let pages: [OnboardingPageData] = [
        OnboardingPageData(
            title: "Swipe. Focus. Decide fast.",
            subtitle: "Fast gesture gameplay with no clutter and clear feedback.",
            points: [
                "Smooth swipe controls in every activity",
                "Pause/freeze where supported",
                "Quick rounds you can finish in minutes"
            ],
            badge: "Controls",
            badgeColor: Color.appAccent,
            illustration: .swipe
        ),
        OnboardingPageData(
            title: "Grow your progress",
            subtitle: "Earn stars, build streaks and unlock harder levels.",
            points: [
                "Track stars, streak and total play time",
                "Hints unlock with career stars",
                "Achievements reward consistency"
            ],
            badge: "Progress",
            badgeColor: Color.appPrimary,
            illustration: .stars
        ),
        OnboardingPageData(
            title: "Ready to train?",
            subtitle: "Open Home, pick a mode and start your first run.",
            points: [
                "Three activities with different pacing",
                "Level-based structure by difficulty",
                "Daily content mixing for variety"
            ],
            badge: "Start",
            badgeColor: Color.appAccent,
            illustration: .play
        )
    ]
}

private struct OnboardingPageView: View {
    let page: OnboardingView.OnboardingPageData
    let isCurrent: Bool
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 18) {
            illustration
                .frame(height: 210)
                .frame(maxWidth: .infinity)
                .scaleEffect(appeared ? 1 : 0.93)
                .opacity(appeared ? 1 : 0.1)

            MindflowCard(cornerRadius: 24, padding: 18) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text(page.badge.uppercased())
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(page.badgeColor)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                Capsule()
                                    .fill(page.badgeColor.opacity(0.18))
                            )
                        Spacer()
                    }

                    Text(page.title)
                        .font(.title3.weight(.heavy))
                        .foregroundStyle(Color.appTextPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(page.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(Color.appTextSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    VStack(alignment: .leading, spacing: 9) {
                        ForEach(page.points, id: \.self) { point in
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.footnote.weight(.bold))
                                    .foregroundStyle(Color.appAccent)
                                    .padding(.top, 2)
                                Text(point)
                                    .font(.footnote.weight(.medium))
                                    .foregroundStyle(Color.appTextPrimary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }
            }
            .scaleEffect(isCurrent ? 1 : 0.985)
            .opacity(isCurrent ? 1 : 0.85)

            Spacer(minLength: 0)
        }
        .padding(.top, 6)
        .onAppear {
            appeared = false
            withAnimation(.spring(response: 0.45, dampingFraction: 0.72)) {
                appeared = true
            }
        }
        .onChange(of: isCurrent) { _, newValue in
            if newValue {
                appeared = false
                withAnimation(.spring(response: 0.45, dampingFraction: 0.72)) {
                    appeared = true
                }
            }
        }
    }

    @ViewBuilder
    private var illustration: some View {
        switch page.illustration {
        case .swipe:
            OnboardingIllustrationSwipe()
        case .stars:
            OnboardingIllustrationStars()
        case .play:
            OnboardingIllustrationPlay()
        }
    }
}

private struct OnboardingIllustrationSwipe: View {
    @State private var offset: CGFloat = 0

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.appSurface.opacity(0.95), Color.appSurface.opacity(0.7)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 260, height: 162)
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Color.appAccent.opacity(0.5), lineWidth: 1)
                )
            VStack(spacing: 10) {
                Capsule()
                    .fill(Color.appAccent.opacity(0.6))
                    .frame(width: 130, height: 10)
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [Color.appPrimary, Color.appAccent.opacity(0.9)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 172, height: 10)
                    .offset(x: offset)
                Capsule()
                    .fill(Color.appTextSecondary.opacity(0.6))
                    .frame(width: 108, height: 10)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.72).repeatForever(autoreverses: true)) {
                offset = 18
            }
        }
    }
}

private struct OnboardingIllustrationStars: View {
    @State private var pulse = false

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.appSurface.opacity(0.45))
                .frame(width: 210, height: 210)
            ForEach(0 ..< 5, id: \.self) { index in
                Image(systemName: "star.fill")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(Color.appPrimary)
                    .shadow(color: Color.appAccent.opacity(0.45), radius: pulse ? 8 : 4)
                    .offset(x: CGFloat(index - 2) * 42, y: index.isMultiple(of: 2) ? -14 : 18)
                    .scaleEffect(pulse ? 1.05 : 0.95)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.42, dampingFraction: 0.68).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}

private struct OnboardingIllustrationPlay: View {
    @State private var spin = false

    var body: some View {
        ZStack {
            Circle()
                .strokeBorder(Color.appAccent.opacity(0.7), lineWidth: 6)
                .frame(width: 170, height: 170)
            Circle()
                .trim(from: 0, to: 0.72)
                .stroke(
                    LinearGradient(
                        colors: [
                            Color.appPrimary,
                            Color.appAccent,
                            Color.appPrimary.opacity(0.75)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    style: StrokeStyle(lineWidth: 8, lineCap: .round)
                )
                .frame(width: 148, height: 148)
                .rotationEffect(.degrees(spin ? 12 : -10))

            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.appSurface.opacity(0.95), Color.appSurface.opacity(0.75)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 118, height: 70)
                .overlay(
                    Image(systemName: "play.fill")
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(Color.appPrimary)
                )
        }
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.68).repeatForever(autoreverses: true)) {
                spin = true
            }
        }
    }
}

private struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(response: 0.35, dampingFraction: 0.72), value: configuration.isPressed)
    }
}
