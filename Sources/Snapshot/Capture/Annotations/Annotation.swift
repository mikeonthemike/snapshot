import Cocoa

/// Which tool is active. `.select` means no drawing tool (the selection can be moved and resized).
enum Tool: Hashable { case select, rect, roundedRect, oval, diamond, triangle, arrow, pen, highlighter, pixelate, step, text }

struct Annotation {
    var tool: Tool
    var points: [CGPoint]
    var color: NSColor
    /// Outline thickness in points, for the tools that have one.
    var width = StrokeWidth.medium.points
    var text = ""
    /// For numbered step markers.
    var number = 0
}

/// The thicknesses the toolbar cycles through.
enum StrokeWidth: CaseIterable {
    case thin, medium, thick
    var points: CGFloat {
        switch self { case .thin: 2; case .medium: 3; case .thick: 6 }
    }
    var label: String {
        switch self { case .thin: "Thin"; case .medium: "Medium"; case .thick: "Thick" }
    }
    var next: StrokeWidth {
        let all = StrokeWidth.allCases
        return all[(all.firstIndex(of: self)! + 1) % all.count]
    }
}

let annotationPalette: [NSColor] = [.systemRed, .systemOrange, .systemYellow, .systemGreen, .systemBlue, .white, .black]

extension Annotation {
    /// Draws the annotation into the current graphics context (view coordinates).
    func draw(in context: AnnotationContext) {
        AnnotationTools.spec(for: tool)?.draw(self, context)
    }

    /// The number the next step marker should get.
    static func nextStepNumber(in annotations: [Annotation]) -> Int {
        annotations.filter { $0.tool == .step }.count + 1
    }
}
