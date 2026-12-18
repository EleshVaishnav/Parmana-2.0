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

            TelegramSettingsTab(client: client)
                .tabItem {
                    Label("Telegram", systemImage: "paperplane.fill")
                }

            RoutinesSettingsTab(client: client)
                .tabItem {
                    Label("Routines", systemImage: "clock.arrow.2.circlepath")
                }

            WorkspaceSettingsTab(client: client)
                .tabItem {
                    Label("SOUL & Heartbeat", systemImage: "doc.text.fill")
                }

            BenchmarkSettingsTab(client: client)
                .tabItem {
                    Label("Benchmark", systemImage: "gauge.with.dots.needle.67percent")
                }
        }
        .frame(width: 640, height: 480)
        .background(EleshTheme.bg)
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
                .tint(EleshTheme.neon)
            }

            Section("API Keys (stored locally in .env)") {
                ForEach(client.status.providerSpecs.filter { !$0.envVar.isEmpty }) { spec in
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(spec.id.uppercased())
                                    .font(.caption.monospaced().bold())
                                if spec.configured {
                                    Text("ACTIVE")
                                        .font(.caption2.monospaced().bold())
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(EleshTheme.neon.opacity(0.16))
                                        .foregroundStyle(EleshTheme.neon)
                                        .clipShape(RoundedRectangle(cornerRadius: 4))
                                }
                            }
                            Text(spec.envVar)
                                .font(.caption2.monospaced())
                                .foregroundStyle(EleshTheme.muted)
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
                        .foregroundStyle(EleshTheme.neon)
                        .font(.caption.monospaced())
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
                .tint(EleshTheme.neonDim)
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
    @State private var memoryDraft = ""

    var body: some View {
        Form {
            Section("Runtime") {
                Toggle("Stream tokens live", isOn: Binding(
                    get: { client.status.stream },
                    set: { val in
                        client.saveSettings(defaultProvider: client.status.provider, keys: [:], stream: val)
                    }
                ))
                .tint(EleshTheme.neon)

                LabeledContent("Pramāṇa Folder") {
                    HStack {
                        Text(client.repoPath)
                            .font(.caption.monospaced())
                            .foregroundStyle(EleshTheme.muted)
                            .lineLimit(1)
                        Button("Change…") { client.chooseRepoFolder() }
                    }
                }
            }

            Section("Memory") {
                LabeledContent("Session Turns", value: "\(client.status.sessionTurns)")
                LabeledContent("Vector Memory Chunks", value: "\(client.status.vectorChunks)")

                VStack(alignment: .leading, spacing: 6) {
                    Text("User Profile Memory (data/MEMORY.md)")
                        .font(.caption.monospaced())
                        .foregroundStyle(EleshTheme.muted)
                    TextEditor(text: $memoryDraft)
                        .font(.caption.monospaced())
                        .frame(height: 84)
                        .padding(4)
                        .background(EleshTheme.bg)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(EleshTheme.border))

                    HStack {
                        Button("Save Profile") { client.saveUserMemory(memoryDraft) }
                        Button("Distill Session") { client.consolidateMemory() }
                        Spacer()
                        Button("Clear Session") { client.clearSession() }
                        Button("Reset All", role: .destructive) { confirmReset = true }
                    }
                }
            }
        }
        .formStyle(.grouped)
        .onAppear {
            memoryDraft = client.status.userMemory
        }
        .onChange(of: client.status.userMemory) { _, newVal in
            memoryDraft = newVal
        }
        .confirmationDialog("Reset session and ChromaDB vector memory?", isPresented: $confirmReset) {
            Button("Reset Everything", role: .destructive) { client.resetMemory() }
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
                    .font(.headline.monospaced())
                Spacer()
                Button("Run Sim") { client.runBench(sim: true) }
                    .disabled(client.isBenchmarking)
                Button("Run Live") { client.runBench(sim: false) }
                    .buttonStyle(.borderedProminent)
                    .tint(EleshTheme.neonDim)
                    .disabled(client.isBenchmarking)
            }

            if client.isBenchmarking {
                ProgressView("Benchmarking providers…")
                    .tint(EleshTheme.neon)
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

private struct TelegramSettingsTab: View {
    @Bindable var client: HarnessClient
    @State private var tokenInput: String = ""
    @State private var allowedIdsInput: String = ""
    @State private var savedBanner = false

    var body: some View {
        Form {
            Section("Remote Control via Telegram") {
                HStack {
                    Text("Status")
                    Spacer()
                    Text(client.status.telegramRunning ? "RUNNING" : (client.status.telegramConfigured ? "READY" : "NOT CONFIGURED"))
                        .font(.caption.monospaced().bold())
                        .foregroundStyle(client.status.telegramRunning ? EleshTheme.neon : EleshTheme.muted)
                }

                SecureField(
                    client.status.telegramConfigured ? "•••••••• (saved — paste to replace)" : "Bot token from @BotFather",
                    text: $tokenInput
                )

                TextField("Allowed User IDs (comma-separated, optional)", text: $allowedIdsInput)
            }

            HStack {
                if savedBanner {
                    Label("Saved", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(EleshTheme.neon)
                        .font(.caption.monospaced())
                }
                Spacer()
                Button("Save Config") {
                    client.saveTelegram(token: tokenInput, allowedIds: allowedIdsInput)
                    tokenInput = ""
                    savedBanner = true
                }
                Button(client.status.telegramRunning ? "Stop Bot" : "Start Bot") {
                    client.toggleTelegram(start: !client.status.telegramRunning)
                }
                .buttonStyle(.borderedProminent)
                .tint(client.status.telegramRunning ? EleshTheme.danger : EleshTheme.neonDim)
                .disabled(!client.status.telegramConfigured && !client.status.telegramRunning)
            }
        }
        .formStyle(.grouped)
        .onAppear {
            allowedIdsInput = client.status.telegramAllowedIds
        }
    }
}

private struct RoutinesSettingsTab: View {
    @Bindable var client: HarnessClient

    var body: some View {
        Form {
            Section("Autonomous Markdown Routines (routines/*.md)") {
                if client.routines.isEmpty {
                    Text("No routines found under ./routines/")
                        .font(.caption)
                        .foregroundStyle(EleshTheme.muted)
                } else {
                    ForEach(client.routines) { routine in
                        HStack(alignment: .center, spacing: 10) {
                            Toggle("", isOn: Binding(
                                get: { routine.enabled },
                                set: { client.toggleRoutine(name: routine.name, enabled: $0) }
                            ))
                            .labelsHidden()
                            .tint(EleshTheme.neon)

                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(routine.name)
                                        .font(.subheadline.weight(.semibold))
                                    if !routine.schedule.isEmpty {
                                        Text(routine.schedule)
                                            .font(.caption2.monospaced())
                                            .foregroundStyle(EleshTheme.neonDim)
                                    } else if !routine.watch.isEmpty {
                                        Text("watch: \(routine.watch)")
                                            .font(.caption2.monospaced())
                                            .foregroundStyle(EleshTheme.blue)
                                    }
                                }
                                Text(routine.description)
                                    .font(.caption)
                                    .foregroundStyle(EleshTheme.muted)
                                if routine.lastStatus != "idle" {
                                    Text("Last: \(routine.lastStatus)")
                                        .font(.caption2.monospaced())
                                        .foregroundStyle(routine.lastStatus == "ok" ? EleshTheme.neon : EleshTheme.muted)
                                }
                            }

                            Spacer()

                            Button("Run Now") {
                                client.runRoutine(name: routine.name)
                            }
                            .controlSize(.small)
                        }
                        .padding(.vertical, 3)
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}

private struct WorkspaceSettingsTab: View {
    @Bindable var client: HarnessClient
    @State private var selectedFile = "SOUL.md"
    @State private var draft = ""
    @State private var savedBanner = false

    var body: some View {
        Form {
            Section("OpenClaw Workspace (~/.parmana/workspace/)") {
                Picker("File", selection: $selectedFile) {
                    Text("SOUL.md").tag("SOUL.md")
                    Text("USER.md").tag("USER.md")
                    Text("HEARTBEAT.md").tag("HEARTBEAT.md")
                }
                .pickerStyle(.segmented)

                TextEditor(text: $draft)
                    .font(.caption.monospaced())
                    .frame(height: 220)
                    .padding(4)
                    .background(EleshTheme.bg)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(EleshTheme.border))

                HStack {
                    if savedBanner {
                        Label("Saved", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(EleshTheme.neon)
                            .font(.caption.monospaced())
                    }
                    Spacer()
                    if selectedFile == "HEARTBEAT.md" {
                        Button("Run Heartbeat Now") {
                            client.runHeartbeatNow()
                        }
                    }
                    Button("Save \(selectedFile)") {
                        client.saveWorkspace(file: selectedFile, content: draft)
                        savedBanner = true
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(EleshTheme.neonDim)
                }
            }
        }
        .formStyle(.grouped)
        .onAppear { syncDraft() }
        .onChange(of: selectedFile) { _, _ in
            savedBanner = false
            syncDraft()
        }
    }

    private func syncDraft() {
        switch selectedFile {
        case "USER.md": draft = client.status.userMd
        case "HEARTBEAT.md": draft = client.status.heartbeatMd
        default: draft = client.status.soulMd
        }
    }
}
