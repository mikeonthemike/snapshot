import Cocoa

/// Full-screen overlay showing a frozen screenshot. The user drags out a selection, annotates it, then
/// copies, saves, pins or records it. This file holds the state, drawing and mouse/keyboard handling;
/// the text editor, toolbar and output actions live in the `CaptureView+…` extensions.
final class CaptureView: NSView {
    weak var delegate: CaptureViewDelegate?

    let image: NSImage
    let scale: CGFloat
    var selection: CGRect?
    var tool = Tool.select
    var color = annotationPalette[0]
    var strokeWidth = StrokeWidth.medium
    var annotations: [Annotation] = []
    var current: Annotation?
    /// The magnifier shown while ⌥ is held; created on first use.
    var loupe: LoupeView?
    var dragStart: CGPoint?
    var toolbar: NSView?
    var toolButtons: [Tool: NSButton] = [:]
    var shapeButton: ShapeButton?
    /// The shape the shared shape button currently draws.
    var shapeTool = Tool.rect
    var toast: NSView?
    var colorButton: NSButton?
    var widthButton: NSButton?
    var textField: NSTextField?
    var textOrigin = CGPoint.zero
    /// Edges the selection snaps to; set by the controller. ⌘ turns snapping off while dragging.
    var snapTargets = SnapTargets.none
    /// The edges the selection is currently snapped to, drawn as guide lines during a drag.
    var guides: (x: CGFloat?, y: CGFloat?) = (nil, nil)
    var activeHandle: SelectionHandle?
    var moveOrigin: CGPoint?
    var originalSelection = CGRect.zero
    /// The unannotated screenshot as pixels, for tools (pixelate) that sample it.
    lazy var sourceImage: CGImage? = image.cgImage(forProposedRect: nil, context: nil, hints: nil)
    /// What Return does: copy the image, start recording, or copy the recognised text.
    var mode = CaptureMode.image

