import ServiceManagement
import SwiftUI

/**
 * where takaweb lives and the read token to follow it with
 */
struct SettingsForm: View {
    @Environment(Stats.self) private var stats

    let canClose: Bool
    let onDone: () -> Void

    @State private var url = ""
    @State private var token = ""
    @State private var atLogin = SMAppService.mainApp.status == .enabled

    private var canSave: Bool {
        URL(string: url.trimmingCharacters(in: .whitespaces))?.scheme?.hasPrefix("http") == true
            && (!token.isEmpty || Keychain.token() != nil)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Logo(size: 38)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Connect to TakaWeb").font(.title3.weight(.semibold))
                    Text("Follow your stats live").font(.callout).foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)

                if canClose {
                    Button(action: onDone) {
                        Image(systemName: "xmark")
                            .frame(width: 30, height: 30)
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.circle)
                    .help("Close")
                }
            }
            .padding(12)
            .glassEffect(.regular.tint(.taka.opacity(0.08)), in: .rect(cornerRadius: 18))

            VStack(alignment: .leading, spacing: 8) {
                Text("Address").font(.caption).foregroundStyle(.secondary)
                TextField("https://taka.example.com", text: $url)
                    .textContentType(.URL)

                Text("Read token").font(.caption).foregroundStyle(.secondary)
                SecureField(Keychain.token() == nil ? "takaweb_…" : "Saved, paste a new one to replace it", text: $token)
                    .onSubmit(save)
            }
            .textFieldStyle(.roundedBorder)

            Label("Create one under Settings → Remote → Device tokens with Read only on, or with takaweb token create <name> --read.", systemImage: "info.circle")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Divider()

            HStack {
                Text("Open at login")
                Spacer()
                Toggle("Open at login", isOn: $atLogin)
                    .toggleStyle(.switch)
                    .labelsHidden()
            }
            .onChange(of: atLogin) { _, enabled in
                    // only works from the app bundle, so it quietly stays off otherwise
                    do {
                        if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                    } catch {
                        atLogin = SMAppService.mainApp.status == .enabled
                    }
                }

            Divider()

            HStack {
                Button {
                    NSApp.terminate(nil)
                } label: {
                    Image(systemName: "power")
                        .frame(width: 18, height: 18)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .help("Quit TakaThere")

                Spacer()

                Button("Save", action: save)
                    .buttonStyle(.glassProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(!canSave)
            }
        }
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
