import SteadyCore
import SteadyDesign
import SwiftUI

/// Energy and mood check-in (docs/design/SPECS.md § 4). One per day: reopening edits it.
struct CheckInSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    private let existing: CheckIn?
    @State private var energy: Int?
    @State private var mood: Int?
    @State private var note: String
    @State private var confirmsDiscard = false
    @State private var savedCount = 0

    init(existing: CheckIn?) {
        self.existing = existing
        _energy = State(initialValue: existing?.energy)
        _mood = State(initialValue: existing?.mood)
        _note = State(initialValue: existing?.note ?? "")
    }

    private var hasChanges: Bool {
        energy != existing?.energy || mood != existing?.mood || note != (existing?.note ?? "")
    }

    private var canSave: Bool { energy != nil && mood != nil }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.s) {
                    Text(SteadyFormat.weekdayAndDate(model.today) + " · " + SteadyFormat.time(Date()))
                        .font(.steadyLabel)
                        .foregroundStyle(SteadyColor.textSecondary)
                    RatingScale(title: String(localized: "Énergie"), symbol: "bolt.fill",
                                color: SteadyColor.energy, value: $energy, word: RatingWords.energy)
                    RatingScale(title: String(localized: "Humeur"), symbol: "face.smiling",
                                color: SteadyColor.mood, value: $mood, word: RatingWords.mood)
                    noteField
                    Text("Le check-in n’entre pas dans le score. Il s’affiche à côté, dans Tendances.")
                        .font(.footnote)
                        .foregroundStyle(SteadyColor.textTertiary)
                }
                .padding(.horizontal, Spacing.m)
                .padding(.bottom, Spacing.xl)
            }
            .background(SteadyColor.bg.ignoresSafeArea())
            .navigationTitle("Check-in")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler", action: cancel)
                        .keyboardShortcut(.cancelAction)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer", action: save)
                        .disabled(!canSave)
                        .keyboardShortcut(.return, modifiers: .command)
                }
            }
            .confirmationDialog("Abandonner ce check-in\u{00A0}?", isPresented: $confirmsDiscard, titleVisibility: .visible) {
                Button("Abandonner", role: .destructive) { dismiss() }
                Button("Continuer", role: .cancel) {}
            }
        }
        .interactiveDismissDisabled(hasChanges)
        .presentationDetents([.large])
        .sensoryFeedback(.success, trigger: savedCount)
    }

    private var noteField: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack {
                Text("Note")
                    .font(.steadyHeadline)
                    .foregroundStyle(SteadyColor.textPrimary)
                Text("Facultatif")
                    .font(.steadyCaption)
                    .foregroundStyle(SteadyColor.textTertiary)
            }
            .accessibilityHidden(true)
            TextField("Un mot sur ta journée…", text: $note, axis: .vertical)
                .lineLimit(3...6)
                .padding(Spacing.s)
                .background(SteadyColor.raised, in: RoundedRectangle(cornerRadius: Radius.pill, style: .continuous))
                .onChange(of: note) { _, newValue in
                    let limited = CheckIn.limitNote(newValue)
                    if limited != newValue { note = limited }
                }
                .accessibilityLabel("Note, facultatif")
                .accessibilityHint("140 caractères maximum.")
            Text(verbatim: "\(note.count) / \(CheckIn.noteLimit)")
                .font(.steadyCaption)
                .monospacedDigit()
                .foregroundStyle(SteadyColor.textTertiary)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .accessibilityHidden(true)
        }
        .steadyCard()
    }

    private func cancel() {
        if hasChanges {
            confirmsDiscard = true
        } else {
            dismiss()
        }
    }

    private func save() {
        guard let energy, let mood else { return }
        model.saveToday(energy: energy, mood: mood, note: note)
        savedCount += 1
        dismiss()
    }
}

/// 1–5 scale: five equal pills, one adjustable element for VoiceOver.
struct RatingScale: View {
    let title: String
    let symbol: String
    let color: Color
    @Binding var value: Int?
    let word: (Int) -> String

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            HStack {
                Label {
                    Text(title)
                } icon: {
                    Image(systemName: symbol).foregroundStyle(color)
                }
                .font(.steadyHeadline)
                .foregroundStyle(SteadyColor.textPrimary)
                Spacer()
                if let value {
                    Text(word(value))
                        .font(.steadyHeadline)
                        .foregroundStyle(color)
                }
            }
            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: Spacing.xs) {
                    ForEach(CheckIn.ratingRange, id: \.self) { rating in
                        pill(rating, showsWord: true)
                    }
                }
            } else {
                HStack(spacing: Spacing.xs) {
                    ForEach(CheckIn.ratingRange, id: \.self) { rating in
                        pill(rating, showsWord: false)
                    }
                }
                HStack {
                    Text(word(1))
                    Spacer()
                    Text(word(5))
                }
                .font(.caption)
                .foregroundStyle(SteadyColor.textTertiary)
            }
        }
        .steadyCard()
        .focusable()
        .focused($isFocused)
        .onKeyPress(characters: CharacterSet(charactersIn: "12345")) { press in
            guard let rating = Int(press.characters) else { return .ignored }
            select(rating)
            return .handled
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(spokenValue)
        .accessibilityHint("Balaye vers le haut ou le bas pour changer.")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: select(min((value ?? 0) + 1, 5))
            case .decrement: select(max((value ?? 2) - 1, 1))
            @unknown default: break
            }
        }
        .sensoryFeedback(.selection, trigger: value)
    }

    private var spokenValue: String {
        guard let value else { return String(localized: "Non choisie") }
        return String(localized: "\(value) sur 5, \(word(value).lowercased())")
    }

    private func select(_ rating: Int) {
        withAnimation(Motion.select) { value = rating }
    }

    private func pill(_ rating: Int, showsWord: Bool) -> some View {
        let isSelected = value == rating
        return Button {
            select(rating)
        } label: {
            HStack {
                Text(rating, format: .number)
                    .font(.steadyValue)
                if showsWord {
                    Text(word(rating))
                        .font(.steadyBody)
                    Spacer()
                }
            }
            .foregroundStyle(isSelected ? SteadyColor.onMetric : SteadyColor.textPrimary)
            .padding(.horizontal, showsWord ? Spacing.m : 0)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(isSelected ? color : SteadyColor.raised,
                        in: RoundedRectangle(cornerRadius: Radius.pill, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
