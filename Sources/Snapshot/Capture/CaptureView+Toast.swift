import Cocoa

// A brief confirmation over the selection, so actions that keep the overlay open (copy text) are visible.
extension CaptureView {
    func showToast(_ text: String, symbol: String) {
        guard let sel = selection else { return }
        toast?.removeFromSuperview()

        let icon = NSImageView(image: NSImage(systemSymbolName: symbol, accessibilityDescription: nil)!)
        icon.contentTintColor = .white
        let label = NSTextField(labelWithString: text)
        label.font = .systemFont(ofSize: 13, weight: .medium)
        label.textColor = .white
        let stack = NSStackView(views: [icon, label])
        stack.spacing = 6
        stack.edgeInsets = NSEdgeInsets(top: 6, left: 12, bottom: 6, right: 12)
        let pill = makeHUDContainer(around: stack, cornerRadius: pillRadius(stack), appearance: NSAppearance(named: .vibrantDark))
        pill.frame.origin = CGPoint(x: sel.midX - pill.frame.width / 2, y: sel.midY - pill.frame.height / 2)
        pill.alphaValue = 0
        addSubview(pill)
        toast = pill

        NSAnimationContext.runAnimationGroup { $0.duration = 0.12; pill.animator().alphaValue = 1 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { [weak self, weak pill] in
            guard let pill = pill else { return }
            NSAnimationContext.runAnimationGroup({ $0.duration = 0.35; pill.animator().alphaValue = 0 }) {
                pill.removeFromSuperview()
                if self?.toast === pill { self?.toast = nil }
            }
        }
    }

    private func pillRadius(_ stack: NSStackView) -> CGFloat { stack.fittingSize.height / 2 }
}
