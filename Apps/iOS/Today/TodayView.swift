import SteadyCore
import SteadyDesign
import SwiftUI

/// Today tab (iPhone and compact iPad).
struct TodayView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        TodayContent(ringMetrics: .phone)
            .background(SteadyColor.bg.ignoresSafeArea())
            .navigationTitle("Aujourd’hui")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        model.isScoreInfoPresented = true
                    } label: {
                        Label("Calcul du score", systemImage: "info.circle")
                    }
                }
            }
    }
}

/// Scrollable content of Today, shared with the iPad column layout.
struct TodayContent: View {
    let ringMetrics: RingMetrics

    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.s) {
                header
                if let dashboard = model.dashboard {
                    content(dashboard)
                } else {
                    ProgressView()
                        .frame(maxWidth: .infinity, minHeight: 200)
                }
            }
            .padding(.horizontal, Spacing.m)
            .padding(.bottom, Spacing.xl)
        }
        .refreshable { await model.refresh() }
    }

    private var header: some View {
        HStack {
            Text(SteadyFormat.weekdayAndDate(model.today))
                .font(.steadyLabel)
                .foregroundStyle(SteadyColor.textSecondary)
            Spacer()
            if model.isDemo {
                DemoChip()
            }
        }
    }

    @ViewBuilder
    private func content(_ dashboard: Dashboard) -> some View {
        switch dashboard.status {
        case .accessDenied:
            AccessDeniedView()
        case .firstDay:
            FirstDayHeroCard(ringMetrics: ringMetrics)
            CheckInSection(firstTime: true)
            StepsSoFarCard(steps: dashboard.today?.steps)
            CalibrationCard(days: dashboard.calibratedDays)
        case .ready, .noData:
            ScoreHeroCard(dashboard: dashboard, ringMetrics: ringMetrics) {
                model.trendsMetric = .score
                model.trendsSelectedDay = dashboard.day
                model.section = .trends
            }
            CheckInSection(firstTime: false)
            factors(dashboard)
            if dashboard.isCalibrating {
                CalibrationCard(days: dashboard.calibratedDays)
            }
        }
    }

    private func factors(_ dashboard: Dashboard) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            HStack {
                Text("Facteurs")
                    .font(.steadyCardTitle)
                    .foregroundStyle(SteadyColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button("Calcul du score") { model.isScoreInfoPresented = true }
                    .font(.steadyLabel)
                    .frame(minHeight: 44)
            }
            .padding(.top, Spacing.xs)

            ForEach(FactorKind.allCases, id: \.self) { kind in
                if let factor = dashboard.score?.factor(kind) {
                    FactorCard(factor: factor) { openTrends(for: kind) }
                } else {
                    MissingFactorCard(kind: kind, day: dashboard.day)
                }
            }
        }
    }

    private func openTrends(for kind: FactorKind) {
        switch kind {
        case .sleep: model.trendsMetric = .sleep
        case .restingHeartRate: model.trendsMetric = .restingHeartRate
        case .steps: model.trendsMetric = .steps
        }
        model.trendsSelectedDay = model.today
        model.section = .trends
    }
}

/// Primary « Faire mon check-in » button, or the summary of today’s check-in.
struct CheckInSection: View {
    let firstTime: Bool

    @Environment(AppModel.self) private var model

    var body: some View {
        if let checkIn = model.todayCheckIn {
            HStack(spacing: Spacing.s) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title2)
                    .foregroundStyle(SteadyColor.accent)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text("Check-in fait à \(SteadyFormat.time(checkIn.updatedAt))")
                        .font(.steadyHeadline)
                        .foregroundStyle(SteadyColor.textPrimary)
                    Text("Énergie\u{00A0}: \(RatingWords.energy(checkIn.energy)) · Humeur\u{00A0}: \(RatingWords.mood(checkIn.mood))")
                        .font(.steadyLabel)
                        .foregroundStyle(SteadyColor.textSecondary)
                }
                .accessibilityElement(children: .combine)
                Spacer(minLength: 0)
                Button("Modifier") { model.isCheckInPresented = true }
                    .font(.steadyHeadline)
                    .frame(minWidth: 44, minHeight: 44)
            }
            .steadyCard()
        } else {
            Button {
                model.isCheckInPresented = true
            } label: {
                Label(firstTime ? LocalizedStringKey("Faire mon premier check-in") : LocalizedStringKey("Faire mon check-in"),
                      systemImage: "square.and.pencil")
            }
            .buttonStyle(.steadyPrimary)
            .accessibilityHint("Ouvre le check-in énergie et humeur.")
        }
    }
}
