//
//  LayeredBackground.swift
//  165AxionaraMindflow
//

import SwiftUI

/// App-wide atmosphere: rich indigo/violet sky with cyan, magenta and amber glows.
/// Static by default (cheap on GPU). Guaranteed to be visibly NOT black.
struct LayeredBackground: View {
    var animateCanvas: Bool = false
    @State private var phase: CGFloat = 0

    // Base palette tuned to be unmistakably colorful, not "near-black navy".
    private let skyTop = Color(.sRGB, red: 0.20, green: 0.22, blue: 0.58, opacity: 1)
    private let skyMid = Color(.sRGB, red: 0.30, green: 0.18, blue: 0.60, opacity: 1)
    private let skyLow = Color(.sRGB, red: 0.12, green: 0.16, blue: 0.46, opacity: 1)
    private let skyDeep = Color(.sRGB, red: 0.08, green: 0.12, blue: 0.34, opacity: 1)

    private let glowCyan = Color(.sRGB, red: 0.30, green: 0.80, blue: 1.00, opacity: 1)
    private let glowMagenta = Color(.sRGB, red: 0.85, green: 0.30, blue: 0.95, opacity: 1)
    private let glowAmber = Color(.sRGB, red: 1.00, green: 0.70, blue: 0.35, opacity: 1)

    var body: some View {
        ZStack {
            // Solid floor color so nothing can ever read as pure black.
            Color(.sRGB, red: 0.14, green: 0.16, blue: 0.42, opacity: 1)
                .ignoresSafeArea()

            LinearGradient(
                colors: [skyTop, skyMid, skyLow, skyDeep],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            LinearGradient(
                colors: [
                    Color.white.opacity(0.08),
                    Color.clear,
                    Color.black.opacity(0.25)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)

            RadialGradient(
                colors: [
                    glowCyan.opacity(0.42),
                    glowCyan.opacity(0.12),
                    Color.clear
                ],
                center: UnitPoint(x: 0.92, y: 0.06),
                startRadius: 10,
                endRadius: 520
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)

            RadialGradient(
                colors: [
                    glowMagenta.opacity(0.36),
                    glowMagenta.opacity(0.10),
                    Color.clear
                ],
                center: UnitPoint(x: 0.06, y: 0.88),
                startRadius: 10,
                endRadius: 500
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)

            RadialGradient(
                colors: [
                    glowAmber.opacity(0.22),
                    glowAmber.opacity(0.06),
                    Color.clear
                ],
                center: UnitPoint(x: 0.5, y: 0.42),
                startRadius: 40,
                endRadius: 620
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)

            Canvas { context, size in
                let spacing: CGFloat = 46
                let offset = animateCanvas ? phase * 10 : 0
                var y: CGFloat = -spacing
                while y <= size.height + spacing {
                    var x: CGFloat = -spacing
                    while x <= size.width + spacing {
                        let rect = CGRect(x: x + offset * 0.12, y: y + offset * 0.18, width: 2.4, height: 2.4)
                        context.fill(Path(ellipseIn: rect), with: .color(Color.white.opacity(0.10)))
                        x += spacing
                    }
                    y += spacing
                }
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
        .onAppear {
            guard animateCanvas else { return }
            withAnimation(.linear(duration: 8).repeatForever(autoreverses: true)) {
                phase = 1
            }
        }
    }
}

struct RedFlashOverlay: View {
    @Binding var triggerID: UUID?
    @State private var opacity: Double = 0

    var finished: () -> Void = {}

    var body: some View {
        Color.red.opacity(opacity)
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .onChange(of: triggerID) { newValue in
                guard newValue != nil else { return }
                opacity = 0
                withAnimation(.easeInOut(duration: 0.15)) {
                    opacity = 0.6
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    withAnimation(.easeInOut(duration: 0.15)) {
                        opacity = 0
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                        finished()
                    }
                }
            }
    }
}
