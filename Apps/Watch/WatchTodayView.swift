import SteadyCore
import SteadyDesign
import SwiftUI

/// W1 — Today: ring, score, three factor pills and the check-in button.
struct WatchTodayView: View {
    @Environment(WatchModel.self) private var model
    @ScaledMetric(relativeTo: .title) private var scoreSize: CGFloat = 40

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.s) {
                ring
                if let score = model.todayPayload?.score {
                    pills(score)
                }
                checkIn
            }
            .padding(.horizontal, 10)
        }
        .background(SteadyColor.watchBackground.ignoresSafeArea())
        .navigationTitle {
            Text("Aujourd’hui").foregroundStyle(SteadyColor.accent)
        }
    }

    private var ring: some View {
        let payload = model.todayPayload
        let score = payload?.score
        return SteadyRing(segments: RingSegment.segments(of: score), metrics: .watch) {
            VStack(spacing: 0) {
                if let score {
                    Text(score.value, format: .number)
                        .font(.steadyScore(scoreSize))
                        .foregroundStyle(SteadyColor.accent)
                    if score.isPartial {
                        Text("partiel")
                            .font(.caption2)
                            .foregroundStyle(SteadyColor.warning)
                    }
                } else {
                    Text(verbatim: "—")
                        .font(.steadyScore(scoreSize))
                        .foregroundStyle(SteadyColor.watchText)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility3)
        .overlay(alignment: .bottom) {
            if score == nil {
                Text(emptyMessage(payload?.status))
                    .font(.caption2)
                    .foregroundStyle(SteadyColor.watchText)
                    .multilineTextAlignment(.center)
                    .offset(y: 24)
            }
        }
        .padding(.bottom, score == nil ? 24 : 0)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Score de forme")
        .accessibilityValue(score.map { String(localized: "\($0.value) sur 100") } ?? emptyMessage(payload?.status))
    }

    private func emptyMessage(_ status: TodayStatus?) -> String {
        switch status {
        case .accessDenied: String(localized: "Ouvre Steady sur l’iPhone")
        case .firstDay: String(localized: "Demain matin")
        case .ready, .noData: String(localized: "Pas encore de données aujourd’hui")
        case nil: String(localized: "Ouvre Steady sur l’iPhone")
        }
    }

    private func pills(_ score: ReadinessScore) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 4) { pillItems(score) }
            VStack(spacing: 4) { pillItems(score) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(score.factors.map { String(localized: "\($0.kind.title) \($0.points) points") }
            .joined(separator: ", "))
    }

    private func pillItems(_ score: ReadinessScore) -> some View {
        ForEach(score.factors) { factor in
            HStack(spacing: 2) {
                Image(systemName: factor.kind.symbol)
                    .font(.caption2)
                Text(verbatim: "+\(factor.points)")
                    .font(.system(.body, design: .rounded, weight: .heavy).monospacedDigit())
            }
            .foregroundStyle(factor.kind.color)
            .frame(maxWidth: .infinity, minHeight: 36)
            .background(SteadyColor.watchPill, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    @ViewBuilder
    private var checkIn: some View {
        if let checkIn = model.todayCheckIn {
            NavigationLink {
                WatchCheckInView(initialEnergy: checkIn.energy, initialMood: checkIn.mood)
            } label: {
                Text("Énergie \(checkIn.energy) · Humeur \(checkIn.mood)")
                    .font(.footnote)
                    .foregroundStyle(SteadyColor.watchText)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.plain)
        } else {
            NavigationLink {
                WatchCheckInView(initialEnergy: 3, initialMood: 3)
            } label: {
                Text("Check-in")
                    .font(.steadyHeadline)
                    .foregroundStyle(Color(hex: 0x10140A))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(SteadyColor.accent, in: Capsule())
            }
            .buttonStyle(.plain)
        }
    }
}
