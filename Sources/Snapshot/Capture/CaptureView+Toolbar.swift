import Cocoa

// The floating toolbar beside the selection and the tool/colour/undo actions behind it.
extension CaptureView {
    func button(_ symbol: String, _ tip: String, _ action: Selector) -> NSButton {
        let b = TipButton(image: NSImage(systemSymbolName: symbol, accessibilityDescription: tip)!, target: self, action: action)
        b.isBordered = false
        b.tip = tip
        b.wantsLayer = true
        b.layer?.cornerRadius = 6
        b.widthAnchor.constraint(equalToConstant: 30).isActive = true
        b.heightAnchor.constraint(equalToConstant: 28).isActive = true
        return b
    }

    func showToolbar() {
        guard selection != nil else { return }
        var views: [NSView] = []
        let sb = ShapeButton(image: NSImage(systemSymbolName: "rectangle", accessibilityDescription: nil)!,
                             target: self, action: #selector(shapeTapped))
        sb.isBordered = false
        sb.wantsLayer = true
        sb.layer?.cornerRadius = 6
        sb.widthAnchor.constraint(equalToConstant: 30).isActive = true
        sb.heightAnchor.constraint(equalToConstant: 28).isActive = true
        sb.onLongPress = { [weak self] in self?.showShapeMenu() }
        shapeButton = sb
        refreshShapeButton()
        views.append(sb)
        for (i, spec) in AnnotationTools.all.enumerated() where !AnnotationTools.isShape(spec.tool) {
            let b = button(spec.symbol, spec.title, #selector(toolTapped(_:)))
            b.tag = i
            toolButtons[spec.tool] = b
            views.append(b)
        }
        let cb = button("circle.fill", "Color (click to change)", #selector(cycleColor))
        cb.contentTintColor = color
        colorButton = cb
        views.append(cb)
        let wb = button("lineweight", "", #selector(cycleWidth))
        widthButton = wb
        refreshWidthButton()
        views.append(wb)
        views.append(button("arrow.uturn.backward", "Undo (⌘Z)", #selector(undo)))
        views.append(button("xmark", "Cancel (Esc)", #selector(cancel)))
        views.append(button("pin", "Pin to screen (⌘P)", #selector(pin)))
        let rec = button(mode == .video ? "record.circle.fill" : "record.circle",
                         mode == .video ? "Record this area (⌘R / Return)" : "Record this area (⌘R)", #selector(record))
        rec.contentTintColor = .systemRed
        views.append(rec)
        let ocr = button("text.viewfinder", mode == .text ? "Copy text (⌘T / Return)" : "Copy text (⌘T)", #selector(copyText))
        if mode == .text { ocr.contentTintColor = .systemBlue }
        views.append(ocr)
        views.append(button("square.and.arrow.down", "Save (⌘S)", #selector(save)))
        views.append(button("doc.on.doc", "Copy (⌘C / Return)", #selector(copyImage)))

        let stack = NSStackView(views: views)
        stack.spacing = 2
        stack.edgeInsets = NSEdgeInsets(top: 4, left: 6, bottom: 4, right: 6)
        let fx = makeHUDContainer(around: stack, cornerRadius: 10)
        addSubview(fx)
        toolbar = fx
        positionToolbar()
    }

    func updateToolHighlight() {
        shapeButton?.layer?.backgroundColor =
            (AnnotationTools.isShape(tool) ? NSColor.white.withAlphaComponent(0.25) : .clear).cgColor
        for (t, b) in toolButtons {
            b.layer?.backgroundColor = (t == tool ? NSColor.white.withAlphaComponent(0.25) : .clear).cgColor
        }
    }

    @objc func toolTapped(_ sender: NSButton) {
        commitText()
        let t = AnnotationTools.all[sender.tag].tool
        tool = (tool == t) ? .select : t
        updateToolHighlight()
    }

    /// Makes the shape button show (and name in its tooltip) the shape it currently draws.
    func refreshShapeButton() {
        guard let b = shapeButton, let spec = AnnotationTools.spec(for: shapeTool) else { return }
        b.image = NSImage(systemSymbolName: spec.symbol, accessibilityDescription: spec.title)
        b.tip = "\(spec.title) (hold for more shapes)"
    }

    /// A plain click toggles the current shape on and off, like any other tool.
    @objc func shapeTapped() {
        commitText()
        tool = (tool == shapeTool) ? .select : shapeTool
        updateToolHighlight()
    }

    func showShapeMenu() {
        guard let b = shapeButton else { return }
        commitText()
        let menu = NSMenu()
        for spec in AnnotationTools.shapes {
            let item = NSMenuItem(title: spec.title, action: #selector(shapeChosen(_:)), keyEquivalent: "")
            item.target = self
            item.image = NSImage(systemSymbolName: spec.symbol, accessibilityDescription: spec.title)
            item.representedObject = spec.tool
            item.state = spec.tool == shapeTool ? .on : .off
            menu.addItem(item)
        }
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: -2), in: b)
    }

    @objc func shapeChosen(_ sender: NSMenuItem) {
        guard let t = sender.representedObject as? Tool else { return }
        shapeTool = t
        tool = t
        refreshShapeButton()
        updateToolHighlight()
    }

    @objc func cycleColor() {
        let i = annotationPalette.firstIndex(of: color) ?? 0
        color = annotationPalette[(i + 1) % annotationPalette.count]
        colorButton?.contentTintColor = color
    }

    func refreshWidthButton() {
        (widthButton as? TipButton)?.tip = "Line width: \(strokeWidth.label) (click to change)"
    }

    @objc func cycleWidth() {
        strokeWidth = strokeWidth.next
        refreshWidthButton()
        showToast("Line width: \(strokeWidth.label)", symbol: "lineweight")
    }

    @objc func undo() {
        commitText()
        _ = annotations.popLast()
        needsDisplay = true
    }

    @objc func cancel() { delegate?.captureViewDidCancel(self) }
}
