//
//  MindflowElevation.swift
//  165AxionaraMindflow
//

import SwiftUI

/// Centralized depth: one shadow per surface, modest blur — avoids stacked shadows and expensive blurs.
enum MindflowElevation {
    enum Level {
        case inset
        case card
        case floating

        fileprivate var shadow: (opacity: Double, radius: CGFloat, y: CGFloat) {
            switch self {
            case .inset: return (0.1, 5, 2)
            case .card: return (0.16, 10, 4)
            case .floating: return (0.22, 14, 7)
            }
        }
    }

    static let panelFill = LinearGradient(
        colors: [
            Color.appSurface.opacity(0.96),
            Color.appSurface.opacity(0.74)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let panelFillDeep = LinearGradient(
        colors: [
            Color.appSurface.opacity(0.94),
            Color.appSurface.opacity(0.68)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let rimAccent = LinearGradient(
        colors: [
            Color.appPrimary.opacity(0.38),
            Color.appAccent.opacity(0.22)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

extension View {
    func mindflowShadow(_ level: MindflowElevation.Level = .card) -> some View {
        let s = level.shadow
        return shadow(color: Color.black.opacity(s.opacity), radius: s.radius, x: 0, y: s.y)
    }
}
