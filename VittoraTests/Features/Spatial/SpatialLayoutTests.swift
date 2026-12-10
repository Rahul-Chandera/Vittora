import Foundation
import simd
import Testing
@testable import Vittora

@Suite("Spatial layout")
struct SpatialLayoutTests {
    @Test("Bars scale to the largest amount, tallest first, centred")
    func barsScaleAndCentre() throws {
        let rent = UUID(), food = UUID(), fun = UUID()
        let bars = SpatialLayout.bars([
            (id: food, amount: 500),
            (id: rent, amount: 2000),
            (id: fun, amount: 0),
        ])

        #expect(bars.map(\.id) == [rent, food])
        #expect(bars[0].height == SpatialLayout.maxBarHeight)
        #expect(abs(bars[1].height - SpatialLayout.maxBarHeight / 4) < 0.0001)
        #expect(abs(bars[0].x + bars[1].x) < 0.0001)
    }

    @Test("A tiny category keeps a visible stub; at most eight bars")
    func stubAndCap() {
        let items = (0..<12).map { (id: UUID(), amount: Decimal($0 == 0 ? 1_000_000 : 1)) }
        let bars = SpatialLayout.bars(items)

        #expect(bars.count == SpatialLayout.maxBars)
        #expect(bars.dropFirst().allSatisfy { $0.height == SpatialLayout.minBarHeight })
    }

    @Test("No spending, no bars")
    func empty() {
        #expect(SpatialLayout.bars([]).isEmpty)
        #expect(SpatialLayout.bars([(id: UUID(), amount: -5)]).isEmpty)
    }

    @Test("Arc points sit at the radius, ahead of the user, symmetric")
    func arc() {
        let points = SpatialLayout.arc(count: 3, radius: 2, height: 1)

        #expect(points.count == 3)
        for point in points {
            #expect(abs(simd_length(SIMD2(point.x, point.z)) - 2) < 0.0001)
            #expect(point.z < 0)
            #expect(point.y == 1)
        }
        #expect(abs(points[1].x) < 0.0001)
        #expect(abs(points[0].x + points[2].x) < 0.0001)
        #expect(SpatialLayout.arc(count: 1).first?.x == 0)

        // Neighbours sit one step apart; a long row is squeezed into the maximum span.
        let pair = SpatialLayout.arc(count: 2, radius: 1, stepDegrees: 30)
        #expect(abs(pair[1].x - sin(Float.pi / 12)) < 0.0001)
        let row = SpatialLayout.arc(count: 11, radius: 1, stepDegrees: 30, maxSpanDegrees: 100)
        #expect(abs(row[0].x + sin(50 * Float.pi / 180)) < 0.0001)
        #expect(SpatialLayout.arc(count: 0).isEmpty)
    }
}
