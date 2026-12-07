import Charts
import SteadyCore
import SteadyDesign
import SwiftUI

/// Trends tab: 7 or 30 days, one metric at a time, and the detail of the selected day.
struct TrendsView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        ScrollView {
            TrendsContent()
                .padding(.horizontal, Spacing.m)
                .padding(.bottom, Spacing.xl)
        }
        .background(SteadyColor.bg.ignoresSafeArea())
        .navigationTitle("Tendances")
        .toolbar {
            if model.isDemo {
                ToolbarItem(placement: .topBarTrailing) { DemoChip() }
            }
        }
        .refreshable { await model.refresh() }
    }
}

/// Content shared by the Trends tab and the iPad column.
struct TrendsContent: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model
        VStack(alignment: .leading, spacing: Spacing.s) {
            if model.dashboard?.status == .accessDenied {
                AccessDeniedView()
            } else {
                Picker("Période", selection: $model.trendsPeriod) {
                    Text("7 jours").tag(TrendPeriod.week)
                    Text("30 jours").tag(TrendPeriod.month)
                }
                .pickerStyle(.segmented)

                metricChips
                ChartCard(metric: model.trendsMetric, period: model.trendsPeriod)
                DayDetailCard(day: selectedDay)
            }
        }
    }

    private var selectedDay: Date {
        model.trendsSelectedDay ?? model.today
    }

    private var metricChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.xs) {
                ForEach(TrendMetric.allCases, id: \.self) { metric in
                    let isSelected = metric == model.trendsMetric
                    Button {
                        withAnimation(Motion.select) { model.trendsMetric = metric }
                    } label: {
                        Text(metric.title)
                            .font(.steadyHeadline)
                            .foregroundStyle(isSelected ? SteadyColor.onAccent : SteadyColor.textPrimary)
                            .padding(.horizontal, Spacing.m)
                            .frame(minHeight: 44)
                            .background(isSelected ? SteadyColor.accent : SteadyColor.surface, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .hoverEffect(.highlight)
                    .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
                }
            }
        }
    }
}

/// Bars (or points for energy and mood) with the period average.
struct ChartCard: View {
    let metric: TrendMetric
    let period: TrendPeriod

    @Environment(AppModel.self) private var model
    @State private var rawSelection: Date?

    private var points: [TrendPoint] { model.series(metric, period: period) }
    private var average: Double? { TrendMath.average(points) }
    private var selectedDay: Date { model.trendsSelectedDay ?? model.today }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            HStack(alignment: .firstTextBaseline) {
                Text(metric.title)
                    .font(.steadyCardTitle)
                    .foregroundStyle(SteadyColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if let average {
                    VStack(alignment: .trailing, spacing: 0) {
                        Text("Moyenne")
                            .font(.steadyCaption)
                            .foregroundStyle(SteadyColor.textTertiary)
                        Text(TrendValueFormat.text(average, metric: metric))
                            .font(.steadyValue)
                            .foregroundStyle(SteadyColor.textPrimary)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            chart
                .frame(height: 200)
        }
        .steadyCard()
    }

    private var chart: some View {
        Chart {
            ForEach(points) { point in
                if let value = point.value {
                    let isSelected = model.calendar.isDate(point.day, inSameDayAs: selectedDay)
                    if metric.isRating {
                        LineMark(x: .value("Jour", point.day, unit: .day), y: .value(metric.title, value))
                            .foregroundStyle(metric.color.opacity(0.5))
                            .interpolationMethod(.monotone)
                        PointMark(x: .value("Jour", point.day, unit: .day), y: .value(metric.title, value))
                            .foregroundStyle(isSelected ? metric.color : SteadyColor.chartMuted)
                            .symbolSize(isSelected ? 120 : 50)
                            .accessibilityLabel(SteadyFormat.weekdayAndDate(point.day))
                            .accessibilityValue(TrendValueFormat.text(value, metric: metric))
                    } else {
                        BarMark(x: .value("Jour", point.day, unit: .day), y: .value(metric.title, value))
                            .foregroundStyle(isSelected ? metric.color : SteadyColor.chartMuted)
                            .cornerRadius(period == .week ? 8 : 4)
                            .accessibilityLabel(SteadyFormat.weekdayAndDate(point.day))
                            .accessibilityValue(TrendValueFormat.text(value, metric: metric))
                    }
                }
            }
            if let average {
                RuleMark(y: .value("Moyenne", average))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                    .foregroundStyle(SteadyColor.textTertiary)
                    .annotation(position: .top, alignment: .trailing) {
                        Text("moy. \(TrendValueFormat.text(average, metric: metric))")
                            .font(.steadyCaption)
                            .foregroundStyle(SteadyColor.textTertiary)
                    }
                    .accessibilityHidden(true)
            }
        }
        .chartYAxis(.hidden)
        .chartYScale(domain: yDomain)
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: period == .week ? 1 : 7)) { _ in
                if period == .week {
                    AxisValueLabel(format: .dateTime.weekday(.narrow), centered: true)
                } else {
                    AxisValueLabel(format: .dateTime.day(.twoDigits).month(.twoDigits))
                }
            }
        }
        .chartXSelection(value: $rawSelection)
        .onChange(of: rawSelection) { _, newValue in
            guard let newValue else { return }
            withAnimation(Motion.daySelect) {
                model.trendsSelectedDay = model.calendar.startOfDay(for: newValue)
            }
        }
        .focusable()
        .onKeyPress(.leftArrow) { moveSelection(by: -1) }
        .onKeyPress(.rightArrow) { moveSelection(by: 1) }
        .accessibilityLabel(String(localized: "\(metric.title) sur \(period.rawValue) jours"))
    }

    private var yDomain: ClosedRange<Double> {
        if let fixed = metric.fixedDomain {
            return metric.isRating ? (fixed.lowerBound - 0.5)...(fixed.upperBound + 0.5) : fixed
        }
        let maximum = points.compactMap(\.value).max() ?? 1
        return 0...max(maximum * 1.1, 1)
    }

    private func moveSelection(by days: Int) -> KeyPress.Result {
        let all = model.trendDays(period)
        guard let index = all.firstIndex(where: { model.calendar.isDate($0, inSameDayAs: selectedDay) }) else {
            return .ignored
        }
        let next = min(max(index + days, 0), all.count - 1)
        withAnimation(Motion.daySelect) { model.trendsSelectedDay = all[next] }
        return .handled
    }
}

