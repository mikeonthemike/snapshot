import Cocoa

extension ToolSpec {
    static let arrow = ToolSpec(tool: .arrow, symbol: "arrow.up.right", title: "Arrow", interaction: .drag, snapsToAngles: true) { a, _ in
        guard let first = a.points.first, let last = a.points.last else { return }
        a.color.setStroke()
        a.color.setFill()
        let line = NSBezierPath()
        line.lineWidth = a.width
        line.lineCapStyle = .round
        line.move(to: first)
        line.line(to: last)
        line.stroke()
        let angle = atan2(last.y - first.y, last.x - first.x)
        let len: CGFloat = 10 + a.width * 2
        let head = NSBezierPath()
        head.move(to: last)
        head.line(to: CGPoint(x: last.x - len * cos(angle - .pi / 7), y: last.y - len * sin(angle - .pi / 7)))
        head.line(to: CGPoint(x: last.x - len * cos(angle + .pi / 7), y: last.y - len * sin(angle + .pi / 7)))
        head.close()
        head.fill()
    }
}
