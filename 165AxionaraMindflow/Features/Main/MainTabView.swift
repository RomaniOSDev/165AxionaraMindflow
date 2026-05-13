//
//  MainTabView.swift
//  165AxionaraMindflow
//

import SwiftUI

private enum MainTab: Int, CaseIterable {
    case home = 0
    case play = 1
    case achievements = 2
    case settings = 3

    var title: String {
        switch self {
        case .home: return "Home"
        case .play: return "Train"
        case .achievements: return "Awards"
        case .settings: return "Settings"
        }
    }

    var systemImage: String {
        switch self {
        case .home: return "house.fill"
        case .play: return "rectangle.stack.fill"
        case .achievements: return "medal.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

struct MainTabView: View {
    @State private var selected: MainTab = .home
    @State private var pressed: MainTab?

    var body: some View {
        ZStack(alignment: .bottom) {
            LayeredBackground()
                .ignoresSafeArea()

            Group {
                switch selected {
                case .home:
                    HomeView(
                        onOpenTrain: { selected = .play },
                        onOpenAchievements: { selected = .achievements }
                    )
                case .play:
                    PlayTabView()
                case .achievements:
                    AchievementsView()
                case .settings:
                    SettingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            customTabBar
                .padding(.horizontal, 10)
                .padding(.bottom, 10)
        }
    }

    private var customTabBar: some View {
        HStack(spacing: 0) {
            ForEach(MainTab.allCases, id: \.self) { tab in
                tabButton(for: tab)
            }
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.appSurface.opacity(0.98),
                            Color.appSurface.opacity(0.86)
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
                            Color.white.opacity(0.14),
                            Color.appAccent.opacity(0.22)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .mindflowShadow(.floating)
    }

    private func tabButton(for tab: MainTab) -> some View {
        let isSelected = selected == tab
        return Button {
            AppFeedback.tap()
            withAnimation(.easeInOut(duration: 0.3)) {
                selected = tab
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: tab.systemImage)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(isSelected ? Color.appBackground : Color.appTextPrimary)
                Text(tab.title)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(isSelected ? Color.appBackground : Color.appTextSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background {
                if isSelected {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.appPrimary,
                                    Color.appAccent.opacity(0.88)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
            }
            .scaleEffect(pressed == tab ? 0.95 : 1)
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in pressed = tab }
                .onEnded { _ in pressed = nil }
        )
    }
}
