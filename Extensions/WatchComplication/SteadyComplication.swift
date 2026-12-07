import SteadyCore
import SteadyDesign
import SteadyPlatform
import SwiftUI
import WidgetKit

struct ScoreEntry: TimelineEntry {
    let date: Date
    let payload: WatchPayload?

    /// Today’s score only; an old one shows « — ».
    var score: ReadinessScore? {
        guard let payload, Calendar.autoupdatingCurrent.isDate(payload.day, inSameDayAs: date) else { return nil }
        return payload.score
    }

    static let sample = ScoreEntry(date: .now, payload: WatchPayload(
        day: .now,
        status: .ready,
        score: ReadinessScore(value: 82, factors: [
            Factor(kind: .sleep, points: 32, contribution: 32, detail: .sleep(duration: 23_040, goal: 28_800)),
            Factor(kind: .restingHeartRate, points: 24, contribution: 24, detail: .restingHeartRate(bpm: 62, baseline: 60)),
            Factor(kind: .steps, points: 26, contribution: 26, detail: .steps(count: 6_840, goal: 8_000)),
        ], missing: []),
        checkIn: nil,
        isDemo: true,
        generatedAt: .now
    ))
}

/// Reads the last payload saved by the watch app; refreshes every 2 hours.
struct ScoreProvider: TimelineProvider {
    let store = SharedSnapshotStore()

    func placeholder(in context: Context) -> ScoreEntry { .sample }

    func getSnapshot(in context: Context, completion: @escaping (ScoreEntry) -> Void) {
        completion(context.isPreview ? .sample : ScoreEntry(date: .now, payload: store.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ScoreEntry>) -> Void) {
        let now = Date.now
        let entry = ScoreEntry(date: now, payload: store.load())
        let next = now.addingTimeInterval(2 * 3600)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

@main
struct SteadyComplication: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SteadyScore", provider: ScoreProvider()) { entry in
            ComplicationView(entry: entry)
        }
        .configurationDisplayName("Score Steady")
        .description("Ton score de forme du jour.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular])
    }
}

struct ComplicationView: View {
    let entry: ScoreEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .accessoryRectangular:
            RectangularComplication(score: entry.score)
                .containerBackground(.clear, for: .widget)
        default:
            CircularComplication(score: entry.score)
                .containerBackground(for: .widget) { AccessoryWidgetBackground() }
        }
    }
}

/// Segmented ring (line 5) with the score in the middle.
struct CircularComplication: View {
    let score: ReadinessScore?

    var body: some View {
        GeometryReader { proxy in
            let diameter = min(proxy.size.width, proxy.size.height) - 4
            let lineWidth: CGFloat = 5
            let arcs = RingGeometry.arcs(for: RingSegment.segments(of: score), diameter: diameter, lineWidth: lineWidth)
            ZStack {
                Circle()
                    .stroke(.white.opacity(0.2), lineWidth: lineWidth)
                    .padding(lineWidth / 2)
                ZStack {
                    ForEach(arcs) { arc in
                        Circle()
                            .trim(from: arc.from, to: arc.to)
                            .stroke(arc.kind.color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                            .padding(lineWidth / 2)
                            .rotationEffect(.degrees(-90))
                    }
                }
                .widgetAccentable()
                Text(score.map { $0.value.formatted() } ?? "—")
                    .font(.system(.title3, design: .rounded, weight: .heavy).monospacedDigit())
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                    .padding(lineWidth + 2)
            }
            .frame(width: diameter, height: diameter)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility3)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "Steady"))
        .accessibilityValue(score.map { String(localized: "score \($0.value)") } ?? "—")
    }
}

/// « STEADY » + score, three progress bars, and factor labels.
struct RectangularComplication: View {
    let score: ReadinessScore?

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Label {
                    Text(verbatim: "STEADY")
                } icon: {
                    Image(systemName: "circle.dashed")
                }
                .font(.caption2.weight(.semibold))
                .widgetAccentable()
                Spacer()
                Text(score.map { $0.value.formatted() } ?? "—")
                    .font(.system(.title3, design: .rounded, weight: .heavy).monospacedDigit())
            }
            HStack(spacing: 4) {
                ForEach(FactorKind.allCases, id: \.self) { kind in
                    bar(kind)
                }
            }
            .widgetAccentable()
            Text(FactorKind.allCases.map(\.shortTitle).joined(separator: " · "))
                .font(.caption2)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility3)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "Steady"))
        .accessibilityValue(spokenValue)
    }

    private func bar(_ kind: FactorKind) -> some View {
        let progress = score?.factor(kind)?.progress ?? 0
        return GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.2))
                Capsule().fill(kind.color)
                    .frame(width: proxy.size.width * progress)
            }
        }
        .frame(height: 4)
    }

    private var spokenValue: String {
        guard let score else { return "—" }
        let factors = score.factors.map { String(localized: "\($0.kind.title) \($0.points)") }
        return String(localized: "score \(score.value).") + " " + factors.joined(separator: ", ") + "."
    }
}
