import SwiftUI

struct SidebarView: View {
    @Bindable var client: HarnessClient
    @Environment(\.openSettings) private var openSettings

    private let quickProviders = ["gemini", "openai", "anthropic", "groq", "openrouter", "ollama"]
    private let taskItems: [(id: String, label: String, icon: String)] = [
        ("code", "Code", "chevron.left.forwardslash.chevron.right"),
        ("reasoning", "Reason", "brain.head.profile"),
        ("fast", "Fast", "bolt.fill"),
        ("long_context", "Long Ctx", "doc.text.magnifyingglass"),
        ("local", "Local", "desktopcomputer"),
    ]

    var body: some View {
        VStack(spacing: 0) {
            brandHeader
            Divider().overlay(EleshTheme.border)

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    activeBackendSection
                    taskRoutingSection
                    skillsSection
                    memorySection
                }
                .padding(12)
            }

            Divider().overlay(EleshTheme.border)
            bottomDock
        }
        .background(Color(red: 12 / 255, green: 12 / 255, blue: 20 / 255))
        .overlay(alignment: .trailing) {
            Rectangle().fill(EleshTheme.border).frame(width: 1)
        }
    }

    private var brandHeader: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(statusColor)
                .frame(width: 9, height: 9)
                .shadow(color: statusColor.opacity(0.85), radius: 6)

            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 0) {
                    Text("PARMANA")
                        .font(.system(size: 15, weight: .heavy, design: .monospaced))
                        .foregroundStyle(EleshTheme.neon)
                    Text("_2.0")
                        .font(.system(size: 15, weight: .light, design: .monospaced))
                        .foregroundStyle(EleshTheme.muted)
                }
                Text("HAR BAR NAYA · BY ELESH")
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(EleshTheme.muted)
                    .tracking(1.1)
            }

            Spacer()

            Button {
                client.clearSession()
            } label: {
                Image(systemName: "square.and.pencil")
                    .font(.subheadline)
                    .foregroundStyle(EleshTheme.neon)
                    .padding(6)
                    .background(EleshTheme.bg3)
                    .clipShape(RoundedRectangle(cornerRadius: 7))
                    .overlay(RoundedRectangle(cornerRadius: 7).stroke(EleshTheme.neon.opacity(0.35)))
            }
            .buttonStyle(.plain)
            .help("New Chat (⌘N)")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
        .background(EleshTheme.bg2)
    }

    private var activeBackendSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("ACTIVE BACKEND")

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(client.status.provider.uppercased())
                            .font(.caption.monospaced().bold())
                            .foregroundStyle(EleshTheme.neon)
                        Text(client.isBootstrapping ? "Installing…" : (client.status.model.isEmpty ? "initializing" : client.status.model))
                            .font(.caption2.monospaced())
                            .foregroundStyle(EleshTheme.muted)
                            .lineLimit(1)
                    }
                    Spacer()
                    if let spec = client.status.providerSpecs.first(where: { $0.id == client.status.provider }) {
                        Text(spec.configured ? "READY" : "NO KEY")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background((spec.configured ? EleshTheme.neon : Color.orange).opacity(0.14))
                            .foregroundStyle(spec.configured ? EleshTheme.neon : Color.orange)
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                }

                // Quick provider pills
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 5), GridItem(.flexible(), spacing: 5)], spacing: 5) {
                    ForEach(quickProviders.filter { client.status.providersLoaded.isEmpty || client.status.providersLoaded.contains($0) }, id: \.self) { prov in
                        SidebarPillButton(
                            title: prov,
                            isActive: client.status.provider == prov
                        ) {
                            client.setProvider(prov)
                        }
                    }
                }

                // Full 27-provider dropdown
                if !client.status.providersLoaded.isEmpty {
                    Picker("All Providers", selection: Binding(
                        get: { client.status.provider },
                        set: { client.setProvider($0) }
                    )) {
                        ForEach(client.status.providersLoaded, id: \.self) { prov in
                            Text("All (\(client.status.providersLoaded.count)): \(prov)").tag(prov)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                    .tint(EleshTheme.neon)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(10)
            .eleshCard()
        }
    }

    private var taskRoutingSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("TASK ROUTING")

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)], spacing: 6) {
                ForEach(taskItems.filter { client.status.routing[$0.id] != nil }, id: \.id) { item in
                    let target = client.status.routing[item.id] ?? ""
                    let active = target == client.status.provider
                    SidebarTaskTile(
                        title: item.label,
                        target: target,
                        icon: item.icon,
                        isActive: active
                    ) {
                        client.setTask(item.id)
                    }
                }
            }
        }
    }

    private var skillsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                sectionTitle("SKILLS")
                Spacer()
                Button("Sandbox") {
                    client.showInspector = true
                }
                .font(.caption2.monospaced())
                .foregroundStyle(EleshTheme.blue)
                .buttonStyle(.plain)
            }

            if client.status.skills.isEmpty {
                Text("Loading skills…")
                    .font(.caption2.monospaced())
                    .foregroundStyle(EleshTheme.muted)
            } else {
                FlowChips(items: client.status.skills) { skill in
                    handleSkillClick(skill)
                }
            }
        }
    }

    private var memorySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("MEMORY")
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(client.status.sessionTurns) turns · \(client.status.vectorChunks) chunks")
                        .font(.caption.monospaced())
                        .foregroundStyle(EleshTheme.text)
                    Text("RAM + ChromaDB")
                        .font(.caption2.monospaced())
                        .foregroundStyle(EleshTheme.muted)
                }
                Spacer()
                Button {
                    client.clearSession()
                } label: {
                    Image(systemName: "trash")
                        .font(.caption)
                        .foregroundStyle(EleshTheme.muted)
                        .padding(6)
                        .background(EleshTheme.bg)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)
                .help("Clear current session")
            }
            .padding(10)
            .eleshCard()
        }
    }

    private var bottomDock: some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                DockActionButton(title: "Palette", shortcut: "⌘K", icon: "command") {
                    client.showCommandPalette = true
                }
                DockActionButton(title: "Keys", shortcut: "", icon: "key.fill") {
                    client.showSetupSheet = true
                }
                DockActionButton(title: "Settings", shortcut: "⌘,", icon: "gearshape.fill") {
                    openSettings()
                }
            }
        }
        .padding(10)
        .background(EleshTheme.bg2)
    }

    private func sectionTitle(_ text: String) -> some View {
        Text("// \(text)")
            .font(.system(size: 10, weight: .bold, design: .monospaced))
            .foregroundStyle(EleshTheme.neon)
            .tracking(0.8)
    }

    private func handleSkillClick(_ skill: String) {
        switch skill {
        case "calculator":
            client.runSkill("calculator", args: ["expression": "x**2 - 5*x + 6", "mode": "solve"])
        case "unit_convert":
            client.runSkill("unit_convert", args: ["value": 42, "from_unit": "km", "to_unit": "miles"])
        case "run_python":
            client.runSkill("run_python", args: ["code": "print([n for n in range(2, 30) if all(n % d for d in range(2, n))])"])
        default:
            client.showInspector = true
        }
    }

    private var statusColor: Color {
        if client.connectionError != nil { return EleshTheme.danger }
        if client.isConnecting || client.isBootstrapping { return .orange }
        return EleshTheme.neon
    }
}

