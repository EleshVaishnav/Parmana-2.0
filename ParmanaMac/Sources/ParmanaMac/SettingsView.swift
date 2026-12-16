import SwiftUI

struct SettingsView: View {
    @Bindable var client: HarnessClient

    var body: some View {
        TabView {
            ProvidersSettingsTab(client: client)
                .tabItem {
                    Label("Providers & Keys", systemImage: "key.fill")
                }

            HarnessSettingsTab(client: client)
                .tabItem {
                    Label("Harness & Memory", systemImage: "memorychip")
                }

            BenchmarkSettingsTab(client: client)
                .tabItem {
                    Label("Benchmark", systemImage: "gauge.with.dots.needle.67percent")
                }
        }
        .frame(width: 620, height: 470)
    }
}

private struct ProvidersSettingsTab: View {
    @Bindable var client: HarnessClient
    @State private var selectedDefault: String = "gemini"
    @State private var keyInputs: [String: String] = [:]
    @State private var savedBanner = false

    var body: some View {
        Form {
            Section("Default Provider") {
                Picker("Active Default", selection: $selectedDefault) {
                    ForEach(client.status.providerSpecs) { spec in
                        Text(spec.label).tag(spec.id)
                    }
                }
            }

            Section("API Keys (saved locally in .env)") {
                ForEach(client.status.providerSpecs.filter { !$0.envVar.isEmpty }) { spec in
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(spec.id.uppercased())
                                    .font(.caption.bold())
                                if spec.configured {
                                    Text("Configured")
                                        .font(.caption2)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(Color.green.opacity(0.16))
                                        .foregroundStyle(.green)
                                        .clipShape(Capsule())
                                }
                            }
                            Text(spec.envVar)
                                .font(.caption2.monospaced())
                                .foregroundStyle(.secondary)
                        }
                        .frame(width: 170, alignment: .leading)

                        SecureField(
                            spec.configured ? "•••••••• (saved — type to replace)" : "Paste API key",
                            text: Binding(
                                get: { keyInputs[spec.envVar] ?? "" },
                                set: { keyInputs[spec.envVar] = $0 }
                            )
                        )
                        .textFieldStyle(.roundedBorder)
                    }
                }
            }

            HStack {
                if savedBanner {
                    Label("Saved & reloaded live", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .font(.caption)
                }
                Spacer()
                Button("Save & Apply") {
                    client.saveSettings(
                        defaultProvider: selectedDefault,
                        keys: keyInputs,
                        stream: client.status.stream
                    )
                    keyInputs.removeAll()
                    savedBanner = true
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .formStyle(.grouped)
        .onAppear {
            selectedDefault = client.status.provider
        }
    }
}

private struct HarnessSettingsTab: View {
    @Bindable var client: HarnessClient
    @State private var confirmReset = false

    var body: some View {
        Form {
            Section("Runtime") {
                Toggle("Stream tokens live", isOn: Binding(
                    get: { client.status.stream },
                    set: { val in
                        client.saveSettings(defaultProvider: client.status.provider, keys: [:], stream: val)
                    }
                ))

                LabeledContent("Parmana Folder") {
                    HStack {
                        Text(client.repoPath)
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                        Button("Change…") {
                            client.chooseRepoFolder()
                        }
                    }
                }
            }

            Section("Memory") {
                LabeledContent("Session Turns", value: "\(client.status.sessionTurns)")
                LabeledContent("Vector Memory Chunks", value: "\(client.status.vectorChunks)")

                HStack {
                    Button("Clear Session") {
                        client.clearSession()
                    }
                    Button("Reset All Memory", role: .destructive) {
                        confirmReset = true
                    }
                }
            }
        }
        .formStyle(.grouped)
        .confirmationDialog("Reset session and ChromaDB vector memory?", isPresented: $confirmReset) {
            Button("Reset Everything", role: .destructive) {
                client.resetMemory()
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}

private struct BenchmarkSettingsTab: View {
    @Bindable var client: HarnessClient

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Compare Latency & Tokens Across Providers")
                    .font(.headline)
                Spacer()
                Button("Run Sim") {
                    client.runBench(sim: true)
                }
                .disabled(client.isBenchmarking)

                Button("Run Live") {
                    client.runBench(sim: false)
                }
                .buttonStyle(.borderedProminent)
                .disabled(client.isBenchmarking)
            }

            if client.isBenchmarking {
                ProgressView("Benchmarking providers…")
            }

            Table(client.benchRows) {
                TableColumn("Provider", value: \.provider)
                TableColumn("Model", value: \.model)
                TableColumn("Latency (ms)") { row in
                    Text(String(format: "%.1f", row.latencyMs))
                        .monospacedDigit()
                }
                TableColumn("Tokens", value: \.tokens)
                TableColumn("Status", value: \.status)
            }
        }
        .padding(16)
    }
}
