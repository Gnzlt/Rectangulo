import CoreGraphics

var failures = 0
func check(_ name: String, _ got: CGRect, _ want: CGRect) {
    if got != want { failures += 1; print("FAIL \(name): got \(got), want \(want)") }
}
func r(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect { CGRect(x: x, y: y, width: w, height: h) }

let window = r(937, 325, 920, 492)
let dell = r(0, 31, 2752, 1028)
check("left", targetFrame(.leftHalf, window: window, area: dell), r(0, 31, 1376, 1028))
check("right", targetFrame(.rightHalf, window: window, area: dell), r(1376, 31, 1376, 1028))
check("fill", targetFrame(.fill, window: window, area: dell), dell)
check("center", targetFrame(.center, window: window, area: dell), r(916, 299, 920, 492))
check("two-thirds", targetFrame(.centerTwoThirds, window: window, area: dell), r(459, 31, 1835, 1028))

// A second screen to the left and above, with an odd width.
let second = r(-1511, -300, 1511, 900)
check("left, second", targetFrame(.leftHalf, window: window, area: second), r(-1511, -300, 755, 900))
check("right, second", targetFrame(.rightHalf, window: window, area: second), r(-756, -300, 756, 900))
check("center, too big", targetFrame(.center, window: r(0, 0, 3000, 2000), area: second), second)

// Windows that kept a different size from the one asked for.
func aligned(_ action: Action, _ w: CGFloat, _ h: CGFloat, _ area: CGRect) -> CGRect {
    let size = CGSize(width: w, height: h)
    return CGRect(origin: alignedOrigin(for: size, target: targetFrame(action, window: window, area: area), area: area), size: size)
}
check("two-thirds, too wide", aligned(.centerTwoThirds, 2000, 1028, dell), r(377, 31, 2000, 1028))
check("two-thirds, too narrow", aligned(.centerTwoThirds, 1000, 1020, dell), r(877, 31, 1000, 1020))
check("left, too wide", aligned(.leftHalf, 1500, 1028, dell), r(0, 31, 1500, 1028))
check("right, too wide", aligned(.rightHalf, 1500, 1028, dell), r(1252, 31, 1500, 1028))
check("right, second, too wide", aligned(.rightHalf, 900, 900, second), r(-900, -300, 900, 900))
check("larger than the screen", aligned(.rightHalf, 1600, 1000, second), r(-1511, -300, 1600, 1000))

// AppKit to Accessibility coordinates and back.
let appKit = r(0, 93, 2752, 1028)
check("flip", flipped(appKit, primaryHeight: 1152), dell)
check("flip back", flipped(flipped(appKit, primaryHeight: 1152), primaryHeight: 1152), appKit)

check("animation start", interpolate(from: window, to: dell, progress: 0), window)
check("animation end", interpolate(from: window, to: dell, progress: 1), dell)
check("animation past end", interpolate(from: window, to: dell, progress: 2), dell)

for (tag, version, newer) in [
    ("v1.3", "1.2", true), ("v1.10", "1.9", true), ("v2.0", "1.9", true), ("v1.2.1", "1.2", true),
    ("v1.2", "1.2", false), ("v1.2.0", "1.2", false), ("v1.1", "1.2", false), ("v1.9", "1.10", false),
    ("nightly", "1.2", false), ("", "1.2", false), ("v1.3-beta", "1.2", false),
] where isNewer(tag, than: version) != newer {
    failures += 1
    print("FAIL version: \(tag) newer than \(version) should be \(newer)")
}

print(failures == 0 ? "All tests passed" : "\(failures) failed")
if failures > 0 { fatalError("tests failed") }
