import SteadyCore
import SteadyDesign
import SwiftUI

/// One factor: icon, value, points and a one-line explanation. Tapping opens Trends on this metric.
struct FactorCard: View {
    let factor: Factor
    let onTap: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: Spacing.s) {
                top
                ProgressBar(progress: factor.progress, color: factor.kind.color)
                Text(sentence)
                    .font(.steadyLabel)
                    .foregroundStyle(SteadyColor.textSecondary)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .steadyCard()
            .contentShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        }
        .buttonStyle(.plain)
        .hoverEffect(.highlight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(factor.kind.title)
        .accessibilityValue(spokenValue)
        .accessibilityHint("Touche deux fois pour voir l’historique.")
        .accessibilityAddTraits(.isButton)
    }

    @ViewBuilder
    private var top: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Spacing.xs))
            : AnyLayout(HStackLayout(alignment: .center, spacing: Spacing.s))
        layout {
            IconBadge(symbol: factor.kind.symbol, color: factor.kind.color)
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.steadyLabel)
                    .foregroundStyle(SteadyColor.textSecondary)
                Text(SteadyFormat.value(of: factor))
                    .font(.steadyValue)
                    .foregroundStyle(SteadyColor.textPrimary)
            }
            if !dynamicTypeSize.isAccessibilitySize { Spacer(minLength: 0) }
            VStack(alignment: dynamicTypeSize.isAccessibilitySize ? .leading : .trailing, spacing: 2) {
                Text(verbatim: "+\(factor.points.formatted())")
                    .font(.steadyPoints)
                    .foregroundStyle(factor.kind.color)
                Text("sur \(factor.maxPoints) pts")
                    .font(.steadyCaption)
                    .foregroundStyle(SteadyColor.textTertiary)
            }
        }
    }

    private var label: String {
        factor.kind == .steps ? String(localized: "Pas (hier)") : factor.kind.title
    }

    /// « 80 % de ton objectif de 8 h. »
    var sentence: String {
        switch factor.detail {
        case let .sleep(duration, goal):
            let percent = SteadyFormat.percent(duration / goal)
            let goalText = SteadyFormat.duration(goal)
            return String(localized: "\(percent) de ton objectif de \(goalText).")
        case let .restingHeartRate(_, baseline):
            let average = SteadyFormat.bpm(baseline)
            return String(localized: "Ta moyenne sur 14 jours\u{00A0}: \(average).")
        case let .steps(count, goal):
            let percent = SteadyFormat.percent(Double(count) / Double(goal))
            let goalText = SteadyFormat.number(goal)
            return String(localized: "\(percent) de ton objectif de \(goalText) pas.")
        }
    }

    private var spokenValue: String {
        let value: String
        if case let .sleep(duration, _) = factor.detail {
            value = SteadyFormat.spokenDuration(duration)
        } else {
            value = SteadyFormat.value(of: factor)
        }
        let points = String(localized: "\(factor.points) points sur \(factor.maxPoints).")
        return [value + ".", points, sentence].joined(separator: " ")
    }
}

/// A factor without data today: dashed outline, dated sentence and « Que faire ? ».
struct MissingFactorCard: View {
    let kind: FactorKind
    let day: Date

    @State private var showsHelp = false

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.s) {
            Image(systemName: kind.symbol)
                .foregroundStyle(SteadyColor.textTertiary)
                .frame(width: 40, height: 40)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(kind.title)
                    .font(.steadyLabel)
                    .foregroundStyle(SteadyColor.textSecondary)
                Text(message)
                    .font(.steadyLabel)
                    .foregroundStyle(SteadyColor.textPrimary)
                Button("Que faire\u{00A0}?") { showsHelp = true }
                    .font(.steadyLabel)
                    .frame(minHeight: 44)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 14)
        .padding(.horizontal, Spacing.m)
        .overlay {
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .strokeBorder(SteadyColor.separator, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
        }
        .accessibilityElement(children: .combine)
        .accessibilityHint("Touche deux fois pour savoir quoi faire.")
        .alert("Que faire\u{00A0}?", isPresented: $showsHelp) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(help)
        }
    }

    private var message: String {
        switch kind {
        case .sleep:
            let previous = Calendar.current.date(byAdding: .day, value: -1, to: day) ?? day
            let from = previous.formatted(.dateTime.day(.twoDigits).month(.twoDigits))
            let to = SteadyFormat.shortDate(day)
            return String(localized: "Aucune donnée pour la nuit du \(from) au \(to)")
        case .restingHeartRate:
            return String(localized: "Il faut au moins 3 jours de FC au repos pour la comparer à ta moyenne.")
        case .steps:
            return String(localized: "Aucune donnée de pas pour hier.")
        }
    }

    private var help: String {
        switch kind {
        case .sleep:
            String(localized: "Porte ton Apple Watch la nuit avec le suivi du sommeil activé, ou ajoute la nuit à la main dans Santé.")
        case .restingHeartRate:
            String(localized: "Porte ton Apple Watch pendant la journée. La FC au repos apparaît dans Santé après quelques heures.")
        case .steps:
            String(localized: "Garde ton iPhone ou ton Apple Watch sur toi. Les pas sont comptés dans Santé.")
        }
    }
}

/// 6 pt progress bar.
struct ProgressBar: View {
    let progress: Double
    let color: Color

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(SteadyColor.ringTrack)
                Capsule().fill(color)
                    .frame(width: proxy.size.width * min(max(progress, 0), 1))
            }
        }
        .frame(height: 6)
        .accessibilityHidden(true)
    }
}
