import SteadyCore
import SteadyDesign
import SteadyPlatform
import SwiftUI

/// Settings (docs/design/SPECS.md § 6).
struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @State private var confirmsDeletion = false
    @State private var deletedCount = 0

    var body: some View {
        @Bindable var settings = model.settings
        Form {
            Section {
                Picker(selection: sourceBinding) {
                    if HealthKitSource.isAvailable {
                        Text("Apple Santé").tag(DataSourceKind.health)
                    }
                    Text("Mode démo").tag(DataSourceKind.demo)
                } label: {
                    RowLabel(title: "Source", symbol: model.isDemo ? "sparkles" : "heart.text.square.fill",
                             color: model.isDemo ? SteadyColor.accent : SteadyColor.heart)
                }
                .pickerStyle(.navigationLink)
            } header: {
                Text("Source des données")
            } footer: {
                if model.isDemo {
                    Text("En mode démo, rien n’est lu dans Santé.")
                } else {
                    Text("Steady lit Santé en lecture seule. Pour retirer l’accès à Santé\u{00A0}: Réglages › Santé › Accès aux données et appareils.")
                }
            }

            Section("Objectifs") {
                Stepper(value: $settings.sleepGoal, in: Goals.sleepRange, step: Goals.sleepStep) {
                    LabeledContent {
                        Text(SteadyFormat.duration(settings.sleepGoal))
                    } label: {
                        RowLabel(title: "Sommeil", symbol: "moon.zzz.fill", color: SteadyColor.sleep)
                    }
                }
                Stepper(value: $settings.stepGoal, in: Goals.stepsRange, step: Goals.stepsStep) {
                    LabeledContent {
                        Text(SteadyFormat.number(settings.stepGoal))
                    } label: {
                        RowLabel(title: "Pas par jour", symbol: "figure.walk", color: SteadyColor.steps)
                    }
                }
            }
            .onChange(of: settings.goals) { _, _ in model.recompute() }

            Section("Apparence") {
                Picker(selection: $settings.theme) {
                    Text("Système").tag(AppTheme.system)
                    Text("Sombre").tag(AppTheme.dark)
                    Text("Clair").tag(AppTheme.light)
                } label: {
                    RowLabel(title: "Thème", symbol: "circle.lefthalf.filled", color: SteadyColor.textTertiary)
                }
            }

            Section {
                Button(role: .destructive) {
                    confirmsDeletion = true
                } label: {
                    Label("Tout supprimer", systemImage: "trash")
                        .foregroundStyle(SteadyColor.danger)
                }
                .accessibilityHint("Demande une confirmation.")
            } header: {
                Text("Données")
            } footer: {
                Text("Supprime les check-ins et les réglages de Steady. Tes données Santé ne sont pas touchées.")
            }

            Section("À propos") {
                Button {
                    model.isScoreInfoPresented = true
                } label: {
                    RowLabel(title: "Calcul du score", symbol: "circle.dashed", color: SteadyColor.accent)
                }
                .foregroundStyle(SteadyColor.textPrimary)
                NavigationLink {
                    InfoTextView(title: "Avertissement", paragraphs: [
                        "Steady n’est pas un dispositif médical.",
                        "Le score est indicatif. Il ne pose aucun diagnostic et ne remplace pas l’avis d’un professionnel de santé.",
                    ])
                } label: {
                    RowLabel(title: "Avertissement", symbol: "exclamationmark.triangle", color: SteadyColor.warning)
                }
                NavigationLink {
                    InfoTextView(title: "Confidentialité", paragraphs: [
                        "Steady n’envoie aucune donnée. Pas de compte, pas de serveur, pas de suivi.",
                        "Tes données Santé sont lues sur tes appareils et n’en sortent pas. Seul un résumé du score est envoyé à ton Apple Watch.",
                    ])
                } label: {
                    RowLabel(title: "Confidentialité", symbol: "hand.raised", color: SteadyColor.sleep)
                }
                if SteadyFlags.showsSourceCodeLink, let url = SteadyFlags.sourceCodeURL {
                    Link(destination: url) {
                        RowLabel(title: "Code source", symbol: "chevron.left.forwardslash.chevron.right",
                                 color: SteadyColor.textTertiary)
                    }
                }
                LabeledContent {
                    Text(verbatim: versionText)
                } label: {
                    RowLabel(title: "Version", symbol: "info.circle", color: SteadyColor.textTertiary)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(SteadyColor.bg.ignoresSafeArea())
        .navigationTitle("Réglages")
        .confirmationDialog("Tout supprimer\u{00A0}?", isPresented: $confirmsDeletion, titleVisibility: .visible) {
            Button("Tout supprimer", role: .destructive) {
                deletedCount += 1
                model.deleteEverything()
            }
            Button("Annuler", role: .cancel) {}
        } message: {
            Text("Les check-ins et les réglages de Steady seront effacés de cet iPhone et de l’Apple Watch. Action irréversible.")
        }
        .sensoryFeedback(.success, trigger: deletedCount)
    }

    private var sourceBinding: Binding<DataSourceKind> {
        Binding(
            get: { model.settings.source },
            set: { newValue in Task { await model.select(source: newValue) } }
        )
    }

    private var versionText: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }
}

/// Settings row label with a 30 × 30 filled icon (iOS Settings style).
struct RowLabel: View {
    let title: LocalizedStringKey
    let symbol: String
    let color: Color

    var body: some View {
        Label {
            Text(title)
        } icon: {
            Image(systemName: symbol)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(color, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                .accessibilityHidden(true)
        }
    }
}

/// Simple text page (disclaimer, privacy).
struct InfoTextView: View {
    let title: LocalizedStringKey
    let paragraphs: [LocalizedStringKey]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.m) {
                ForEach(paragraphs.indices, id: \.self) { index in
                    Text(paragraphs[index])
                        .font(.steadyBody)
                        .foregroundStyle(SteadyColor.textPrimary)
                }
            }
            .padding(Spacing.m)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(SteadyColor.bg.ignoresSafeArea())
        .navigationTitle(title)
    }
}

/// « Calcul du score » sheet (docs/design/SPECS.md § 1).
struct ScoreInfoSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Ton score va de 0 à 100. Il additionne trois facteurs lus dans Santé.")
                    row(.sleep, "Sommeil — jusqu’à 40 points, selon ton objectif de nuit.")
                    row(.restingHeartRate, "FC au repos — jusqu’à 30 points, comparée à ta propre moyenne sur 14 jours.")
                    row(.steps, "Pas — jusqu’à 30 points, ceux d’hier selon ton objectif.")
                    Text("Si un facteur manque, le score est partiel\u{00A0}: il est calculé sur les facteurs disponibles et clairement signalé.")
                    Text("Le check-in énergie et humeur n’entre pas dans le score.")
                }
                Section {
                    DisclaimerCard()
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }
            }
            .font(.steadyBody)
            .navigationTitle("Calcul du score")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("OK") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func row(_ kind: FactorKind, _ text: LocalizedStringKey) -> some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: kind.symbol).foregroundStyle(kind.color)
        }
    }
}
