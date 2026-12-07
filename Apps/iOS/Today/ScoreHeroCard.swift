import SteadyCore
import SteadyDesign
import SwiftUI

/// Hero card: segmented ring with the score, band, comparison with the 7-day average and legend.
struct ScoreHeroCard: View {
    let dashboard: Dashboard
    let ringMetrics: RingMetrics
    let onTap: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .largeTitle) private var phoneScoreSize: CGFloat = 52
    @ScaledMetric(relativeTo: .largeTitle) private var padScoreSize: CGFloat = 66
    @ScaledMetric(relativeTo: .largeTitle) private var ringScale: CGFloat = 1

    private var score: ReadinessScore? { dashboard.score }

    var body: some View {
        Button(action: onTap) {
            Group {
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: Spacing.m) {
                        ring.frame(maxWidth: .infinity)
                        texts
                    }
                } else {
                    HStack(spacing: Spacing.m) {
                        ring
                        texts
                        Spacer(minLength: 0)
                    }
                }
            }
            .padding(.vertical, 18)
            .padding(.horizontal, Spacing.m)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(SteadyColor.surface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Score de forme")
        .accessibilityValue(spokenValue)
        .accessibilityHint("Touche deux fois pour ouvrir Tendances.")
        .accessibilityAddTraits(.isButton)
    }

    private var ring: some View {
        SteadyRing(
            segments: RingSegment.segments(of: score),
            metrics: ringMetrics,
            scale: min(ringScale, 1.3),
            averageMarker: score == nil ? nil : dashboard.sevenDayAverage
        ) {
            VStack(spacing: 0) {
                if let score {
                    Text(score.value, format: .number)
                        .font(.steadyScore(ringMetrics == .pad ? padScoreSize : phoneScoreSize))
                        .foregroundStyle(SteadyColor.accent)
                        .contentTransition(.numericText(value: Double(score.value)))
                        .animation(.snappy(duration: 0.6), value: score.value)
                    Text(score.isPartial ? LocalizedStringKey("partiel") : LocalizedStringKey("sur 100"))
                        .font(.steadyCaption)
                        .foregroundStyle(score.isPartial ? SteadyColor.warning : SteadyColor.textTertiary)
                } else {
                    Text(verbatim: "—")
                        .font(.steadyScore(phoneScoreSize))
                        .foregroundStyle(SteadyColor.textTertiary)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility3)
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text("Score de forme")
                .font(.steadyOverline)
                .textCase(.uppercase)
                .tracking(0.3)
                .foregroundStyle(SteadyColor.textSecondary)
            if let score {
                Text(score.isPartial ? String(localized: "Score partiel") : score.band.title)
                    .font(.steadyCardTitle)
                    .foregroundStyle(SteadyColor.textPrimary)
                if score.isPartial {
                    Text(Self.partialExplanation(score))
                        .font(.steadyLabel)
                        .foregroundStyle(SteadyColor.textSecondary)
                } else if let comparison {
                    Text(comparison)
                        .font(.steadyLabel)
                        .foregroundStyle(SteadyColor.textSecondary)
                }
                legend(score)
            } else {
                Text("Pas encore de données aujourd’hui")
                    .font(.steadyCardTitle)
                    .foregroundStyle(SteadyColor.textPrimary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func legend(_ score: ReadinessScore) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Spacing.s) { legendItems(score) }
            VStack(alignment: .leading, spacing: Spacing.xxs) { legendItems(score) }
        }
        .font(.footnote)
        .foregroundStyle(SteadyColor.textSecondary)
    }

    private func legendItems(_ score: ReadinessScore) -> some View {
        ForEach(score.factors) { factor in
            HStack(spacing: Spacing.xxs) {
                Circle().fill(factor.kind.color).frame(width: 8, height: 8)
                Text(factor.kind.title)
            }
        }
    }

    private var comparison: String? {
        guard let delta = dashboard.deltaFromAverage, let average = dashboard.sevenDayAverage else { return nil }
        if delta > 0 {
            return String(localized: "+\(delta) par rapport à ta moyenne sur 7 jours (\(average))")
        } else if delta < 0 {
            return String(localized: "−\(-delta) par rapport à ta moyenne sur 7 jours (\(average))")
        }
        return String(localized: "Comme ta moyenne sur 7 jours")
    }

    /// « Calculé sur 2 facteurs sur 3. Le sommeil manque. »
    static func partialExplanation(_ score: ReadinessScore) -> String {
        let count = score.factors.count
        var sentences = [String(localized: "Calculé sur \(count) facteurs sur 3.")]
        sentences += score.missing.map(missingSentence)
        return sentences.joined(separator: " ")
    }

    static func missingSentence(_ kind: FactorKind) -> String {
        switch kind {
        case .sleep: String(localized: "Le sommeil manque.")
        case .restingHeartRate: String(localized: "La FC au repos manque.")
        case .steps: String(localized: "Les pas manquent.")
        }
    }

    /// « 82 sur 100, journée en forme. Sommeil 32 points, FC au repos 24, pas 26. 7 de plus que ta moyenne sur 7 jours. »
    private var spokenValue: String {
        guard let score else { return String(localized: "Pas encore de données aujourd’hui") }
        var parts: [String] = []
        if score.isPartial {
            parts.append(String(localized: "\(score.value) sur 100, score partiel."))
            parts.append(Self.partialExplanation(score))
        } else {
            parts.append(String(localized: "\(score.value) sur 100, \(score.band.title.lowercased())."))
        }
        let factors = score.factors.map { String(localized: "\($0.kind.title) \($0.points) points") }
        parts.append(factors.joined(separator: ", ") + ".")
        if !score.isPartial, let delta = dashboard.deltaFromAverage {
            if delta > 0 {
                parts.append(String(localized: "\(delta) de plus que ta moyenne sur 7 jours."))
            } else if delta < 0 {
                parts.append(String(localized: "\(-delta) de moins que ta moyenne sur 7 jours."))
            } else {
                parts.append(String(localized: "Comme ta moyenne sur 7 jours"))
            }
        }
        return parts.joined(separator: " ")
    }
}
