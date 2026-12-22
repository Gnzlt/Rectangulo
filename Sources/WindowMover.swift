import AppKit

final class WindowMover: NSObject {
    private struct Move {
        let app: AXUIElement, window: AXUIElement
        let to: CGRect, area: CGRect
    }
    private struct Animation {
        let move: Move, from: CGRect
        let enhancedUI: Bool
        let start = CACurrentMediaTime()
        let link: CADisplayLink
    }
    private static let duration = 0.2
    private static let slowStep = 0.03  // An app slower than this per step would stutter.
    private static let nativeDuration = 0.6  // Until then, macOS's own animation overrides any other move.
    private var animation: Animation?
    private var generation = 0
    private var lastNative: (app: pid_t, time: CFTimeInterval)?

    func perform(_ action: Action) {
        guard AXIsProcessTrusted() else { NSSound.beep(); return }
        stopAnimation()
        generation += 1
        guard let front = NSWorkspace.shared.frontmostApplication else { return }
        let current = generation
        if action.nativeCommand == nil, let last = lastNative, last.app == front.processIdentifier {
            let wait = last.time + Self.nativeDuration - CACurrentMediaTime()
            if wait > 0 {
                DispatchQueue.main.asyncAfter(deadline: .now() + wait) { [weak self] in
                    if self?.generation == current { self?.perform(action) }
                }
                return
            }
        }
        let app = AXUIElementCreateApplication(front.processIdentifier)
        // Beeps when there is nothing to move: no window, a sheet attached to its window, or full screen.
        guard let window = app.element(kAXFocusedWindowAttribute) ?? app.element(kAXMainWindowAttribute),
              let frame = window.frame,
              window.value(kAXRoleAttribute) as? String != kAXSheetRole,
              window.value("AXFullScreen") as? Bool != true,
              let screen = screen(for: frame) else { NSSound.beep(); return }
        let area = area(of: screen)
        // A window with a fixed size can't become two-thirds wide, so it is only centered.
        let fixed = action == .centerTwoThirds && !window.isResizable
        let target = targetFrame(fixed ? .center : action, window: frame, area: area)
        let move = Move(app: app, window: window, to: target, area: area)

        guard let command = action.nativeCommand else {
            animate(move, from: frame, on: screen)
            return
        }
        guard let item = app.element(kAXMenuBarAttribute)?.menuItem(id: command),
              AXUIElementPerformAction(item, kAXPressAction as CFString) == .success else {
            place(move)
            return
        }
        lastNative = (front.processIdentifier, CACurrentMediaTime())
        // Some windows ignore the command. If nothing has moved, place the window directly.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
            guard self?.generation == current, window.frame == frame, frame != target else { return }
            self?.place(move)
        }
    }

    /// Places the window, then aligns it if the app kept a different size. Returns where it ended up.
    @discardableResult
    private func place(_ move: Move) -> CGRect? {
        let enhancedUI = move.app.disableEnhancedUI()
        defer { if enhancedUI { move.app.setEnhancedUI(true) } }
        move.window.place(move.to)
        guard let placed = move.window.frame, placed.size != move.to.size else { return move.window.frame }
        let origin = alignedOrigin(for: placed.size, target: move.to, area: move.area)
        if placed.origin != origin { move.window.set(origin: origin) }
        return move.window.frame
    }

    // MARK: Screens

    private var primaryHeight: CGFloat { NSScreen.screens.first?.frame.height ?? 0 }

    private func area(of screen: NSScreen) -> CGRect {
        flipped(screen.visibleFrame, primaryHeight: primaryHeight)
    }

    private func screen(for window: CGRect) -> NSScreen? {
        func overlap(_ s: NSScreen) -> CGFloat {
            let r = flipped(s.frame, primaryHeight: primaryHeight).intersection(window)
            return r.isNull ? 0 : r.width * r.height
        }
        return NSScreen.screens.max { overlap($0) < overlap($1) }
    }

    // MARK: Animation, only for center two-thirds

    private func animate(_ move: Move, from: CGRect, on screen: NSScreen) {
        guard from != move.to else { return }
        guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { place(move); return }
        let link = screen.displayLink(target: self, selector: #selector(step))
        animation = Animation(move: move, from: from, enhancedUI: move.app.disableEnhancedUI(), link: link)
        link.add(to: .main, forMode: .common)
    }

    @objc private func step(_ link: CADisplayLink) {
        guard let a = animation else { link.invalidate(); return }
        let began = CACurrentMediaTime()
        let progress = (began - a.start) / Self.duration
        if progress < 1 {
            let frame = interpolate(from: a.from, to: a.move.to, progress: progress)
            a.move.window.set(origin: frame.origin)
            a.move.window.set(size: frame.size)
            if CACurrentMediaTime() - began < Self.slowStep { return }
        }
        stopAnimation()
        let placed = place(a.move)
        // Check once that nothing moved it back.
        let current = generation
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
            guard self?.generation == current, let now = a.move.window.frame,
                  now != placed || now.origin != alignedOrigin(for: now.size, target: a.move.to, area: a.move.area)
            else { return }
            self?.place(a.move)
        }
    }

    private func stopAnimation() {
        guard let a = animation else { return }
        a.link.invalidate()
        if a.enhancedUI { a.move.app.setEnhancedUI(true) }
        animation = nil
    }
}

private extension Action {
    /// The front app's own macOS tiling command. These IDs are private to Apple and could change.
    var nativeCommand: String? {
        switch self {
        case .leftHalf: "_zoomLeft:"
        case .rightHalf: "_zoomRight:"
        case .fill: "_zoomFill:"
        case .center: "_zoomCenter:"
        case .centerTwoThirds: nil
        }
    }
}
