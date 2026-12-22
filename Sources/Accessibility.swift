import ApplicationServices

extension AXUIElement {
    func value(_ name: String) -> CFTypeRef? {
        var result: CFTypeRef?
        return AXUIElementCopyAttributeValue(self, name as CFString, &result) == .success ? result : nil
    }

    func element(_ name: String) -> AXUIElement? {
        guard let v = value(name), CFGetTypeID(v) == AXUIElementGetTypeID() else { return nil }
        return (v as! AXUIElement)
    }

    var children: [AXUIElement] { value(kAXChildrenAttribute) as? [AXUIElement] ?? [] }

    var frame: CGRect? {
        guard let p = value(kAXPositionAttribute), CFGetTypeID(p) == AXValueGetTypeID(),
              let s = value(kAXSizeAttribute), CFGetTypeID(s) == AXValueGetTypeID() else { return nil }
        var origin = CGPoint.zero, size = CGSize.zero
        guard AXValueGetValue(p as! AXValue, .cgPoint, &origin),
              AXValueGetValue(s as! AXValue, .cgSize, &size) else { return nil }
        return CGRect(origin: origin, size: size)
    }

    func set(origin: CGPoint) {
        var origin = origin
        AXUIElementSetAttributeValue(self, kAXPositionAttribute as CFString, AXValueCreate(.cgPoint, &origin)!)
    }

    func set(size: CGSize) {
        var size = size
        AXUIElementSetAttributeValue(self, kAXSizeAttribute as CFString, AXValueCreate(.cgSize, &size)!)
    }

    var isResizable: Bool {
        var settable: DarwinBoolean = false
        let result = AXUIElementIsAttributeSettable(self, kAXSizeAttribute as CFString, &settable)
        return result != .success || settable.boolValue
    }

    /// Some assistive apps turn this on in other apps, which makes window moves lag or land wrong.
    /// Returns whether it was on, so the caller can restore it.
    func disableEnhancedUI() -> Bool {
        guard value("AXEnhancedUserInterface") as? Bool == true else { return false }
        setEnhancedUI(false)
        return true
    }

    func setEnhancedUI(_ on: Bool) {
        AXUIElementSetAttributeValue(self, "AXEnhancedUserInterface" as CFString, on as CFBoolean)
    }

    /// Size is set twice because macOS limits it by the window's position at that moment.
    func place(_ frame: CGRect) {
        set(size: frame.size)
        set(origin: frame.origin)
        set(size: frame.size)
    }

    /// Finds a menu command by its internal ID, so the app's language doesn't matter.
    /// Starts from the end, where the Window menu is, and skips the Apple menu.
    func menuItem(id: String) -> AXUIElement? {
        for title in children.dropFirst().reversed() {
            for menu in title.children {
                let items = menu.children
                if let match = items.first(where: { $0.value(kAXIdentifierAttribute) as? String == id }) { return match }
                for item in items {
                    for submenu in item.children {
                        if let match = submenu.children.first(where: { $0.value(kAXIdentifierAttribute) as? String == id }) {
                            return match
                        }
                    }
                }
            }
        }
        return nil
    }
}
