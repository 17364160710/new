import SwiftUI
import UIKit

enum Palette {
    static let bg        = Color(red: 0.031, green: 0.039, blue: 0.055)
    static let bgDeep    = Color(red: 0.012, green: 0.016, blue: 0.024)
    static let card      = Color(red: 0.078, green: 0.090, blue: 0.118)
    static let cardHigh  = Color(red: 0.110, green: 0.125, blue: 0.161)
    static let stroke    = Color.white.opacity(0.07)
    static let strokeHi  = Color.white.opacity(0.13)
    static let text      = Color.white
    static let sub       = Color.white.opacity(0.54)
    static let subDim    = Color.white.opacity(0.30)
    static let accent    = Color(red: 0.902, green: 0.153, blue: 0.204)
    static let accent2   = Color(red: 0.286, green: 0.573, blue: 1.000)
    static let ok        = Color(red: 0.290, green: 0.847, blue: 0.549)
    static let warn      = Color(red: 1.000, green: 0.745, blue: 0.271)
    static let danger    = Color(red: 1.000, green: 0.376, blue: 0.341)
}

struct AuroraBackground: View {
    var body: some View {
        ZStack {
            Palette.bgDeep
            RadialGradient(
                colors: [Palette.accent.opacity(0.20), .clear],
                center: UnitPoint(x: 0.10, y: -0.02),
                startRadius: 0,
                endRadius: 400
            )
            RadialGradient(
                colors: [Palette.accent2.opacity(0.14), .clear],
                center: UnitPoint(x: 0.98, y: 0.22),
                startRadius: 0,
                endRadius: 360
            )
            LinearGradient(
                colors: [.clear, Palette.bgDeep.opacity(0.85)],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .ignoresSafeArea()
    }
}

struct GlassCard<Content: View>: View {
    var padding: CGFloat = 18
    var radius: CGFloat = 22
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(Palette.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: radius, style: .continuous)
                            .stroke(Palette.stroke, lineWidth: 1)
                    )
            )
    }
}

struct Haptic {
    static func tap() { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    static func soft() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func rigid() { UIImpactFeedbackGenerator(style: .rigid).impactOccurred() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func error() { UINotificationFeedbackGenerator().notificationOccurred(.error) }
}
