import SteadyCore
import SteadyDesign
import SteadyPlatform
import SwiftUI

/// Three pages: promise, how it works + disclaimer, data source (mandatory).
struct OnboardingView: View {
    @Environment(AppModel.self) private var model
    @State private var page = 0
    @State private var choice: DataSourceKind = HealthKitSource.isAvailable ? .health : .demo
    @State private var isFinishing = false

    private static let lastPage = 2

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Wordmark()
                Spacer()
                if page < Self.lastPage {
                    Button("Passer") {
                        withAnimation { page = Self.lastPage }
                    }
                    .font(.steadyHeadline)
                    .frame(minHeight: 44)
                    .accessibilityHint("Va au choix de la source.")
                }
            }
            .padding(.horizontal, Spacing.l)
            .padding(.top, Spacing.xs)

            TabView(selection: $page) {
                PromisePage().tag(0)
                HowItWorksPage().tag(1)
                SourcePage(choice: $choice).tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            PageIndicator(page: page, count: Self.lastPage + 1)
                .padding(.bottom, Spacing.m)
        }
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity)
        .safeAreaInset(edge: .bottom) {
            Button(action: advance) {
                Text(buttonTitle)
            }
            .buttonStyle(.steadyPrimary)
            .disabled(isFinishing)
            .padding(.horizontal, Spacing.l)
            .padding(.bottom, Spacing.s)
            .frame(maxWidth: 520)
        }
        .background(SteadyColor.bg.ignoresSafeArea())
    }

    private var buttonTitle: LocalizedStringKey {
        switch page {
        case 0: "Continuer"
        case 1: "J’ai compris"
        default: choice == .health ? "Continuer avec Santé" : "Continuer en mode démo"
        }
    }

    private func advance() {
        if page < Self.lastPage {
            withAnimation { page += 1 }
            return
        }
        isFinishing = true
        Task {
            await model.completeOnboarding(with: choice)
            isFinishing = false
        }
    }
}

private struct PromisePage: View {
    @ScaledMetric(relativeTo: .largeTitle) private var scoreSize: CGFloat = 64

    private let sample = [
        RingSegment(kind: .sleep, points: 36),
        RingSegment(kind: .restingHeartRate, points: 27),
        RingSegment(kind: .steps, points: 25),
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.xl) {
                SteadyRing(segments: sample, metrics: .onboarding) {
                    VStack(spacing: 0) {
                        Text(88, format: .number)
                            .font(.steadyScore(scoreSize))
                            .foregroundStyle(SteadyColor.textPrimary)
                        Text("exemple")
                            .font(.steadyCaption)
                            .foregroundStyle(SteadyColor.textTertiary)
                    }
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                }
                .dynamicTypeSize(...DynamicTypeSize.accessibility3)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Exemple de score")
                .accessibilityValue("88 sur 100")

                Text("Ta forme du jour, en un chiffre")
                    .font(.steadyScreenTitle)
                    .foregroundStyle(SteadyColor.textPrimary)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                Text("Chaque matin, Steady résume ta nuit, ta FC au repos et tes pas en un score de 0 à 100.")
                    .font(.steadyBody)
                    .foregroundStyle(SteadyColor.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, Spacing.l)
            .padding(.top, Spacing.xxl)
        }
    }
}

private struct HowItWorksPage: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.l) {
                Text("Comment ça marche")
                    .font(.steadyScreenTitle)
                    .foregroundStyle(SteadyColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                row(symbol: "moon.zzz.fill", color: SteadyColor.sleep,
                    title: "Sommeil", text: "Durée de la nuit, par rapport à ton objectif.")
                row(symbol: "heart.fill", color: SteadyColor.heart,
                    title: "FC au repos", text: "Comparée à ta propre moyenne.")
                row(symbol: "figure.walk", color: SteadyColor.steps,
                    title: "Pas", text: "Ceux d’hier, par rapport à ton objectif.")
                row(symbol: "face.smiling", color: SteadyColor.mood,
                    title: "Check-in", text: "Énergie et humeur, en 10 secondes. Hors score.")
                DisclaimerCard()
            }
            .padding(.horizontal, Spacing.l)
            .padding(.top, Spacing.xl)
        }
    }

    private func row(symbol: String, color: Color, title: LocalizedStringKey, text: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: Spacing.s) {
            IconBadge(symbol: symbol, color: color, size: 44)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(title)
                    .font(.steadyHeadline)
                    .foregroundStyle(SteadyColor.textPrimary)
                Text(text)
                    .font(.steadyLabel)
                    .foregroundStyle(SteadyColor.textSecondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// « Steady n’est pas un dispositif médical » card.
struct DisclaimerCard: View {
    var body: some View {
        HStack(alignment: .top, spacing: Spacing.s) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(SteadyColor.warning)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text("Steady n’est pas un dispositif médical")
                    .font(.steadyHeadline)
                    .foregroundStyle(SteadyColor.textPrimary)
                Text("Le score est indicatif. Il ne pose aucun diagnostic et ne remplace pas l’avis d’un professionnel de santé.")
                    .font(.steadyLabel)
                    .foregroundStyle(SteadyColor.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.m)
        .background(SteadyColor.warning.opacity(0.12), in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

private struct SourcePage: View {
    @Binding var choice: DataSourceKind

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.m) {
                Text("D’où viennent les données\u{00A0}?")
                    .font(.steadyScreenTitle)
                    .foregroundStyle(SteadyColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("Tu pourras changer à tout moment dans Réglages.")
                    .font(.steadyBody)
                    .foregroundStyle(SteadyColor.textSecondary)
                if HealthKitSource.isAvailable {
                    option(.health, symbol: "heart.text.square.fill", color: SteadyColor.heart,
                           title: "Apple Santé",
                           text: "Lecture seule\u{00A0}: sommeil, FC au repos et pas. Les données restent sur tes appareils.")
                }
                option(.demo, symbol: "sparkles", color: SteadyColor.accent,
                       title: "Mode démo",
                       text: "Des données fictives, sans autorisation. Idéal pour découvrir.")
            }
            .padding(.horizontal, Spacing.l)
            .padding(.top, Spacing.xl)
        }
    }

    private func option(_ kind: DataSourceKind, symbol: String, color: Color,
                        title: LocalizedStringKey, text: LocalizedStringKey) -> some View {
        let isSelected = choice == kind
        return Button {
            withAnimation(Motion.select) { choice = kind }
        } label: {
            HStack(alignment: .top, spacing: Spacing.s) {
                IconBadge(symbol: symbol, color: color)
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(title)
                        .font(.steadyHeadline)
                        .foregroundStyle(SteadyColor.textPrimary)
                    Text(text)
                        .font(.steadyLabel)
                        .foregroundStyle(SteadyColor.textSecondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? SteadyColor.accent : SteadyColor.textTertiary)
                    .accessibilityHidden(true)
            }
            .padding(Spacing.m)
            .background(SteadyColor.surface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .strokeBorder(isSelected ? SteadyColor.accent : .clear, lineWidth: 2)
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityHint("Touche deux fois pour choisir cette source.")
        .sensoryFeedback(.selection, trigger: choice)
    }
}

private struct PageIndicator: View {
    let page: Int
    let count: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<count, id: \.self) { index in
                Capsule()
                    .fill(index == page ? SteadyColor.accent : SteadyColor.ringTrack)
                    .frame(width: index == page ? 22 : 8, height: 8)
            }
        }
        .animation(Motion.select, value: page)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Page")
        .accessibilityValue("Page \(page + 1) sur \(count)")
    }
}
