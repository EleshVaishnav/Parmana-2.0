import SwiftUI

struct SetupSheet: View {
    @Bindable var client: HarnessClient
    @Environment(\.dismiss) private var dismiss

    @State private var selectedProvider = "gemini"
    @State private var apiKey = ""

    private var selectedSpec: ProviderSpec? {
        client.status.providerSpecs.first(where: { $0.id == selectedProvider })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                Image(systemName: "sparkles")
                    .font(.title2)
                    .foregroundStyle(Color.accentColor)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Welcome to Parmana 2.0")
                        .font(.title3.bold())
                    Text("Pick your AI provider and enter your API key — saved locally in .env.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Picker("Provider", selection: $selectedProvider) {
                ForEach(client.status.providerSpecs) { spec in
                    Text(spec.label).tag(spec.id)
                }
            }
            .pickerStyle(.menu)

            if let spec = selectedSpec {
                if !spec.envVar.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(spec.envVar)
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                        SecureField("Paste your \(spec.id) API key", text: $apiKey)
                            .textFieldStyle(.roundedBorder)
                        if !spec.hint.isEmpty {
                            Text(spec.hint)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .textSelection(.enabled)
                        }
                    }
                } else {
                    Label(spec.hint, systemImage: "desktopcomputer")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            HStack {
                Button("Skip for Now") {
                    dismiss()
                }
                Spacer()
                Button("Save & Start") {
                    var keys: [String: String] = [:]
                    if let envVar = selectedSpec?.envVar, !envVar.isEmpty {
                        keys[envVar] = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
                    }
                    client.saveSettings(
                        defaultProvider: selectedProvider,
                        keys: keys,
                        stream: client.status.stream
                    )
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .disabled(selectedSpec?.envVar.isEmpty == false && apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && selectedSpec?.configured == false)
            }
        }
        .padding(22)
        .frame(width: 470)
        .onAppear {
            if client.status.providerSpecs.contains(where: { $0.id == client.status.provider }) {
                selectedProvider = client.status.provider
            }
        }
    }
}