    init(frame: NSRect, image: NSImage, scale: CGFloat) {
        self.image = image
        self.scale = scale
        super.init(frame: frame)
    }

    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }

    // MARK: Cursor

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .activeAlways, .inVisibleRect], owner: self))
    }

    override func mouseMoved(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        refreshCursor(at: p)
        updateLoupe(at: p)
    }

    override func flagsChanged(with event: NSEvent) {
        super.flagsChanged(with: event)
        updateLoupe()
    }

    func refreshCursor(at p: CGPoint? = nil) {
        let loc = p ?? window.map { convert($0.mouseLocationOutsideOfEventStream, from: nil) } ?? .zero
        cursor(at: loc).set()
    }

    func cursor(at p: CGPoint) -> NSCursor {
        guard let s = selection, dragStart == nil else { return .crosshair }
        if moveOrigin != nil { return .closedHand }
        if let h = activeHandle ?? handle(at: p) { return h.cursor }
        if toolbar?.frame.contains(p) == true { return .arrow }
        if tool == .select, s.contains(p) { return .openHand }
        return .arrow
    }

    // MARK: Selection

    func handle(at p: CGPoint) -> SelectionHandle? {
        guard let s = selection, toolbar?.frame.contains(p) != true else { return nil }
        return SelectionGeometry.handle(at: p, in: s)
    }

    func positionToolbar() {
        guard let s = selection, let fx = toolbar else { return }
        fx.frame.origin = SelectionGeometry.toolbarOrigin(size: fx.frame.size, selection: s, bounds: bounds)
    }

    // MARK: Drawing

    override func draw(_ dirtyRect: NSRect) {
        image.draw(in: bounds, from: .zero, operation: .copy, fraction: 1, respectFlipped: true, hints: nil)
        let dim = NSBezierPath(rect: bounds)
        if let s = selection { dim.append(NSBezierPath(rect: s)) }
        dim.windingRule = .evenOdd
        NSColor.black.withAlphaComponent(0.45).setFill()
        dim.fill()

        guard let s = selection else {
            if mode == .text { drawHintBanner("Drag over the text you want to copy  ·  Hold ⌥ to magnify  ·  Esc to cancel", in: bounds) }
            return
        }
        NSGraphicsContext.saveGraphicsState()
        NSBezierPath(rect: s).addClip()
        let context = annotationContext
        annotations.forEach { $0.draw(in: context) }
        current?.draw(in: context)
        NSGraphicsContext.restoreGraphicsState()

        if guides.x != nil || guides.y != nil {
            NSColor.systemPink.withAlphaComponent(0.8).setStroke()
            let g = NSBezierPath()
            g.lineWidth = 1
            if let x = guides.x { g.move(to: CGPoint(x: x, y: bounds.minY)); g.line(to: CGPoint(x: x, y: bounds.maxY)) }
            if let y = guides.y { g.move(to: CGPoint(x: bounds.minX, y: y)); g.line(to: CGPoint(x: bounds.maxX, y: y)) }
            g.stroke()
        }

        NSColor.systemBlue.setStroke()
        let border = NSBezierPath(rect: s)
        border.lineWidth = 1
        border.stroke()

        NSColor.white.setFill()
        for h in SelectionHandle.allCases {
            let r = SelectionGeometry.handleRect(h, in: s)
            let dot = NSBezierPath(ovalIn: r.insetBy(dx: 1, dy: 1))
            dot.fill()
            NSColor.systemBlue.setStroke()
            dot.lineWidth = 1
            dot.stroke()
        }

        let label = SelectionReadout.text(for: s) as NSString
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .medium), .foregroundColor: NSColor.white,
        ]
        let size = label.size(withAttributes: attrs)
        let pill = SelectionReadout.pillFrame(textSize: size, selection: s, bounds: bounds)
        NSColor.black.withAlphaComponent(0.7).setFill()
        NSBezierPath(roundedRect: pill, xRadius: 4, yRadius: 4).fill()
        label.draw(at: CGPoint(x: pill.minX + 6, y: pill.minY + 2), withAttributes: attrs)
    }

    // MARK: Mouse

    override func mouseDown(with event: NSEvent) {
        commitText()
        let p = convert(event.locationInWindow, from: nil)
        if let s = selection, let h = handle(at: p) {
            activeHandle = h
            originalSelection = s
            toolbar?.isHidden = true
        } else if let s = selection, s.contains(p), tool == .select {
            moveOrigin = p
            originalSelection = s
            toolbar?.isHidden = true
        } else if let s = selection, tool != .select, s.contains(p) {
            beginAnnotation(at: p)
        } else {
            toolbar?.removeFromSuperview()
            toolbar = nil
            toolButtons = [:]
            shapeButton = nil
            selection = nil
            annotations = []
            tool = .select
            dragStart = snap(p, event).value
        }
        refreshCursor(at: p)
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        var p = convert(event.locationInWindow, from: nil)
        updateLoupe(at: p)
        if let start = dragStart {
            let snap = snap(p, event)
            guides = (snap.guideX, snap.guideY)
            selection = CGRect.spanning(start, snap.value).intersection(bounds)
        } else if let h = activeHandle {
            let (fx, fy) = h.factors
            let snap = snap(p, event, x: fx != 0.5, y: fy != 0.5)
            guides = (fx != 0.5 ? snap.guideX : nil, fy != 0.5 ? snap.guideY : nil)
            selection = SelectionGeometry.resized(originalSelection, dragging: h, to: snap.value, within: bounds)
        } else if let origin = moveOrigin {
            let delta = CGPoint(x: p.x - origin.x, y: p.y - origin.y)
            var moved = SelectionGeometry.moved(originalSelection, by: delta, within: bounds)
            if !event.modifierFlags.contains(.command) {
                let snap = snapTargets.snappedOffset(of: moved)
                guides = (snap.guideX, snap.guideY)
                moved = SelectionGeometry.moved(moved, by: snap.value, within: bounds)
            } else {
                guides = (nil, nil)
            }
            moveSelection(to: moved)
        } else if current != nil, let s = selection {
            p.x = min(max(p.x, s.minX), s.maxX)
            p.y = min(max(p.y, s.minY), s.maxY)
            let spec = AnnotationTools.spec(for: current!.tool)
            if spec?.interaction == .freehand {
                current!.points.append(p)
            } else {
                let start = current!.points[0]
                if event.modifierFlags.contains(.shift) {
                    p = spec?.snapsToAngles == true ? Constrain.angle(from: start, to: p, within: s)
                                                    : Constrain.square(from: start, to: p, within: s)
                }
                current!.points = [start, p]
            }
        }
        needsDisplay = true
    }

    /// `p` pulled onto a nearby window or screen edge, unless ⌘ is held.
    private func snap(_ p: CGPoint, _ event: NSEvent, x: Bool = true, y: Bool = true) -> SnapTargets.Result<CGPoint> {
        if event.modifierFlags.contains(.command) { return .init(value: p, guideX: nil, guideY: nil) }
        return snapTargets.snapped(p, x: x, y: y)
    }

    override func mouseUp(with event: NSEvent) {
        guides = (nil, nil)
        if dragStart != nil {
            dragStart = nil
            if let s = selection, s.width > 4, s.height > 4 {
                showToolbar()
                if mode == .text { copyText() }
            } else {
                selection = nil
            }
        } else if activeHandle != nil || moveOrigin != nil {
            activeHandle = nil
            moveOrigin = nil
            if let s = selection, s.width < 8 || s.height < 8 { selection = originalSelection }
            toolbar?.isHidden = false
            positionToolbar()
        } else if let c = current {
            if c.points.count > 1 { annotations.append(c) }
            current = nil
        }
        refreshCursor(at: convert(event.locationInWindow, from: nil))
        needsDisplay = true
    }

    // MARK: Keyboard

    override func keyDown(with event: NSEvent) {
        if handleArrowKey(event) { return }
        let cmd = event.modifierFlags.contains(.command)
        switch (event.keyCode, event.charactersIgnoringModifiers) {
        case (53, _): cancel()
        case (36, _), (76, _): if selection != nil { returnPressed() }
        case (_, "c") where cmd: if selection != nil { copyImage() }
        case (_, "p") where cmd: if selection != nil { pin() }
        case (_, "r") where cmd: if selection != nil { record() }
        case (_, "t") where cmd: if selection != nil { copyText() }
        case (_, "s") where cmd: if selection != nil { save() }
        case (_, "z") where cmd: undo()
        default: super.keyDown(with: event)
        }
    }
}
