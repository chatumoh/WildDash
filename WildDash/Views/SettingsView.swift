import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Audio & Feel") {
                    Toggle("Sound Effects", isOn: $store.soundEnabled)
                    Toggle("Haptic Feedback", isOn: $store.hapticsEnabled)
                }

                Section("Controls") {
                    Toggle("On-Screen Arrow Buttons", isOn: $store.showOnScreenControls)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Gestures always active:")
                            .font(.caption.weight(.bold))
                            .foregroundColor(.secondary)
                        Text("• Swipe Left / Right to switch lanes\n• Swipe Up to jump (twice for Pip)\n• Swipe Down to roll under gates or fast-fall\n• Double-Tap or tap orb for Special Ability")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 4)
                }

                Section("Expedition") {
                    Toggle("Auto-Cycle Biomes (Jungle → Mountain → Wild)", isOn: $store.cycleBiomes)
                    HStack {
                        Text("Best Distance")
                        Spacer()
                        Text("\(store.bestDistance) m")
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text("High Score")
                        Spacer()
                        Text("\(store.highScore)")
                            .foregroundColor(.secondary)
                    }
                }

                Section {
                    Button(role: .destructive) {
                        confirmReset = true
                    } label: {
                        Text("Reset Saved Progress")
                    }
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .alert("Reset all progress?", isPresented: $confirmReset) {
                Button("Cancel", role: .cancel) {}
                Button("Reset", role: .destructive) {
                    store.resetProgress()
                }
            } message: {
                Text("This clears your high score, acorns, and unlocked heroes back to Dash.")
            }
        }
    }
}
