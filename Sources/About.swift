import AppKit
import ServiceManagement

/// Shows the About window when the app is opened while already running. Starting at login shows nothing.
final class AppDelegate: NSObject, NSApplicationDelegate {
    private lazy var about = AboutWindow()

    func applicationShouldHandleReopen(_ app: NSApplication, hasVisibleWindows: Bool) -> Bool {
        about.show()
        // The only time the app uses the network.
        fetchLatestTag(of: repository) { [weak self] tag in
            if isNewer(tag, than: appVersion) { self?.about.offer(version: String(tag.drop { $0 == "v" })) }
        }
        return false
    }
}

private let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""

/// Looks like the standard About panel, which can't hold buttons or a checkbox.
private final class AboutWindow: NSWindow {
    private let permission = NSStackView()
    private let download = NSButton(title: "", target: nil, action: #selector(openLink))
    private let login = NSButton(checkboxWithTitle: "Start at login", target: nil, action: #selector(toggleLogin))

    init() {
        super.init(contentRect: .zero, styleMask: [.titled, .closable, .fullSizeContentView], backing: .buffered, defer: false)
        isReleasedWhenClosed = false
        title = "About Rectangulo"
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        isMovableByWindowBackground = true

        let icon = NSImageView(image: NSApp.applicationIconImage)
        icon.setAccessibilityElement(false)
        let name = NSTextField(labelWithString: "Rectangulo")
        name.font = .boldSystemFont(ofSize: 16)
        let small = NSFont.systemFont(ofSize: NSFont.smallSystemFontSize)
        let version = NSTextField(labelWithString: "Version \(appVersion)")
        let copyright = Bundle.main.infoDictionary?["NSHumanReadableCopyright"] as? String ?? ""
        let footer = NSTextField(labelWithString: copyright)
        for label in [version, footer] {
            label.font = small
            label.textColor = .secondaryLabelColor
        }

        let reason = NSTextField(labelWithString: "The shortcuts need permission to move windows.")
        reason.font = small
        let allow = NSButton(title: "Allow in System Settings", target: self, action: #selector(openLink))
        allow.toolTip = "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        allow.bezelColor = .controlAccentColor
        permission.setViews([reason, allow], in: .center)
        permission.orientation = .vertical

        download.target = self
        download.toolTip = "https://github.com/\(repository)/releases/latest"
        download.bezelColor = .controlAccentColor
        download.isHidden = true
        login.target = self
        let shortcuts = NSButton(title: "Show Shortcuts", target: self, action: #selector(showShortcuts))
        for button in [allow, download, shortcuts] { button.controlSize = .large }

        let links = NSStackView(views: [("gnzlt.com", "https://gnzlt.com"), ("GitHub", "https://github.com/\(repository)")].map {
            let link = NSButton(title: $0.0, target: self, action: #selector(openLink))
            link.isBordered = false
            link.font = small
            link.contentTintColor = .linkColor
            link.toolTip = $0.1
            return link
        })
        links.spacing = 16

        let stack = NSStackView(views: [icon, name, version, permission, download, shortcuts, login, links, footer])
        stack.orientation = .vertical
        stack.spacing = 12
        stack.setCustomSpacing(4, after: name)
        stack.setCustomSpacing(18, after: version)
        stack.setCustomSpacing(18, after: login)
        stack.setCustomSpacing(8, after: links)
        stack.translatesAutoresizingMaskIntoConstraints = false
        let content = NSView()
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            icon.widthAnchor.constraint(equalToConstant: 80),
            icon.heightAnchor.constraint(equalToConstant: 80),
            content.widthAnchor.constraint(equalToConstant: 300),
            stack.centerXAnchor.constraint(equalTo: content.centerXAnchor),
            stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 32),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -20),
        ])
        contentView = content

        // Sent when the permission changes for any app, just before it takes effect.
        DistributedNotificationCenter.default().addObserver(forName: .init("com.apple.accessibility.api"), object: nil,
                                                            queue: .main) { [weak self] _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self?.updatePermission() }
        }
    }

    func show() {
        updatePermission()
        updateLogin()
        if !isVisible {
            layoutIfNeeded()
            center()
        }
        NSApp.activate(ignoringOtherApps: true)
        makeKeyAndOrderFront(nil)
    }

    func offer(version: String) {
        download.title = "Download Version \(version)"
        download.isHidden = false
    }

    private func updatePermission() {
        permission.isHidden = AXIsProcessTrusted()
        fit()
    }

    /// The window grows by itself when a button appears, but doesn't shrink when one disappears.
    private func fit() {
        if let size = contentView?.fittingSize { setContentSize(size) }
    }

    private func updateLogin() {
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    @objc private func toggleLogin() {
        let service = SMAppService.mainApp
        do {
            if login.state == .on { try service.register() } else { try service.unregister() }
        } catch where service.status != .requiresApproval {
            NSAlert(error: error).beginSheetModal(for: self)
        } catch {}
        // Turned off in System Settings, so only the user can turn it back on there.
        if login.state == .on, service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
        updateLogin()
    }

    @objc private func showShortcuts() { ShortcutsOverlay.show() }

    @objc private func openLink(_ sender: NSButton) {
        if let url = sender.toolTip.flatMap(URL.init) { NSWorkspace.shared.open(url) }
    }
}
