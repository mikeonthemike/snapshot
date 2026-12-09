import Cocoa

/// A toolbar button that acts on a click but calls `onLongPress` when the mouse is held down, and draws a small
/// corner mark to hint at the hidden menu.
final class ShapeButton: TipButton {
    var onLongPress: (() -> Void)?
    static let holdDelay: TimeInterval = 0.4

    override func mouseDown(with event: NSEvent) {
        guard let window = window, let onLongPress = onLongPress else { return super.mouseDown(with: event) }
        cancel()
        let held = window.nextEvent(matching: .leftMouseUp, until: Date(timeIntervalSinceNow: Self.holdDelay),
                                    inMode: .eventTracking, dequeue: true) == nil
        if held {
            onLongPress()
        } else if let up = window.currentEvent, bounds.contains(convert(up.locationInWindow, from: nil)) {
            sendAction(action, to: target)
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        let s: CGFloat = 4
        let p = NSBezierPath()
        p.move(to: CGPoint(x: bounds.maxX - 2, y: 2 + s))
        p.line(to: CGPoint(x: bounds.maxX - 2, y: 2))
        p.line(to: CGPoint(x: bounds.maxX - 2 - s, y: 2))
        p.close()
        NSColor.white.withAlphaComponent(0.6).setFill()
        p.fill()
    }
}
