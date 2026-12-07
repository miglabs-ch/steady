import SteadyCore
import SteadyDesign
import SwiftUI

/// W2 — Check-in in two steps (energy, then mood) with the Digital Crown.
struct WatchCheckInView: View {
    @Environment(WatchModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    @State private var step = 0
    @State private var energy: Double
    @State private var mood: Double
    @State private var saved = false
    @ScaledMetric(relativeTo: .largeTitle) private var numberSize: CGFloat = 64

    init(initialEnergy: Int, initialMood: Int) {
        _energy = State(initialValue: Double(initialEnergy))
        _mood = State(initialValue: Double(initialMood))
    }

    private var isEnergy: Bool { step == 0 }
    private var color: Color { isEnergy ? SteadyColor.energy : SteadyColor.mood }
    private var title: String { isEnergy ? String(localized: "Énergie") : String(localized: "Humeur") }
    private var value: Int { Int((isEnergy ? energy : mood).rounded()) }
    private var word: String { isEnergy ? RatingWords.energy(value) : RatingWords.mood(value) }

    var body: some View {
        VStack(spacing: 6) {
            if saved {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(SteadyColor.accent)
                    .transition(.scale.combined(with: .opacity))
                Text("Enregistré")
                    .font(.steadyHeadline)
            } else {
                HStack {
                    Image(systemName: isEnergy ? "bolt.fill" : "face.smiling")
                    Text(value, format: .number)
                        .font(.steadyScore(numberSize))
                        .contentTransition(.numericText(value: Double(value)))
                }
                .foregroundStyle(color)
                .focusable()
                .digitalCrownRotation(isEnergy ? $energy : $mood, from: 1, through: 5, by: 1,
                                      sensitivity: .low, isContinuous: false, isHapticFeedbackEnabled: true)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(title)
                .accessibilityValue(String(localized: "\(value) sur 5, \(word.lowercased())"))
                .accessibilityHint("Tourne la Digital Crown ou balaye vers le haut ou le bas.")
                .accessibilityAdjustableAction { direction in
                    switch direction {
                    case .increment: set(value + 1)
                    case .decrement: set(value - 1)
                    @unknown default: break
                    }
                }

                Text(word)
                    .font(.footnote)
                    .foregroundStyle(SteadyColor.watchText)

                HStack(spacing: 6) {
                    ForEach(CheckIn.ratingRange, id: \.self) { rating in
                        Circle()
                            .fill(rating <= value ? color : SteadyColor.watchPill)
                            .frame(width: 10, height: 10)
                            .frame(width: 22, height: 22)
                            .contentShape(Rectangle())
                            .onTapGesture { set(rating) }
                    }
                }
                .accessibilityHidden(true)

                Button(isEnergy ? LocalizedStringKey("Suivant") : LocalizedStringKey("Enregistrer"), action: next)
                    .buttonStyle(.borderedProminent)
                    .tint(color)
                    .foregroundStyle(Color(hex: 0x10140A))
            }
        }
        .padding(.horizontal, 10)
        .navigationTitle {
            Group {
                if isEnergy {
                    Text("\(title) · 1 sur 2")
                } else {
                    Text("\(title) · 2 sur 2")
                }
            }
            .foregroundStyle(color)
        }
        .sensoryFeedback(.success, trigger: saved)
    }

    private func set(_ rating: Int) {
        let clamped = CheckIn.clampRating(rating)
        if isEnergy { energy = Double(clamped) } else { mood = Double(clamped) }
    }

    private func next() {
        if isEnergy {
            withAnimation { step = 1 }
            return
        }
        model.saveCheckIn(energy: Int(energy.rounded()), mood: Int(mood.rounded()))
        withAnimation { saved = true }
        Task {
            try? await Task.sleep(for: .seconds(0.6))
            dismiss()
        }
    }
}
