import ServiceManagement
import SwiftUI

/**
 * where takaweb lives and the read token to follow it with
 */
struct SettingsForm: View {
    @Environment(Stats.self) private var stats

    let onDone: () -> Void

    @State private var url = ""
    @State private var token = ""
    @State private var atLogin = SMAppService.mainApp.status == .enabled

    private var canSave: Bool {
        URL(string: url.trimmingCharacters(in: .whitespaces))?.scheme?.hasPrefix("http") == true
            && (!token.isEmpty || Keychain.token() != nil)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Connect to TakaWeb").font(.headline)

            Text("Create a read token under Settings → Remote → Device tokens with Read only on, or run takaweb token create <name> --read.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            TextField("https://taka.example.com", text: $url)
                .textContentType(.URL)

            SecureField(Keychain.token() == nil ? "takaweb_…" : "Saved, paste a new one to replace it", text: $token)
                .onSubmit(save)

            Toggle("Open at login", isOn: $atLogin)
                .onChange(of: atLogin) { _, enabled in
                    // only works from the app bundle, so it quietly stays off otherwise
                    do {
                        if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                    } catch {
                        atLogin = SMAppService.mainApp.status == .enabled
                    }
                }

            HStack {
                Spacer()
                Button("Save", action: save)
                    .keyboardShortcut(.defaultAction)
                    .disabled(!canSave)
            }
        }
        .textFieldStyle(.roundedBorder)
        .onAppear { url = stats.url }
    }

    /**
     * store the connection and go back to the stats
     */
    private func save() {
        guard canSave else { return }

        stats.configure(url: url, token: token)
        token = ""
        onDone()
    }
}
