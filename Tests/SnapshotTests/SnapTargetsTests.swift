import Testing
import Cocoa
@testable import Snapshot

@Suite struct SnapTargetsTests {
    private let bounds = CGRect(x: 0, y: 0, width: 1000, height: 800)
    private var targets: SnapTargets {
        SnapTargets(windowFrames: [CGRect(x: 100, y: 50, width: 300, height: 200)], bounds: bounds)
    }

    @Test func snapsToAWindowEdgeWithinTheThreshold() {
        let r = targets.snapped(CGPoint(x: 104, y: 400))
        #expect(r.value == CGPoint(x: 100, y: 400))
        #expect(r.guideX == 100 && r.guideY == nil)
    }

    @Test func leavesPointsAloneWhenNothingIsClose() {
        let r = targets.snapped(CGPoint(x: 200, y: 400))
        #expect(r.value == CGPoint(x: 200, y: 400))
        #expect(r.guideX == nil && r.guideY == nil)
    }

    @Test func snapsToTheScreenEdges() {
        let r = targets.snapped(CGPoint(x: 997, y: 3))
        #expect(r.value == CGPoint(x: 1000, y: 0))
    }

    @Test func snapsBothAxesAtOnce() {
        let r = targets.snapped(CGPoint(x: 398, y: 252))
        #expect(r.value == CGPoint(x: 400, y: 250))
    }

    @Test func canSkipAnAxis() {
        let r = targets.snapped(CGPoint(x: 104, y: 52), y: false)
        #expect(r.value == CGPoint(x: 100, y: 52))
        #expect(r.guideY == nil)
    }

    @Test func movedRectSnapsByWhicheverEdgeIsCloser() {
        // Right edge at 398 is 2 from the window's right edge (400); left edge is far from anything.
        let r = targets.snappedOffset(of: CGRect(x: 198, y: 400, width: 200, height: 100))
        #expect(r.value == CGPoint(x: 2, y: 0))
        #expect(r.guideX == 400)
    }

    @Test func noTargetsMeansNoSnapping() {
        let r = SnapTargets.none.snapped(CGPoint(x: 1, y: 1))
        #expect(r.value == CGPoint(x: 1, y: 1))
    }
}
