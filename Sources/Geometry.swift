import CoreGraphics

enum Action: UInt32, CaseIterable {
    case leftHalf = 1, rightHalf, fill, center, centerTwoThirds
}

/// Where `window` should go inside `area`. Both use top-left coordinates, like Accessibility.
func targetFrame(_ action: Action, window: CGRect, area: CGRect) -> CGRect {
    func centered(_ width: CGFloat, _ height: CGFloat) -> CGRect {
        CGRect(x: (area.minX + (area.width - width) / 2).rounded(),
               y: (area.minY + (area.height - height) / 2).rounded(),
               width: width, height: height)
    }
    let half = (area.width / 2).rounded(.down)
    switch action {
    case .leftHalf:
        return CGRect(x: area.minX, y: area.minY, width: half, height: area.height)
    case .rightHalf:
        return CGRect(x: area.minX + half, y: area.minY, width: area.width - half, height: area.height)
    case .fill:
        return area
    case .center:
        return centered(min(window.width, area.width), min(window.height, area.height))
    case .centerTwoThirds:
        return centered((area.width * 2 / 3).rounded(), area.height)
    }
}

/// Where a window belongs when the app didn't accept the size of `target`, such as one with a minimum width.
/// Keeps it against the same side as the target, or centered, and inside `area`.
func alignedOrigin(for size: CGSize, target: CGRect, area: CGRect) -> CGPoint {
    var x = target.minX
    if abs(size.width - target.width) > 1 {
        let left = target.minX == area.minX, right = target.maxX == area.maxX
        if left == right {
            x = (target.midX - size.width / 2).rounded()
        } else if right {
            x = target.maxX - size.width
        }
    }
    return CGPoint(x: max(min(x, area.maxX - size.width), area.minX),
                   y: max(min(target.minY, area.maxY - size.height), area.minY))
}

/// Converts between AppKit (origin bottom left) and Accessibility (origin top left) coordinates.
func flipped(_ rect: CGRect, primaryHeight: CGFloat) -> CGRect {
    CGRect(x: rect.minX, y: primaryHeight - rect.maxY, width: rect.width, height: rect.height)
}

/// The frame at `progress` (0 to 1) between two frames, easing out.
func interpolate(from a: CGRect, to b: CGRect, progress: CGFloat) -> CGRect {
    let t = 1 - pow(1 - min(max(progress, 0), 1), 3)
    func mix(_ x: CGFloat, _ y: CGFloat) -> CGFloat { (x + (y - x) * t).rounded() }
    return CGRect(x: mix(a.minX, b.minX), y: mix(a.minY, b.minY),
                  width: mix(a.width, b.width), height: mix(a.height, b.height))
}
