import SteadyCore
import SwiftUI

/// One segment of the ring: a factor and the points it contributes (0–100 scale).
public struct RingSegment: Identifiable, Hashable, Sendable {
    public let kind: FactorKind
    public let points: Int

    public var id: FactorKind { kind }

    public init(kind: FactorKind, points: Int) {
        self.kind = kind
        self.points = points
    }

    /// Segments of a score, using the (possibly rescaled) contributions.
    public static func segments(of score: ReadinessScore?) -> [RingSegment] {
        score?.factors.map { RingSegment(kind: $0.kind, points: $0.contribution) } ?? []
    }
}

/// Arc math shared by the ring and the circular complication.
public enum RingGeometry {
    public struct Arc: Identifiable, Hashable, Sendable {
        public let kind: FactorKind
        public let from: CGFloat
        public let to: CGFloat
        public var id: FactorKind { kind }
    }

    /// Arcs in fractions of a turn, starting at 12 o’clock, clockwise, in factor order.
    /// The round caps and the visible gap (0.55 × line width, at least 2.5°) are taken into account.
    public static func arcs(for segments: [RingSegment], diameter: CGFloat, lineWidth: CGFloat) -> [Arc] {
        let radius = max((diameter - lineWidth) / 2, 1)
        let circumference = 2 * .pi * radius
        let cap = (lineWidth / 2) / circumference
        let gap = max(2.5 / 360, (lineWidth * 0.55) / circumference)
        let visible = segments.filter { $0.points > 0 }

        if visible.count == 1, let only = visible.first, only.points >= 100 {
            return [Arc(kind: only.kind, from: 0, to: 1)]
        }

        var cumulative = 0
        var arcs: [Arc] = []
        for segment in visible {
            let start = CGFloat(cumulative) / 100
            cumulative += segment.points
            let end = CGFloat(min(cumulative, 100)) / 100
            let from = start + cap + gap / 2
            let to = max(end - cap - gap / 2, from + 0.0001)
            arcs.append(Arc(kind: segment.kind, from: from, to: to))
        }
        return arcs
    }
}

/// Segmented score ring (docs/design/TOKENS.md § 7). Decorative for VoiceOver:
/// the enclosing card carries the label and value.
public struct SteadyRing<Center: View>: View {
    private let segments: [RingSegment]
    private let diameter: CGFloat
    private let lineWidth: CGFloat
    private let averageMarker: Int?
    private let center: Center

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress: CGFloat

    public init(
        segments: [RingSegment],
        metrics: RingMetrics,
        scale: CGFloat = 1,
        averageMarker: Int? = nil,
        animated: Bool = true,
        @ViewBuilder center: () -> Center
    ) {
        self.segments = segments
        self.diameter = metrics.diameter * scale
        self.lineWidth = metrics.lineWidth * scale
        self.averageMarker = averageMarker
        self.center = center()
        _progress = State(initialValue: animated ? 0 : 1)
    }

    public var body: some View {
        let arcs = RingGeometry.arcs(for: segments, diameter: diameter, lineWidth: lineWidth)
        ZStack {
            Circle()
                .stroke(SteadyColor.ringTrack, lineWidth: lineWidth)
                .padding(lineWidth / 2)

            ForEach(arcs) { arc in
                Circle()
                    .trim(from: arc.from, to: arc.from + (arc.to - arc.from) * progress)
                    .stroke(arc.kind.color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .padding(lineWidth / 2)
                    .rotationEffect(.degrees(-90))
            }

            if let averageMarker {
                Capsule()
                    .fill(SteadyColor.textPrimary)
                    .frame(width: 3, height: 6.5)
                    .offset(y: -(diameter / 2 + 2 + 3.25))
                    .rotationEffect(.degrees(Double(averageMarker) * 3.6))
            }

            center
        }
        .frame(width: diameter, height: diameter)
        .padding(averageMarker == nil ? 0 : 9)
        .onAppear(perform: appear)
    }

    private func appear() {
        guard progress < 1 else { return }
        if reduceMotion {
            progress = 1
        } else {
            withAnimation(Motion.ringSpring) { progress = 1 }
        }
    }
}

public extension SteadyRing where Center == EmptyView {
    init(segments: [RingSegment], metrics: RingMetrics, scale: CGFloat = 1, averageMarker: Int? = nil, animated: Bool = true) {
        self.init(segments: segments, metrics: metrics, scale: scale, averageMarker: averageMarker, animated: animated) {
            EmptyView()
        }
    }
}
