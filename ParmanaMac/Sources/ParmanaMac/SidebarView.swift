import SwiftUI

struct SidebarView: View {
    @Bindable var client: HarnessClient
    @Environment(\.openSettings) private var openSettings

    private let taskOrder = ["code", "reasoning", "fast", "long_context", "local"]

    var body: some View {
        VStack(spacing: 0) {
            // Brand Header
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(statusColor)
                        .frame(width: 9, height: 9)
                        .shadow(color: statusColor.opacity(0.8), radius: 5)
                    Text("PARMANA")
                        .font(.system(size: 16, weight: .heavy, design: .monospaced))
                        .foregroundStyle(EleshTheme.neon)
                    Text("_2.0")
                        .font(.system(size: 16, weight: .light, design: .monospaced))
                        .foregroundStyle(EleshTheme.muted)
                    Spacer()
                }
                Text("HAR BAR NAYA · BY ELESH")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(EleshTheme.muted)
                    .tracking(1.4)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(EleshTheme.bg2)

            Divider().overlay(EleshTheme.border)

            List {
                Section {
                    if client.status.providersLoaded.isEmpty {
                        Text("Booting gateway…")
                            .font(.caption.monospaced())
                            .foregroundStyle(EleshTheme.muted)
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
                        .tint(EleshTheme.neon)

                        if !client.status.model.isEmpty {
                            Text(client.status.model)
                                .font(.caption2.monospaced())
                                .foregroundStyle(EleshTheme.muted)
                                .lineLimit(1)
                        }
                    }
                } header: {
                    Text("// ACTIVE BACKEND")
                        .font(.caption2.monospaced())
                        .foregroundStyle(EleshTheme.neon)
                }

                if !client.status.routing.isEmpty {
                    Section {
                        ForEach(taskOrder.filter { client.status.routing[$0] != nil }, id: \.self) { task in
                            let target = client.status.routing[task] ?? ""
                            let active = target == client.status.provider
                            Button {
                                client.setTask(task)
                            } label: {
                                HStack {
                                    Text(task.replacingOccurrences(of: "_", with: " "))
                                        .font(.caption.monospaced())
                                        .foregroundStyle(active ? EleshTheme.neon : EleshTheme.text)
                                    Spacer()
                                    Text(target)
                                        .font(.caption2.monospaced())
                                        .foregroundStyle(active ? EleshTheme.neon : EleshTheme.muted)
                                }
                                .padding(.vertical, 2)
                            }
                            .buttonStyle(.plain)
                        }
                    } header: {
                        Text("// TASK ROUTING")
                            .font(.caption2.monospaced())
                            .foregroundStyle(EleshTheme.neon)
                    }
                }

                if !client.status.skills.isEmpty {
                    Section {
                        FlowChips(items: client.status.skills)
                    } header: {
                        Text("// SKILLS")
                            .font(.caption2.monospaced())
                            .foregroundStyle(EleshTheme.neon)
                    }
                }

                Section {
                    Button {
                        client.clearSession()
                    } label: {
                        Label("New Chat", systemImage: "square.and.pencil")
                    }

                    Button {
                        client.showCommandPalette = true
                    } label: {
                        HStack {
                            Label("Command Palette", systemImage: "command")
                            Spacer()
                            Text("⌘K")
                                .font(.caption2.monospaced())
                                .foregroundStyle(EleshTheme.muted)
                        }
                    }

                    Button {
                        client.showInspector.toggle()
                    } label: {
                        HStack {
                            Label("Harness Inspector", systemImage: "sidebar.right")
                            Spacer()
                            Text("⌘I")
                                .font(.caption2.monospaced())
                                .foregroundStyle(EleshTheme.muted)
                        }
                    }

                    Button {
                        client.showSetupSheet = true
                    } label: {
                        Label("Provider & API Setup", systemImage: "key.fill")
                    }

                    Button {
                        openSettings()
                    } label: {
                        HStack {
                            Label("Settings…", systemImage: "gearshape")
                            Spacer()
                            Text("⌘,")
                                .font(.caption2.monospaced())
                                .foregroundStyle(EleshTheme.muted)
                        }
                    }
                } header: {
                    Text("// CONTROLS")
                        .font(.caption2.monospaced())
                        .foregroundStyle(EleshTheme.neon)
                }
            }
            .scrollContentBackground(.hidden)
            .background(EleshTheme.bg)
        }
        .background(EleshTheme.bg)
    }

    private var statusColor: Color {
        if client.connectionError != nil { return EleshTheme.danger }
        if client.isConnecting || client.isBootstrapping { return .orange }
        return EleshTheme.neon
    }
}

struct FlowChips: View {
    let items: [String]

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 5)], alignment: .leading, spacing: 5) {
            ForEach(items, id: \.self) { skill in
                Text(skill)
                    .font(.caption2.monospaced())
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(EleshTheme.neon.opacity(0.10))
                    .foregroundStyle(EleshTheme.neon)
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(EleshTheme.neon.opacity(0.25)))
            }
        }
        .padding(.vertical, 2)
    }
}
