import Cocoa

/// The outlined shapes. They share one toolbar button (long-press it for the others) and all draw the
/// same way: an outline of the dragged-out box in the annotation colour.
extension ToolSpec {
    private static func shape(_ tool: Tool, _ symbol: String, _ title: String,
                              path: @escaping (CGRect) -> NSBezierPath) -> ToolSpec {
        ToolSpec(tool: tool, symbol: symbol, title: title, interaction: .drag) { a, _ in
            guard let first = a.points.first, let last = a.points.last else { return }
            a.color.setStroke()
            let p = path(CGRect.spanning(first, last))
            p.lineWidth = a.width
            p.lineJoinStyle = .round
            p.stroke()
        }
    }

    static let rect = shape(.rect, "rectangle", "Rectangle") { NSBezierPath(rect: $0) }

    static let roundedRect = shape(.roundedRect, "app", "Rounded rectangle") {
        let r = min(14, $0.width / 2, $0.height / 2)
        return NSBezierPath(roundedRect: $0, xRadius: r, yRadius: r)
    }

    static let oval = shape(.oval, "oval", "Oval") { NSBezierPath(ovalIn: $0) }

    static let diamond = shape(.diamond, "diamond", "Diamond") { r in
        let p = NSBezierPath()
        p.move(to: CGPoint(x: r.midX, y: r.minY))
        p.line(to: CGPoint(x: r.maxX, y: r.midY))
        p.line(to: CGPoint(x: r.midX, y: r.maxY))
        p.line(to: CGPoint(x: r.minX, y: r.midY))
        p.close()
        return p
    }

    /// Apex at the visual top. The capture view is flipped, so that is `minY`.
    static let triangle = shape(.triangle, "triangle", "Triangle") { r in
        let p = NSBezierPath()
        p.move(to: CGPoint(x: r.midX, y: r.minY))
        p.line(to: CGPoint(x: r.maxX, y: r.maxY))
        p.line(to: CGPoint(x: r.minX, y: r.maxY))
        p.close()
        return p
    }
}
