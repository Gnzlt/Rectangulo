import AppKit
import ServiceManagement

// Used by the Makefile. Normal launches have no arguments.
switch CommandLine.arguments.dropFirst().first {
case "--enable-login":
    do { try SMAppService.mainApp.register() } catch { print("Login item: \(error.localizedDescription)"); exit(1) }
    exit(0)
case "--disable-login":
    try? SMAppService.mainApp.unregister()
    exit(0)
case "--status":
    print("Starts at login: \(SMAppService.mainApp.status == .enabled ? "yes" : "no")")
    exit(0)
default: break
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate

let ask = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
_ = AXIsProcessTrustedWithOptions(ask)

// The limit applies to every element only when set on the system-wide one. The default is several seconds.
AXUIElementSetMessagingTimeout(AXUIElementCreateSystemWide(), 1)

let mover = WindowMover()
let failed = HotKeys.register(Dictionary(uniqueKeysWithValues: shortcuts.map { ($0.action, $0.key) }),
                              handler: mover.perform)
if !failed.isEmpty { NSLog("Rectangulo couldn't register: \(failed)") }

ShortcutsOverlay.showFirstTime()
app.run()
