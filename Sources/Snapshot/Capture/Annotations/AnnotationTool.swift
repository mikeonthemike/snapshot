import Cocoa

/// What an annotation needs besides its own data when it draws.
struct AnnotationContext {
    /// The full, unannotated screenshot. Tools like pixelate sample it.
    let source: CGImage?
    /// The view bounds the screenshot is drawn into.
    let bounds: CGRect
}

/// Everything the capture view needs to know about a drawing tool. Adding a tool is one new
/// `ToolSpec` in `Tools/`, a `Tool` case, and one line in `AnnotationTools.all`.
struct ToolSpec {
    /// How the user creates the annotation with the mouse.
    enum Interaction {
        /// Press, drag, release: the annotation spans start and current point (rectangle, arrow).
        case drag
        /// Press and drag: every point along the path is kept (pen, highlighter).
        case freehand
        /// A single click places it (step markers).
        case click
        /// A click opens an inline text field.
        case text
    }

    let tool: Tool
    let symbol: String
    let title: String
    let interaction: Interaction
    /// Shift-drag snaps to 45° lines (arrow) instead of making a square.
    var snapsToAngles = false
    let draw: (Annotation, AnnotationContext) -> Void
}

enum AnnotationTools {
    /// Outlined shapes. They share one toolbar button; long-press it to pick which one it draws.
    static let shapes: [ToolSpec] = [.rect, .roundedRect, .oval, .diamond, .triangle]
    /// The other tools, one toolbar button each.
    static let others: [ToolSpec] = [.arrow, .pen, .highlighter, .pixelate, .step, .text]
    /// Every tool: the shapes first, then the rest in toolbar order.
    static let all: [ToolSpec] = shapes + others

    static func isShape(_ tool: Tool) -> Bool { shapes.contains { $0.tool == tool } }

    static func spec(for tool: Tool) -> ToolSpec? {
        all.first { $0.tool == tool }
    }
}
