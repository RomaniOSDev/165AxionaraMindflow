//
//  MindflowCard.swift
//  165AxionaraMindflow
//

import SwiftUI

/// Frosted surface with gradient rim; one shadow when `elevated` (nested cards should set `elevated: false`).
struct MindflowCard<Content: View>: View {
    var cornerRadius: CGFloat = 20
    var padding: CGFloat = 16
    var elevated: Bool = true
    var shadowLevel: MindflowElevation.Level = .card
    @ViewBuilder var content: () -> Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(shape.fill(MindflowElevation.panelFill))
            .overlay(
                shape.strokeBorder(MindflowElevation.rimAccent, lineWidth: 1)
            )
            .modifier(ShadowIf(elevated: elevated, level: shadowLevel))
    }
}

private struct ShadowIf: ViewModifier {
    let elevated: Bool
    let level: MindflowElevation.Level

    @ViewBuilder
    func body(content: Content) -> some View {
        if elevated {
            content.mindflowShadow(level)
        } else {
            content
        }
    }
}

struct MindflowSectionHeader: View {
    let title: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.caption.weight(.bold))
                .foregroundStyle(Color.appTextSecondary)
                .tracking(0.6)
            if let subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Color.appTextSecondary.opacity(0.9))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct MindflowIconRow: View {
    let systemImage: String
    let title: String
    var subtitle: String?
    var tint: Color = Color.appPrimary
    var showChevron: Bool = true

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [tint.opacity(0.35), tint.opacity(0.12)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 44, height: 44)
                Image(systemName: systemImage)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(tint)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Color.appTextPrimary)
                if let subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(Color.appTextSecondary)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 8)
            if showChevron {
                Image(systemName: "chevron.right")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Color.appAccent.opacity(0.9))
            }
        }
    }
}

struct FlowDifficultyPicker: View {
    @Binding var selection: DifficultyLevel

    var body: some View {
        HStack(spacing: 8) {
            ForEach(DifficultyLevel.allCases) { level in
                let on = selection == level
                Button {
                    AppFeedback.tap()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.78)) {
                        selection = level
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: level.symbolName)
                            .font(.system(size: 18, weight: .semibold))
                        Text(level.title)
                            .font(.caption2.weight(.bold))
                    }
                    .foregroundStyle(on ? Color.appBackground : Color.appTextSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: on
                                        ? [Color.appPrimary, Color.appAccent.opacity(0.88)]
                                        : [Color.appBackground.opacity(0.42), Color.appBackground.opacity(0.32)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Color.appAccent.opacity(on ? 0 : 0.2), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.appSurface.opacity(0.62),
                            Color.appSurface.opacity(0.48)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.appPrimary.opacity(0.12), lineWidth: 1)
        )
        .mindflowShadow(.inset)
    }
}
