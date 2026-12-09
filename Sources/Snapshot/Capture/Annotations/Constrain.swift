import Cocoa

/// Shift-drag constraints for annotations. Pure, so it can be tested.
enum Constrain {
    /// The point that makes the box from `start` to `p` a square (the longer side wins), kept inside `bounds`.
    static func square(from start: CGPoint, to p: CGPoint, within bounds: CGRect) -> CGPoint {
        let dx = p.x - start.x, dy = p.y - start.y
        let side = max(abs(dx), abs(dy))
        let target = CGPoint(x: start.x + (dx < 0 ? -side : side), y: start.y + (dy < 0 ? -side : side))
        return fitted(from: start, to: target, within: bounds)
    }

    /// The point on the nearest 45° line from `start` at the same distance as `p`, kept inside `bounds`.
    static func angle(from start: CGPoint, to p: CGPoint, within bounds: CGRect) -> CGPoint {
        let dx = p.x - start.x, dy = p.y - start.y
        let step = CGFloat.pi / 4
        let snapped = (atan2(dy, dx) / step).rounded() * step
        let length = hypot(dx, dy)
        var vx = length * cos(snapped), vy = length * sin(snapped)
        if abs(vx) < 1e-9 { vx = 0 }
        if abs(vy) < 1e-9 { vy = 0 }
        return fitted(from: start, to: CGPoint(x: start.x + vx, y: start.y + vy), within: bounds)
    }

    /// Pulls `target` back along its line from `start` until it is inside `bounds`, so the shape keeps its proportions.
    private static func fitted(from start: CGPoint, to target: CGPoint, within bounds: CGRect) -> CGPoint {
        let vx = target.x - start.x, vy = target.y - start.y
        var t: CGFloat = 1
        if vx > 0 { t = min(t, (bounds.maxX - start.x) / vx) } else if vx < 0 { t = min(t, (bounds.minX - start.x) / vx) }
        if vy > 0 { t = min(t, (bounds.maxY - start.y) / vy) } else if vy < 0 { t = min(t, (bounds.minY - start.y) / vy) }
        t = max(t, 0)
        return CGPoint(x: start.x + vx * t, y: start.y + vy * t)
    }
}
