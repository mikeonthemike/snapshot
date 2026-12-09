import Cocoa

/// Edges a selection can snap to while it is dragged: the screen's edges and every window's edges.
/// Pure, so it can be tested. Coordinates are the capture view's.
struct SnapTargets {
    /// How close (in points) an edge must be to snap.
    static let threshold: CGFloat = 6

    /// A point or edge after snapping, plus the lines it snapped to (for drawing guides).
    struct Result<Value> {
        var value: Value
        var guideX: CGFloat?
        var guideY: CGFloat?
    }

    let xs: [CGFloat]
    let ys: [CGFloat]

    static let none = SnapTargets(windowFrames: [], bounds: .zero)

    /// `windowFrames` are in view coordinates; edges outside `bounds` are ignored.
    init(windowFrames: [CGRect], bounds: CGRect) {
        guard !bounds.isEmpty else { xs = []; ys = []; return }
        var xs = [bounds.minX, bounds.maxX], ys = [bounds.minY, bounds.maxY]
        for f in windowFrames {
            xs += [f.minX, f.maxX].filter { $0 > bounds.minX && $0 < bounds.maxX }
            ys += [f.minY, f.maxY].filter { $0 > bounds.minY && $0 < bounds.maxY }
        }
        self.xs = xs
        self.ys = ys
    }

    private static func nearest(to v: CGFloat, in lines: [CGFloat]) -> CGFloat? {
        lines.filter { abs($0 - v) <= threshold }.min { abs($0 - v) < abs($1 - v) }
    }

    /// `p` pulled onto a nearby vertical and/or horizontal edge. Only the axes in `axes` are snapped.
    func snapped(_ p: CGPoint, x snapX: Bool = true, y snapY: Bool = true) -> Result<CGPoint> {
        let gx = snapX ? Self.nearest(to: p.x, in: xs) : nil
        let gy = snapY ? Self.nearest(to: p.y, in: ys) : nil
        return Result(value: CGPoint(x: gx ?? p.x, y: gy ?? p.y), guideX: gx, guideY: gy)
    }

    /// The offset that lines the nearer of the rectangle's two edges up with a target, per axis.
    func snappedOffset(of r: CGRect) -> Result<CGPoint> {
        func best(_ a: CGFloat, _ b: CGFloat, _ lines: [CGFloat]) -> (offset: CGFloat, line: CGFloat)? {
            [a, b].compactMap { v in Self.nearest(to: v, in: lines).map { (offset: $0 - v, line: $0) } }
                .min { abs($0.offset) < abs($1.offset) }
        }
        let bx = best(r.minX, r.maxX, xs), by = best(r.minY, r.maxY, ys)
        return Result(value: CGPoint(x: bx?.offset ?? 0, y: by?.offset ?? 0), guideX: bx?.line, guideY: by?.line)
    }
}
