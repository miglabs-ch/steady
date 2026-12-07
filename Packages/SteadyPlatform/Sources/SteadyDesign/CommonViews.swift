import SwiftUI

/// `steady.` wordmark: lower case, final dot in accent.
public struct Wordmark: View {
    public init() {}

    public var body: some View {
        HStack(spacing: 0) {
            Text(verbatim: "steady")
                .foregroundStyle(SteadyColor.textPrimary)
            Text(verbatim: ".")
                .foregroundStyle(SteadyColor.accent)
        }
        .font(.steadyWordmark)
        .tracking(-0.6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "Steady"))
        .accessibilityAddTraits(.isHeader)
    }
}

/// « Données d’exemple » chip, shown on every screen with data in demo mode.
public struct DemoChip: View {
    public init() {}

    public var body: some View {
        Label("Données d’exemple", systemImage: "sparkles")
            .font(.steadyCaption)
            .foregroundStyle(SteadyColor.textSecondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(SteadyColor.raised, in: Capsule())
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isStaticText)
    }
}

/// Round icon badge: metric colour at 18 % behind the symbol.
public struct IconBadge: View {
    private let symbol: String
    private let color: Color
    private let size: CGFloat

    public init(symbol: String, color: Color, size: CGFloat = 40) {
        self.symbol = symbol
        self.color = color
        self.size = size
    }

    public var body: some View {
        Image(systemName: symbol)
            .font(.system(.body, weight: .semibold))
            .foregroundStyle(color)
            .frame(width: size, height: size)
            .background(color.opacity(0.18), in: RoundedRectangle(cornerRadius: Radius.badge, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// Full-width primary button (52 pt, accent).
public struct PrimaryButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.steadyHeadline)
            .foregroundStyle(SteadyColor.onAccent)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(SteadyColor.accent, in: RoundedRectangle(cornerRadius: Radius.control, style: .continuous))
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}

public extension ButtonStyle where Self == PrimaryButtonStyle {
    static var steadyPrimary: PrimaryButtonStyle { PrimaryButtonStyle() }
}
