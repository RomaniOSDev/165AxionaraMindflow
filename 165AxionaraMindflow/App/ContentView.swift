//
//  ContentView.swift
//  165AxionaraMindflow
//

import SwiftUI
import Combine

struct ContentView: View {
    @StateObject private var progress = AppProgressStore()

    var body: some View {
        ZStack {
            LayeredBackground()
                .ignoresSafeArea()

            Group {
                if progress.hasSeenOnboarding {
                    MainTabView()
                } else {
                    OnboardingView(onFinished: {})
                }
            }
        }
        .environmentObject(progress)
        .preferredColorScheme(.dark)
        .onAppear {
            AppFeedback.prepare()
        }
    }
}

#Preview {
    ContentView()
}
