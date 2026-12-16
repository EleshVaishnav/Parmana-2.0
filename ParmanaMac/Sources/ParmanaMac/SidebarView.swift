import SwiftUI

struct SidebarView: View {
    @Bindable var client: HarnessClient
    @Environment(\.openSettings) private var openSettings

    private let taskOrder = ["code", "reasoning", "fast", "long_context", "local"]

    var body: some View {
        List {
            Section {
                HStack(spacing: 10) {
                    Circle()
                        .fill(client.connectionError != nil ? Color.red : (client.isConnecting || client.isBootstrapping ? Color.orange : Color.green))
                        .frame(width: 9, height: 9)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Parmana 2.0")
                            .font(.headline)
                        Text(client.isBootstrapping ? "Installing dependencies…" : (client.status.model.isEmpty ? client.status.provider : "\(client.status.provider) · \(client.status.model)"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                .padding(.vertical, 4)
            }

            Section("Active Provider") {
                if client.status.providersLoaded.isEmpty {
                    Text("Loading providers…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Picker("Provider", selection: Binding(
                        get: { client.status.provider },
                        set: { newVal in client.setProvider(newVal) }
                    )) {
                        ForEach(client.status.providersLoaded, id: \.self) { prov in
                            Text(prov).tag(prov)
                        }
                    }
                    .labelsHidden()
                }
            }

            if !client.status.routing.isEmpty {
                Section("Quick Task Route") {
                    ForEach(taskOrder.filter { client.status.routing[$0] != nil }, id: \.self) { task in
                        Button {
                            client.setTask(task)
                        } label: {
                            HStack {
                                Text(task.replacingOccurrences(of: "_", with: " ").capitalized)
                                Spacer()
                                Text(client.status.routing[task] ?? "")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Section("Harness Telemetry") {
                LabeledContent("Session Turns", value: "\(client.status.sessionTurns)")
                LabeledContent("Vector Chunks", value: "\(client.status.vectorChunks)")
                if !client.status.skills.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Active Skills")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        FlowChips(items: client.status.skills)
                    }
                    .padding(.top, 2)
                }
            }

            Section("Actions") {
                Button {
                    client.clearSession()
                } label: {
                    Label("New Chat", systemImage: "square.and.pencil")
                }

                Button {
                    client.showSetupSheet = true
                } label: {
                    Label("Provider & API Setup", systemImage: "key.fill")
                }

                Button {
                    openSettings()
                } label: {
                    Label("Settings…", systemImage: "gearshape")
                }
            }
        }
        .listStyle(.sidebar)
        .navigationTitle("Parmana")
    }
}

struct FlowChips: View {
    let items: [String]

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 80), spacing: 4)], alignment: .leading, spacing: 4) {
            ForEach(items, id: \.self) { skill in
                Text(skill)
                    .font(.caption2.monospaced())
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(Color.accentColor.opacity(0.12))
                    .foregroundStyle(Color.accentColor)
                    .clipShape(RoundedRectangle(cornerRadius: 5))
            }
        }
    }
}
