import AppKit
import Carbon

/// Every shortcut, all pressed with Option and Command.
let shortcuts: [(action: Action, key: Int, symbol: String, title: String)] = [
    (.leftHalf, kVK_LeftArrow, "←", "Left half"),
    (.rightHalf, kVK_RightArrow, "→", "Right half"),
    (.fill, kVK_Return, "↩", "Fill the screen"),
    (.center, kVK_ANSI_D, "D", "Center"),
    (.centerTwoThirds, kVK_ANSI_C, "C", "Center two-thirds"),
]

/// A panel that lists the shortcuts, then fades out by itself or when clicked. It never takes the keyboard focus.
final class ShortcutsOverlay: NSPanel {
    private static let shownKey = "shortcutsShown"
    private static let visibleTime = 10.0
    private static var current: ShortcutsOverlay?
    private static var observer: NSObjectProtocol?

    /// Shows the panel once ever, as soon as the shortcuts can work: now, or when Accessibility is allowed.
    static func showFirstTime() {
        guard !UserDefaults.standard.bool(forKey: shownKey) else { return }
        if AXIsProcessTrusted() { show(); return }
        let center = DistributedNotificationCenter.default()
        observer = center.addObserver(forName: .init("com.apple.accessibility.api"), object: nil, queue: .main) { _ in
            // macOS sends this just before the permission takes effect.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                guard let o = observer, AXIsProcessTrusted() else { return }
                center.removeObserver(o)
                observer = nil
                show()
            }
        }
    }

    static func show() {
        guard current == nil, let screen = NSScreen.main else { return }
        UserDefaults.standard.set(true, forKey: shownKey)
        let panel = ShortcutsOverlay()
        current = panel
        let area = screen.visibleFrame
        panel.setFrameOrigin(NSPoint(x: (area.midX - panel.frame.width / 2).rounded(),
                                     y: (area.midY - panel.frame.height / 2).rounded()))
        panel.alphaValue = 0
        panel.orderFrontRegardless()
        panel.fade(to: 1)
        DispatchQueue.main.asyncAfter(deadline: .now() + visibleTime) { [weak panel] in panel?.dismiss() }
    }

    private init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isReleasedWhenClosed = false
        isOpaque = false
        backgroundColor = .clear
        appearance = NSAppearance(named: .darkAqua)  // White text.
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]

        let title = NSTextField(labelWithString: "Rectangulo Shortcuts")
        title.font = .systemFont(ofSize: 36, weight: .semibold)
        let grid = NSGridView(views: shortcuts.map { shortcut in
            let keys = NSStackView(views: ["⌥", "⌘", shortcut.symbol].map(Self.keyCap))
            keys.spacing = 10
            let label = NSTextField(labelWithString: shortcut.title)
            label.font = .systemFont(ofSize: 28)
            return [keys, label]
        })
        grid.rowSpacing = 20
        grid.columnSpacing = 36
        grid.rowAlignment = .none
        for row in 0..<grid.numberOfRows { grid.row(at: row).yPlacement = .center }
        let stack = NSStackView(views: [title, grid])
        stack.orientation = .vertical
        stack.spacing = 40

        let content = NSView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 52),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -60),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 68),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -68),
        ])
        let size = content.fittingSize
        contentView = Self.glass(around: content)
        setContentSize(size)
    }

    /// Liquid Glass on macOS 26 and later, or the older translucent material.
    private static func glass(around content: NSView) -> NSView {
        let radius = 48.0
        if #available(macOS 26, *) {
            let glass = NSGlassEffectView()
            glass.style = .clear
            glass.appearance = NSAppearance(named: .aqua)  // At this size, dark glass looks solid black.
            content.appearance = NSAppearance(named: .darkAqua)
            glass.cornerRadius = radius
            glass.contentView = content
            return glass
        }
        let blur = NSVisualEffectView()
        blur.material = .fullScreenUI
        blur.state = .active
        blur.wantsLayer = true
        blur.layer?.cornerRadius = radius
        blur.layer?.cornerCurve = .continuous
        blur.layer?.masksToBounds = true
        content.frame = blur.bounds
        content.autoresizingMask = [.width, .height]
        blur.addSubview(content)
        return blur
    }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .leftMouseDown { dismiss() } else { super.sendEvent(event) }
    }

    private func dismiss() {
        guard Self.current === self else { return }
        Self.current = nil
        fade(to: 0) { self.close() }
    }

    private func fade(to alpha: CGFloat, then: (() -> Void)? = nil) {
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.35
            animator().alphaValue = alpha
        }, completionHandler: then)
    }

    private static func keyCap(_ symbol: String) -> NSView {
        let label = NSTextField(labelWithString: symbol)
        label.font = .systemFont(ofSize: 28, weight: .medium)
        label.translatesAutoresizingMaskIntoConstraints = false
        let cap = NSBox()
        cap.boxType = .custom
        cap.titlePosition = .noTitle
        cap.cornerRadius = 13
        cap.borderWidth = 1
        cap.borderColor = .white.withAlphaComponent(0.35)
        cap.fillColor = .white.withAlphaComponent(0.12)
        cap.contentView?.addSubview(label)
        NSLayoutConstraint.activate([
            cap.widthAnchor.constraint(equalToConstant: 58),
            cap.heightAnchor.constraint(equalToConstant: 58),
            label.centerXAnchor.constraint(equalTo: cap.centerXAnchor),
            label.centerYAnchor.constraint(equalTo: cap.centerYAnchor),
        ])
        return cap
    }
}
