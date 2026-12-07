import SteadyCore
import SteadyDesign
import SwiftUI
import UIKit

/// Health access denied (docs/design/SPECS.md § 7.1).
struct AccessDeniedView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: Spacing.m) {
            Image(systemName: "heart.slash")
                .font(.system(.largeTitle, weight: .semibold))
                .foregroundStyle(SteadyColor.heart)
                .frame(width: 84, height: 84)
                .background(SteadyColor.heart.opacity(0.16), in: Circle())
                .accessibilityHidden(true)
            Text("Accès à Santé refusé")
                .font(.steadyStateTitle)
                .foregroundStyle(SteadyColor.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text("Steady ne peut pas lire ton sommeil, ta FC au repos ni tes pas. Tu peux autoriser l’accès dans Réglages.")
                .font(.steadyBody)
                .foregroundStyle(SteadyColor.textSecondary)
                .multilineTextAlignment(.center)
            Text("Réglages › Santé › Accès aux données et appareils › Steady")
                .font(.footnote)
                .foregroundStyle(SteadyColor.textTertiary)
                .multilineTextAlignment(.center)
            Button("Ouvrir Réglages") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    openURL(url)
                }
            }
            .buttonStyle(.steadyPrimary)
            Button("Essayer le mode démo") {
                Task { await model.select(source: .demo) }
            }
            .buttonStyle(.borderless)
            .font(.steadyHeadline)
            .frame(minHeight: 44)
        }
        .padding(.vertical, Spacing.xxl)
        .padding(.horizontal, Spacing.m)
        .frame(maxWidth: .infinity)
    }
}

/// Before the first night: empty ring with an hourglass.
struct FirstDayHeroCard: View {
    let ringMetrics: RingMetrics

    var body: some View {
        HStack(spacing: Spacing.m) {
            SteadyRing(segments: [], metrics: ringMetrics, animated: false) {
                Image(systemName: "hourglass")
                    .font(.title)
                    .foregroundStyle(SteadyColor.textTertiary)
            }
            .dynamicTypeSize(...DynamicTypeSize.accessibility3)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text("Premier jour")
                    .font(.steadyOverline)
                    .textCase(.uppercase)
                    .foregroundStyle(SteadyColor.textSecondary)
                Text("Ton score arrive demain matin")
                    .font(.steadyCardTitle)
                    .foregroundStyle(SteadyColor.textPrimary)
                Text("Il faut une nuit de sommeil enregistrée.")
                    .font(.steadyLabel)
                    .foregroundStyle(SteadyColor.textSecondary)
            }
            .accessibilityElement(children: .combine)
            Spacer(minLength: 0)
        }
        .padding(.vertical, 18)
        .padding(.horizontal, Spacing.m)
        .background(SteadyColor.surface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }
}

/// « Pas aujourd’hui (jusqu’ici) ».
struct StepsSoFarCard: View {
    let steps: Int?

    var body: some View {
        HStack(spacing: Spacing.s) {
            IconBadge(symbol: FactorKind.steps.symbol, color: SteadyColor.steps)
            VStack(alignment: .leading, spacing: 2) {
                Text("Pas aujourd’hui (jusqu’ici)")
                    .font(.steadyLabel)
                    .foregroundStyle(SteadyColor.textSecondary)
                Text(steps.map(SteadyFormat.number) ?? "—")
                    .font(.steadyValue)
                    .foregroundStyle(SteadyColor.textPrimary)
            }
            Spacer(minLength: 0)
        }
        .steadyCard()
        .accessibilityElement(children: .combine)
    }
}

/// « Calibrage · 3 / 7 jours » during the first week.
struct CalibrationCard: View {
    let days: Int

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Text("Calibrage · \(days) / 7 jours")
                .font(.steadyHeadline)
                .foregroundStyle(SteadyColor.textPrimary)
            HStack(spacing: Spacing.xxs) {
                ForEach(0..<Dashboard.calibrationDays, id: \.self) { index in
                    Capsule()
                        .fill(index < days ? SteadyColor.accent : SteadyColor.ringTrack)
                        .frame(height: 6)
                }
            }
            .accessibilityHidden(true)
            Text("Steady apprend tes moyennes personnelles. Le score se précise pendant la première semaine.")
                .font(.steadyLabel)
                .foregroundStyle(SteadyColor.textSecondary)
        }
        .steadyCard()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Calibrage")
        .accessibilityValue("\(days) jour sur 7")
    }
}
