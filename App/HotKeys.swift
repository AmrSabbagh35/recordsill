import AppKit
import Carbon.HIToolbox
import OSLog

/// Keyboard shortcuts that work in every app. Carbon's hot keys are still the
/// only way to do this without asking for Accessibility access.
@MainActor
final class HotKeys: ObservableObject {
    struct Shortcut: Identifiable {
        let command: PlaybackCommand
        let key: Int
        let label: String
        let name: String
        var id: Int { key }
    }

    static let all = [
        Shortcut(command: .playPause, key: kVK_ANSI_P, label: "⌃⌥⌘P", name: "Play or pause"),
        Shortcut(command: .next, key: kVK_RightArrow, label: "⌃⌥⌘→", name: "Next song"),
        Shortcut(command: .previous, key: kVK_LeftArrow, label: "⌃⌥⌘←", name: "Previous song"),
        Shortcut(command: .volumeUp, key: kVK_UpArrow, label: "⌃⌥⌘↑", name: "Volume up"),
        Shortcut(command: .volumeDown, key: kVK_DownArrow, label: "⌃⌥⌘↓", name: "Volume down"),
        Shortcut(command: .like, key: kVK_ANSI_L, label: "⌃⌥⌘L", name: "Like or unlike"),
    ]

    @Published var isEnabled = UserDefaults.standard.object(forKey: "hotKeysEnabled") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(isEnabled, forKey: "hotKeysEnabled")
            update()
        }
    }
    /// Shortcuts another app already owns.
    @Published private(set) var unavailable: Set<Int> = []

    private var onPress: ((PlaybackCommand) -> Void)?
    private var registered: [EventHotKeyRef] = []

    func start(onPress: @escaping (PlaybackCommand) -> Void) {
        self.onPress = onPress
        var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, context in
            var id = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
                              MemoryLayout<EventHotKeyID>.size, nil, &id)
            guard let context else { return noErr }
            let hotKeys = Unmanaged<HotKeys>.fromOpaque(context).takeUnretainedValue()
            let index = Int(id.id)
            // Carbon delivers these on the main thread.
            MainActor.assumeIsolated { hotKeys.onPress?(HotKeys.all[index].command) }
            return noErr
        }, 1, &type, Unmanaged.passUnretained(self).toOpaque(), nil)
        update()
    }

    private func update() {
        registered.forEach { UnregisterEventHotKey($0) }
        registered = []
        unavailable = []
        guard isEnabled else { return }
        for (index, shortcut) in Self.all.enumerated() {
            var reference: EventHotKeyRef?
            let status = RegisterEventHotKey(UInt32(shortcut.key), UInt32(controlKey | optionKey | cmdKey),
                                             EventHotKeyID(signature: 0x5357_4454, id: UInt32(index)), GetApplicationEventTarget(), 0, &reference)
            if status == noErr, let reference { registered.append(reference) } else { unavailable.insert(shortcut.key) }
        }
        Logger(subsystem: Identifiers.hostApp, category: "shortcuts").notice("Registered \(self.registered.count) of \(Self.all.count) shortcuts")
    }
}
