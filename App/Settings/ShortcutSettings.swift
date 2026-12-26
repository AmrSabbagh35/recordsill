import SwiftUI

struct ShortcutSettings: View {
    @Bindable var hotKeys: HotKeys

    var body: some View {
        Form {
            Section {
                Toggle("Use in every app", isOn: $hotKeys.isEnabled)
                ForEach(HotKeys.actions) { action in
                    LabeledContent(action.name) {
                        HStack {
                            if hotKeys.unavailable.contains(action.id) {
                                Text("Already in use").font(.caption).foregroundStyle(.orange)
                            }
                            Button {
                                hotKeys.recording == action.id ? hotKeys.stopRecording() : hotKeys.record(action)
                            } label: {
                                Text(hotKeys.recording == action.id ? "Press keys…" : hotKeys.combination(for: action).label)
                                    .frame(minWidth: 90)
                            }
                            .accessibilityLabel("Change shortcut for \(action.name)")
                        }
                    }
                    .disabled(!hotKeys.isEnabled)
                }
            } footer: {
                HStack {
                    Text("Click a shortcut, then press the new keys. Escape cancels.").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Button("Reset All") { hotKeys.resetAll() }.disabled(hotKeys.custom.isEmpty)
                }
            }
        }
        .formStyle(.grouped)
        .onDisappear { hotKeys.stopRecording() }
    }
}