/// Detail of the selected day: score, factors and check-in.
struct DayDetailCard: View {
    let day: Date

    @Environment(AppModel.self) private var model

    var body: some View {
        let score = model.score(on: day)
        let checkIn = model.checkIn(on: day)
        VStack(alignment: .leading, spacing: Spacing.s) {
            HStack {
                Text(SteadyFormat.weekdayAndDate(day))
                    .font(.steadyHeadline)
                    .foregroundStyle(SteadyColor.textPrimary)
                Spacer()
                Text(score.map { $0.value.formatted() } ?? "—")
                    .font(.steadyValue)
                    .foregroundStyle(SteadyColor.accent)
            }
            if score == nil && model.metrics(on: day) == nil {
                Text("Pas de données ce jour-là")
                    .font(.steadyLabel)
                    .foregroundStyle(SteadyColor.textSecondary)
            } else {
                ForEach(FactorKind.allCases, id: \.self) { kind in
                    factorRow(kind, factor: score?.factor(kind))
                }
            }
            Divider().overlay(SteadyColor.separator)
            if let checkIn {
                HStack(spacing: Spacing.m) {
                    Label(RatingWords.energy(checkIn.energy), systemImage: "bolt.fill")
                        .foregroundStyle(SteadyColor.energy)
                    Label(RatingWords.mood(checkIn.mood), systemImage: "face.smiling")
                        .foregroundStyle(SteadyColor.mood)
                }
                .font(.steadyLabel)
            } else {
                Text("Pas de check-in ce jour-là")
                    .font(.steadyLabel)
                    .foregroundStyle(SteadyColor.textSecondary)
            }
        }
        .steadyCard()
        .accessibilityElement(children: .combine)
    }

    private func factorRow(_ kind: FactorKind, factor: Factor?) -> some View {
        HStack(spacing: Spacing.s) {
            Image(systemName: kind.symbol)
                .foregroundStyle(kind.color)
                .frame(width: 24)
                .accessibilityHidden(true)
            Text(kind.title)
                .font(.steadyLabel)
                .foregroundStyle(SteadyColor.textSecondary)
            Spacer()
            Text(factor.map(SteadyFormat.value(of:)) ?? "—")
                .font(.steadyLabel)
                .foregroundStyle(SteadyColor.textPrimary)
            Text(verbatim: factor.map { "+\($0.points)" } ?? "")
                .font(.steadyHeadline)
                .monospacedDigit()
                .foregroundStyle(kind.color)
                .frame(minWidth: 36, alignment: .trailing)
        }
    }
}

/// Value of a trend metric, formatted for display.
enum TrendValueFormat {
    static func text(_ value: Double, metric: TrendMetric) -> String {
        switch metric {
        case .score: Int(value.rounded()).formatted()
        case .sleep: SteadyFormat.duration(value * 3600)
        case .restingHeartRate: SteadyFormat.bpm(value)
        case .steps: Int(value.rounded()).formatted()
        case .energy, .mood: value.formatted(.number.precision(.fractionLength(0...1)))
        }
    }
}
