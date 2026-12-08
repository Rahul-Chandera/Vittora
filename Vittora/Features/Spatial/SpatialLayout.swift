import Foundation
import simd

/// Geometry for the Vision Pro 3D chart and planning space, in metres.
/// Pure and platform-free so it is unit tested on the iOS simulator.
nonisolated enum SpatialLayout {
    struct Bar: Equatable, Identifiable {
        let id: UUID
        let height: Float
        let x: Float
    }

    static let maxBars = 8
    static let maxBarHeight: Float = 0.28
    /// A visible stub for the smallest category, so a bar never vanishes into the base.
    static let minBarHeight: Float = 0.008
    static let barSpacing: Float = 0.12

    /// The largest `maxBars` positive amounts as bars, tallest first, left to right,
    /// centred on x = 0. The largest is `maxBarHeight`; the rest are to scale.
    static func bars(_ items: [(id: UUID, amount: Decimal)]) -> [Bar] {
        let top = items.filter { $0.amount > 0 }
            .sorted { $0.amount > $1.amount }
            .prefix(maxBars)
        guard let largest = top.first?.amount else { return [] }
        let start = -Float(top.count - 1) * barSpacing / 2
        return top.enumerated().map { index, item in
            let ratio = (item.amount / largest as NSDecimalNumber).floatValue
            return Bar(
                id: item.id,
                height: max(minBarHeight, ratio * maxBarHeight),
                x: start + Float(index) * barSpacing
            )
        }
    }

    /// `count` points on an arc in front of a standing user (origin at their feet, -z ahead),
    /// `stepDegrees` apart and centred straight ahead. A few goals stay close together in view; more spread out until they fill `maxSpanDegrees`.
    static func arc(
        count: Int,
        radius: Float = 1.6,
        height: Float = 0.9,
        stepDegrees: Float = 28,
        maxSpanDegrees: Float = 150
    ) -> [SIMD3<Float>] {
        guard count > 0 else { return [] }
        let step = count > 1 ? min(stepDegrees, maxSpanDegrees / Float(count - 1)) : 0
        let first = -step * Float(count - 1) / 2
        return (0..<count).map { index in
            let radians = (first + step * Float(index)) * .pi / 180
            return SIMD3(radius * sin(radians), height, -radius * cos(radians))
        }
    }
}
