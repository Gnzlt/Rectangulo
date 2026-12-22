import Carbon

/// Global hotkeys. macOS delivers only these exact combinations, so no typing is monitored.
enum HotKeys {
    nonisolated(unsafe) private static var handler: (Action) -> Void = { _ in }

    /// Returns the actions whose keys couldn't be registered.
    static func register(_ keys: [Action: Int], handler: @escaping (Action) -> Void) -> [Action] {
        self.handler = handler
        var pressed = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetEventDispatcherTarget(), { _, event, _ in
            var id = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                              nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
            if let action = Action(rawValue: id.id) { HotKeys.handler(action) }
            return noErr
        }, 1, &pressed, nil, nil)
        return keys.compactMap { action, key in
            var ref: EventHotKeyRef?
            let id = EventHotKeyID(signature: 0x5243_5447, id: action.rawValue)  // "RCTG"
            return RegisterEventHotKey(UInt32(key), UInt32(optionKey | cmdKey), id,
                                       GetEventDispatcherTarget(), 0, &ref) == noErr ? nil : action
        }
    }
}
