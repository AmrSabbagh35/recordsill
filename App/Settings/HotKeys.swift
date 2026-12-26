import AppKit
import Carbon.HIToolbox
import OSLog

/// Keyboard shortcuts that work in every app. Carbon's hot keys are still the
/// only way to do this without asking for Accessibility access.
@MainActor @Observable
final class HotKeys {
    struct Combination: Codable, Equatable {
        var key: UInt32
        /// Carbon modifier flags.
        var modifiers: UInt32
        /// The key's own name, as typed when it was recorded.
        var name: String

        var label: String {
            let symbols: [(Int, String)] = [(controlKey, "⌃"), (optionKey, "⌥"), (shiftKey, "⇧"), (cmdKey, "⌘")]
            return symbols.filter { modifiers & UInt32($0.0) != 0 }.map(\.1).joined() + name
        }

        /// Nil unless the keys can serve as a shortcut without getting in the way of typing.
        init?(_ event: NSEvent) {
            let flags = event.modifierFlags
            let pairs: [(NSEvent.ModifierFlags, Int)] = [
                (.control, controlKey), (.option, optionKey), (.shift, shiftKey), (.command, cmdKey),
            ]
            modifiers = pairs.filter { flags.contains($0.0) }.reduce(0) { $0 | UInt32($1.1) }
            key = UInt32(event.keyCode)
            let special = Self.names[Int(event.keyCode)]
            let isFunctionKey = special?.hasPrefix("F") == true
            guard isFunctionKey || !flags.intersection([.control, .option, .command]).isEmpty else { return nil }
            name = special ?? event.charactersIgnoringModifiers?.uppercased() ?? ""
            if name.isEmpty { return nil }
        }

        init(_ key: Int, _ name: String) {
            self.key = UInt32(key)
            self.name = name
            modifiers = UInt32(controlKey | optionKey | cmdKey)
        }

        private static let names: [Int: String] = [
            kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓", kVK_Space: "Space",
            kVK_Return: "↩", kVK_Tab: "⇥", kVK_Delete: "⌫", kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4",
            kVK_F5: "F5", kVK_F6: "F6", kVK_F7: "F7", kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12",
        ]
    }

    struct Action: Identifiable {
        let command: PlaybackCommand
        let name: String
        let standard: Combination
        var id: String { command.rawValue }
    }

    static let actions = [
        Action(command: .playPause, name: "Play or pause", standard: .init(kVK_ANSI_P, "P")),
        Action(command: .next, name: "Next song", standard: .init(kVK_RightArrow, "→")),
        Action(command: .previous, name: "Previous song", standard: .init(kVK_LeftArrow, "←")),
        Action(command: .volumeUp, name: "Volume up", standard: .init(kVK_UpArrow, "↑")),
        Action(command: .volumeDown, name: "Volume down", standard: .init(kVK_DownArrow, "↓")),
        Action(command: .like, name: "Like or unlike", standard: .init(kVK_ANSI_L, "L")),
        Action(command: .addToPlaylist, name: "Add to playlist", standard: .init(kVK_ANSI_A, "A")),
    ]

    var isEnabled = UserDefaults.standard.object(forKey: "hotKeysEnabled") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(isEnabled, forKey: "hotKeysEnabled")
            update()
        }
    }
    /// The user's own choices, by action.
    private(set) var custom: [String: Combination] = {
        UserDefaults.standard.data(forKey: "hotKeys").flatMap { try? JSONDecoder().decode([String: Combination].self, from: $0) }
            ?? [:]
    }()
    /// Actions whose keys another app, or another action here, already has.
    private(set) var unavailable: Set<String> = []
    /// The action waiting for new keys.
    private(set) var recording: String?

    private var onPress: ((PlaybackCommand) -> Void)?
    private var registered: [EventHotKeyRef] = []
    private var monitor: Any?

    func combination(for action: Action) -> Combination { custom[action.id] ?? action.standard }

    func start(onPress: @escaping (PlaybackCommand) -> Void) {
        self.onPress = onPress
        var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, context in
                var id = EventHotKeyID()
                GetEventParameter(
                    event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
                    MemoryLayout<EventHotKeyID>.size, nil, &id)
                guard let context else { return noErr }
                let hotKeys = Unmanaged<HotKeys>.fromOpaque(context).takeUnretainedValue()
                let index = Int(id.id)
                // Carbon delivers these on the main thread.
                MainActor.assumeIsolated { hotKeys.onPress?(HotKeys.actions[index].command) }
                return noErr
            }, 1, &type, Unmanaged.passUnretained(self).toOpaque(), nil)
        update()
    }

    // MARK: Recording

    /// Takes the next key press as the action's shortcut. Escape cancels.
    func record(_ action: Action) {
        stopRecording()
        recording = action.id
        update()  // Frees the current keys, so they can be pressed again here.
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            if Int(event.keyCode) == kVK_Escape {
                stopRecording()
            } else if let keys = Combination(event) {
                custom[action.id] = keys == action.standard ? nil : keys
                save()
                stopRecording()
            } else {
                NSSound.beep()
            }
            return nil
        }
    }

    func stopRecording() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        guard recording != nil else { return }
        recording = nil
        update()
    }

    func resetAll() {
        custom = [:]
        save()
        update()
    }

    private func save() { UserDefaults.standard.set(try? JSONEncoder().encode(custom), forKey: "hotKeys") }

    private func update() {
        for hotKey in registered { UnregisterEventHotKey(hotKey) }
        registered = []
        unavailable = []
        guard isEnabled, recording == nil else { return }
        for (index, action) in Self.actions.enumerated() {
            let keys = combination(for: action)
            var reference: EventHotKeyRef?
            let status = RegisterEventHotKey(
                keys.key, keys.modifiers, EventHotKeyID(signature: 0x5357_4454, id: UInt32(index)),
                GetApplicationEventTarget(), 0, &reference)
            if status == noErr, let reference { registered.append(reference) } else { unavailable.insert(action.id) }
        }
        Logger(subsystem: Identifiers.hostApp, category: "shortcuts").notice(
            "Registered \(self.registered.count) of \(Self.actions.count) shortcuts")
    }
}