private struct SidebarPillButton: View {
    let title: String
    let isActive: Bool
    let action: () -> Void
    @State private var hovered = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption2.monospaced().bold())
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5)
                .background(isActive ? EleshTheme.neon.opacity(0.18) : (hovered ? EleshTheme.bg3 : EleshTheme.bg))
                .foregroundStyle(isActive ? EleshTheme.neon : EleshTheme.text)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(isActive ? EleshTheme.neon : (hovered ? EleshTheme.neon.opacity(0.4) : EleshTheme.border))
                )
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
    }
}

private struct SidebarTaskTile: View {
    let title: String
    let target: String
    let icon: String
    let isActive: Bool
    let action: () -> Void
    @State private var hovered = false

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Image(systemName: icon)
                        .font(.caption2)
                        .foregroundStyle(isActive ? EleshTheme.neon : EleshTheme.blue)
                    Text(title)
                        .font(.caption2.monospaced().bold())
                        .foregroundStyle(isActive ? EleshTheme.neon : EleshTheme.text)
                }
                Text("→ \(target)")
                    .font(.system(size: 9.5, design: .monospaced))
                    .foregroundStyle(EleshTheme.muted)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(8)
            .background(isActive ? EleshTheme.neon.opacity(0.10) : (hovered ? EleshTheme.bg3 : EleshTheme.bg2))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isActive ? EleshTheme.neon.opacity(0.75) : (hovered ? EleshTheme.blue.opacity(0.55) : EleshTheme.border))
            )
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
    }
}

private struct DockActionButton: View {
    let title: String
    let shortcut: String
    let icon: String
    let action: () -> Void
    @State private var hovered = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundStyle(hovered ? EleshTheme.neon : EleshTheme.text)
                Text(shortcut.isEmpty ? title : "\(title) \(shortcut)")
                    .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(hovered ? EleshTheme.neon : EleshTheme.muted)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 7)
            .background(hovered ? EleshTheme.bg3 : EleshTheme.bg)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(hovered ? EleshTheme.neon.opacity(0.45) : EleshTheme.border))
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
    }
}

struct FlowChips: View {
    let items: [String]
    var onTap: ((String) -> Void)? = nil

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 5)], alignment: .leading, spacing: 5) {
            ForEach(items, id: \.self) { skill in
                Button {
                    onTap?(skill)
                } label: {
                    Text(skill)
                        .font(.caption2.monospaced())
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 4)
                        .background(EleshTheme.neon.opacity(0.09))
                        .foregroundStyle(EleshTheme.neon)
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                        .overlay(RoundedRectangle(cornerRadius: 5).stroke(EleshTheme.neon.opacity(0.28)))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 2)
    }
}
