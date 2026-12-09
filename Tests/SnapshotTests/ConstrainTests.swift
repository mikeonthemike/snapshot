import Testing
import Cocoa
@testable import Snapshot

@Suite struct ConstrainTests {
    private let bounds = CGRect(x: 0, y: 0, width: 200, height: 200)
    private let start = CGPoint(x: 100, y: 100)

    @Test func squareUsesTheLongerSideInTheDragDirection() {
        let p = Constrain.square(from: start, to: CGPoint(x: 140, y: 80), within: bounds)
        #expect(p == CGPoint(x: 140, y: 60))
    }

    @Test func squareIsPulledBackToStayInsideKeepingItsShape() {
        // The square would reach y=220; it is pulled back so it stays square and inside.
        let from = CGPoint(x: 100, y: 180)
        let p = Constrain.square(from: from, to: CGPoint(x: 140, y: 185), within: bounds)
        #expect(p == CGPoint(x: 120, y: 200))
    }

    @Test func angleSnapsToTheNearest45() {
        let flat = Constrain.angle(from: start, to: CGPoint(x: 160, y: 108), within: bounds)
        #expect(flat.y == 100 && flat.x > 150)
        let diag = Constrain.angle(from: start, to: CGPoint(x: 150, y: 140), within: bounds)
        #expect(abs((diag.x - 100) - (diag.y - 100)) < 0.0001)
        let up = Constrain.angle(from: start, to: CGPoint(x: 104, y: 20), within: bounds)
        #expect(up.x == 100 && abs(up.y - 20) < 0.5)
    }

    @Test func angleStaysInsideBounds() {
        let p = Constrain.angle(from: start, to: CGPoint(x: 400, y: 410), within: bounds)
        #expect(p.x <= bounds.maxX && p.y <= bounds.maxY && p.x >= 0 && p.y >= 0)
    }
}
