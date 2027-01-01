import ServiceManagement
import SwiftUI

/**
 * the connection, how the menu bar item and popover look, and starting at login
 */
struct SettingsForm: View {
    @Environment(Stats.self) private var stats
    @Environment(Preferences.self) private var preferences

    let canClose: Bool
    let onDone: () -> Void

    @State private var url = ""
    @State private var token = ""
    @State private var atLogin = SMAppService.mainApp.status == .enabled

    private var trimmedURL: String {
        url.trimmingCharacters(in: .whitespacesAndNewlines).trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    }

    private var canSave: Bool {
        URL(string: trimmedURL)?.scheme?.hasPrefix("http") == true
            && (!token.isEmpty || Keychain.token() != nil)
            && (trimmedURL != stats.url || !token.isEmpty)
    }

    var body: some View {
        @Bindable var preferences = preferences

        VStack(alignment: .leading, spacing: 16) {
            header

            Group {
                Section(title: "Connection") {
                    VStack(alignment: .leading, spacing: 8) {
                        TextField("https://taka.example.com", text: $url)
                            .textContentType(.URL)

                        SecureField(Keychain.token() == nil ? "Read token, takaweb_…" : "Read token, saved", text: $token)
                            .onSubmit(save)

                        HStack(alignment: .top) {
                            Text("Create a read token in TakaWeb under Settings → Remote → Device tokens, with Read only on.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)

                            Spacer(minLength: 8)

                            Button(stats.state == .unconfigured ? "Connect" : "Save", action: save)
                                .glassButton(prominent: true)
                                .keyboardShortcut(.defaultAction)
                                .disabled(!canSave)
                        }
                    }
                    .textFieldStyle(.roundedBorder)
                }

                Section(title: "Menu bar") {
                    // segmented, a pop-up menu would close the popover it opens from
                    Picker("Show", selection: $preferences.display) {
                        ForEach(MenuDisplay.allCases) { Text($0.short).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(maxWidth: .infinity)
                }

                Section(title: "Appearance") {
                    VStack(alignment: .leading, spacing: 12) {
                        Row(label: "Mode") {
                            Picker("Mode", selection: $preferences.appearance) {
                                ForEach(Appearance.allCases) { Text($0.label).tag($0) }
                            }
                            .pickerStyle(.segmented)
                            .labelsHidden()
                            .fixedSize()
                        }

                        Row(label: "Theme") {
                            Text(preferences.theme.name).foregroundStyle(.secondary)
                        }

                        Swatches(selection: $preferences.themeID)
                    }
                }

                Section(title: "General") {
                    Row(label: "Open at login") {
                        Toggle("Open at login", isOn: $atLogin)
                            .toggleStyle(.switch)
                            .labelsHidden()
                            .controlSize(.small)
                    }
                    .onChange(of: atLogin) { _, enabled in
                        // only works from the app bundle, so it quietly stays off otherwise
                        do {
                            if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                        } catch {
                            atLogin = SMAppService.mainApp.status == .enabled
                        }
                    }
                }
            }

            Divider()

            HStack {
                Button {
                    NSApp.terminate(nil)
                } label: {
                    Label("Quit TakaThere", systemImage: "power")
                }
                .glassButton()

                Spacer()

                Text("v\(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev")")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .onAppear { url = stats.url }
    }

    /**
     * logo, title and the way back to the stats
     */
    private var header: some View {
        HStack(spacing: 12) {
            Logo(size: 38)

            VStack(alignment: .leading, spacing: 2) {
                Text(canClose ? "Settings" : "Connect to TakaWeb").font(.title3.weight(.semibold))
                Text(canClose ? "Make it yours" : "Follow your stats live").font(.callout).foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)

            if canClose {
                Button(action: onDone) {
                    Image(systemName: "xmark")
                        .frame(width: 30, height: 30)
                }
                .glassButton()
                .buttonBorderShape(.circle)
                .help("Back to your stats")
            }
        }
        .padding(12)
        .card()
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

/**
 * a titled group of settings
 */
private struct Section<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)

            content
        }
    }
}

/**
 * a label on the left and its control on the right
 */
private struct Row<Control: View>: View {
    let label: String
    @ViewBuilder let control: Control

    var body: some View {
        HStack {
            Text(label)
            Spacer()
            control
        }
    }
}

/**
 * every theme as a color dot, the picked one ringed
 */
private struct Swatches: View {
    @Environment(\.colorScheme) private var scheme

    @Binding var selection: String

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(22), spacing: 8), count: 10), alignment: .leading, spacing: 8) {
            ForEach(Theme.all) { theme in
                Button {
                    withAnimation(.smooth) { selection = theme.id }
                } label: {
                    Circle()
                        .fill(theme.color(scheme).gradient)
                        .frame(width: 18, height: 18)
                        .padding(2)
                        .overlay {
                            Circle()
                                .strokeBorder(theme.id == selection ? Color.primary : .clear, lineWidth: 1.5)
                        }
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .help(theme.name)
                .accessibilityLabel(theme.name)
                .accessibilityAddTraits(theme.id == selection ? .isSelected : [])
            }
        }
    }
}
