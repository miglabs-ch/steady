import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

// Design tokens from docs/design/TOKENS.md § 9.
// Colours are dynamic (light / dark). On watchOS, the dark value is always used.

// MARK: - Couleurs

public extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }

    /// Couleur clair/sombre. Sur watchOS, toujours la valeur sombre.
    static func steady(light: UInt32, dark: UInt32) -> Color {
        #if os(watchOS) || !canImport(UIKit)
        return Color(hex: dark)
        #else
        return Color(UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(Color(hex: dark))
                : UIColor(Color(hex: light))
        })
        #endif
    }
}

public enum SteadyColor {
    public static let bg            = Color.steady(light: 0xF3F4F6, dark: 0x0B0D10)
    public static let surface       = Color.steady(light: 0xFFFFFF, dark: 0x15181D)
    public static let raised        = Color.steady(light: 0xECEEF2, dark: 0x1E2228)
    public static let separator     = Color.steady(light: 0xD9DDE3, dark: 0x2B3038)
    public static let ringTrack     = Color.steady(light: 0xE2E5EA, dark: 0x262B33)
    public static let chartMuted    = Color.steady(light: 0x7D8592, dark: 0x666D79)
    public static let textPrimary   = Color.steady(light: 0x0D1015, dark: 0xF3F5F8)
    public static let textSecondary = Color.steady(light: 0x4A5361, dark: 0xA6AFBC)
    public static let textTertiary  = Color.steady(light: 0x5E6774, dark: 0x8A93A1)
    public static let accent        = Color.steady(light: 0x3F6B00, dark: 0xC6F26B)
    public static let onAccent      = Color.steady(light: 0xFFFFFF, dark: 0x10140A)
    public static let onMetric      = Color.steady(light: 0xFFFFFF, dark: 0x10140A)
    public static let danger        = Color.steady(light: 0xC42B2B, dark: 0xFF6B6B)
    public static let warning       = Color.steady(light: 0x8A5A00, dark: 0xFFB547)

    public static let sleep  = Color.steady(light: 0x4552D6, dark: 0x8F9BFF)
    public static let heart  = Color.steady(light: 0xC72E4A, dark: 0xFF7D8E)
    public static let steps  = Color.steady(light: 0x00735F, dark: 0x44D7B6)
    public static let energy = Color.steady(light: 0x8C6200, dark: 0xFFD166)
    public static let mood   = Color.steady(light: 0x9035BD, dark: 0xE39CFF)

    /// Apple Watch: pure black background and pill background.
    public static let watchBackground = Color(hex: 0x000000)
    public static let watchPill       = Color(hex: 0x1A1D22)
    public static let watchText       = Color(hex: 0xC9CED6)
}

// MARK: - Typographie (toujours un TextStyle : Dynamic Type natif)

public extension Font {
    static let steadyWordmark    = Font.system(.title2, weight: .bold)
    static let steadyScreenTitle = Font.system(.title, weight: .bold)
    static let steadyStateTitle  = Font.system(.title2, weight: .bold)
    static let steadyCardTitle   = Font.system(.title3, weight: .semibold)
    static let steadyHeadline    = Font.system(.headline, weight: .semibold)
    static let steadyBody        = Font.system(.body)
    static let steadyLabel       = Font.system(.subheadline)
    static let steadyOverline    = Font.system(.footnote, weight: .semibold)
    static let steadyCaption     = Font.system(.caption, weight: .semibold)
    static let steadyValue       = Font.system(.title2, design: .rounded, weight: .bold).monospacedDigit()
    static let steadyPoints      = Font.system(.title3, design: .rounded, weight: .heavy).monospacedDigit()

    /// Gros nombre de score : taille de base mise à l’échelle par Dynamic Type.
    static func steadyScore(_ scaledSize: CGFloat) -> Font {
        .system(size: scaledSize, weight: .heavy, design: .rounded).monospacedDigit()
    }
}
// Usage :
// @ScaledMetric(relativeTo: .largeTitle) private var scoreSize: CGFloat = 52   // iPad : 66, Watch : 40 relativeTo .title
// Text(score, format: .number).font(.steadyScore(scoreSize))

// MARK: - Espacements, rayons, anneau

public enum Spacing {
    public static let xxs: CGFloat = 4, xs: CGFloat = 8, s: CGFloat = 12, m: CGFloat = 16
    public static let l: CGFloat = 20, xl: CGFloat = 24, xxl: CGFloat = 32, xxxl: CGFloat = 48
}

public enum Radius {
    public static let card: CGFloat = 22, control: CGFloat = 16, pill: CGFloat = 14, badge: CGFloat = 13
}

public enum RingMetrics: Sendable {
    case phone, pad, onboarding, watch, complication

    public var diameter: CGFloat {
        switch self {
        case .phone: 150
        case .pad: 196
        case .onboarding: 230
        case .watch: 104
        case .complication: 44
        }
    }

    public var lineWidth: CGFloat {
        switch self {
        case .phone: 16
        case .pad: 20
        case .onboarding: 22
        case .watch: 11
        case .complication: 5
        }
    }

    /// Espace visible entre segments, en fraction de tour.
    public func gapFraction(radius: CGFloat) -> CGFloat {
        max(2.5 / 360, (lineWidth * 0.55) / (2 * .pi * radius))
    }
}

public enum Motion {
    public static let ringSpring = Animation.spring(response: 0.8, dampingFraction: 0.85)
    public static let ringStagger: Double = 0.08
    public static let cardAppear = Animation.easeOut(duration: 0.25)
    public static let select     = Animation.snappy(duration: 0.2)
    public static let daySelect  = Animation.smooth(duration: 0.25)
}

// MARK: - Carte

public struct SteadyCard: ViewModifier {
    public init() {}

    public func body(content: Content) -> some View {
        content
            .padding(.vertical, 14).padding(.horizontal, Spacing.m)
            .background(SteadyColor.surface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }
}

public extension View {
    func steadyCard() -> some View { modifier(SteadyCard()) }
}
