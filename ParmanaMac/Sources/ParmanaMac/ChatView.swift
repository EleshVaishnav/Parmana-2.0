import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct ChatView: View {
    @Bindable var client: HarnessClient
    @State private var draft = ""
    @State private var attachedImagePath: String?
    @State private var isDropTargeted = false

    var body: some View {
        ZStack {
            CyberGridBackground()

            VStack(spacing: 0) {
                topStatusBar
                Divider().overlay(EleshTheme.border)

                if let error = client.connectionError {
                    HStack(spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(EleshTheme.danger)
                        Text(error)
                            .font(.caption.monospaced())
                            .foregroundStyle(EleshTheme.text)
                            .lineLimit(2)
                        Spacer()
                        Button("Locate Folder…") { client.chooseRepoFolder() }
                        Button("Retry") { client.restart() }
                    }
                    .padding(10)
                    .background(EleshTheme.danger.opacity(0.14))
                    Divider().overlay(EleshTheme.border)
                }

                ScrollViewReader { proxy in
                    ScrollView {
                        if client.messages.isEmpty {
                            emptyState
                        } else {
                            LazyVStack(alignment: .leading, spacing: 14) {
                                ForEach(client.messages) { msg in
                                    MessageBubble(
                                        message: msg,
                                        isLastAssistant: msg.id == client.messages.last(where: { $0.role == .assistant })?.id,
                                        onRegenerate: { client.regenerateLast() },
                                        onRunCode: { code in
                                            client.runSkill("run_python", args: ["code": code])
                                        }
                                    )
                                    .id(msg.id)
                                }
                            }
                            .padding(20)
                        }
                    }
                    .onChange(of: client.messages.last?.text) { _, _ in
                        if let lastId = client.messages.last?.id {
                            withAnimation(.easeOut(duration: 0.15)) {
                                proxy.scrollTo(lastId, anchor: .bottom)
                            }
                        }
                    }
                    .onChange(of: client.messages.count) { _, _ in
                        if let lastId = client.messages.last?.id {
                            proxy.scrollTo(lastId, anchor: .bottom)
                        }
                    }
                }

                Divider().overlay(EleshTheme.border)
                composerBar
            }
        }
        .overlay {
            if isDropTargeted {
                RoundedRectangle(cornerRadius: 12)
                    .stroke(EleshTheme.neon, style: StrokeStyle(lineWidth: 2, dash: [8]))
                    .background(EleshTheme.neon.opacity(0.06))
                    .overlay {
                        VStack(spacing: 8) {
                            Image(systemName: "photo.badge.plus")
                                .font(.largeTitle)
                                .foregroundStyle(EleshTheme.neon)
                            Text("Drop image to attach for Vision / OCR")
                                .font(.headline.monospaced())
                                .foregroundStyle(EleshTheme.neon)
                        }
                    }
                    .padding(12)
            }
        }
        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
            handleImageDrop(providers)
        }
    }

    private var topStatusBar: some View {
        HStack(spacing: 10) {
            Text("v2.0 // AI HARNESS")
                .font(.caption2.monospaced().bold())
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(EleshTheme.neon.opacity(0.12))
                .foregroundStyle(EleshTheme.neon)
                .clipShape(RoundedRectangle(cornerRadius: 4))
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(EleshTheme.neon.opacity(0.4)))

            Text("\(client.status.provider) · \(client.status.model.isEmpty ? "ready" : client.status.model)")
                .font(.caption.monospaced())
                .foregroundStyle(EleshTheme.muted)
                .lineLimit(1)

            Spacer()

            Button {
                client.showCommandPalette = true
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "command")
                    Text("Palette ⌘K")
                }
                .font(.caption.monospaced())
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(EleshTheme.bg2)
                .foregroundStyle(EleshTheme.text)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(EleshTheme.border))
            }
            .buttonStyle(.plain)

            Button {
                client.showInspector.toggle()
            } label: {
                Image(systemName: "sidebar.right")
                    .font(.subheadline)
                    .foregroundStyle(client.showInspector ? EleshTheme.neon : EleshTheme.muted)
                    .padding(5)
                    .background(EleshTheme.bg2)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(client.showInspector ? EleshTheme.neon.opacity(0.5) : EleshTheme.border))
            }
            .buttonStyle(.plain)
            .help("Toggle Harness Inspector (⌘I)")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(EleshTheme.bg2.opacity(0.92))
    }

    private var emptyState: some View {
        VStack(spacing: 18) {
            Spacer(minLength: 42)

            VStack(spacing: 8) {
                Text("v2.0.0 — HAR BAR NAYA")
                    .font(.caption.monospaced().bold())
                    .tracking(2.2)
                    .foregroundStyle(EleshTheme.neon)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .overlay(RoundedRectangle(cornerRadius: 4).stroke(EleshTheme.neon.opacity(0.6)))

                Text("PARMANA 2.0")
                    .font(.system(size: 40, weight: .heavy, design: .monospaced))
                    .foregroundStyle(EleshTheme.text)

                Text("Engineered by Elesh Vaishnav · 27 Providers · Hybrid ChromaDB Memory · Sandbox Tools")
                    .font(.caption.monospaced())
                    .foregroundStyle(EleshTheme.muted)
                    .multilineTextAlignment(.center)
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                StarterCard(
                    tag: "01 // MATH + UNITS",
                    title: "Solve & Convert",
                    prompt: "Solve x^2 - 5x + 6 = 0 and convert 42 km to miles",
                    accent: EleshTheme.neon
                ) { client.sendMessage($0) }

                StarterCard(
                    tag: "02 // SANDBOX",
                    title: "Run Isolated Python",
                    prompt: "Use run_python to compute the first 12 Fibonacci primes",
                    accent: EleshTheme.blue
                ) { client.sendMessage($0) }

                StarterCard(
                    tag: "03 // LIVE SEARCH",
                    title: "Web Intelligence",
                    prompt: "Search the web for latest open-weight AI harness news",
                    accent: EleshTheme.purple
                ) { client.sendMessage($0) }

                StarterCard(
                    tag: "04 // ARCHITECTURE",
                    title: "About Parmana 2.0",
                    prompt: "Explain how Parmana 2.0 works as a provider-agnostic AI Harness",
                    accent: EleshTheme.neonDim
                ) { client.sendMessage($0) }
            }
            .frame(maxWidth: 660)
            .padding(.top, 8)

            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding(28)
    }

    private var composerBar: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let img = attachedImagePath {
                HStack(spacing: 8) {
                    if let nsImg = NSImage(contentsOfFile: img) {
                        Image(nsImage: nsImg)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 28, height: 28)
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                    }
                    Text((img as NSString).lastPathComponent)
                        .font(.caption.monospaced())
                        .foregroundStyle(EleshTheme.neon)
                        .lineLimit(1)
                    Button {
                        attachedImagePath = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(EleshTheme.muted)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(EleshTheme.bg3)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(EleshTheme.neon.opacity(0.4)))
            }

            HStack(alignment: .bottom, spacing: 10) {
                Button {
                    pickImage()
                } label: {
                    Image(systemName: "photo.badge.plus")
                        .font(.title3)
                        .foregroundStyle(EleshTheme.neon)
                }
                .buttonStyle(.borderless)
                .help("Attach image for Vision / OCR (or drag & drop)")

                HStack(spacing: 8) {
                    Text("▸")
                        .font(.body.monospaced().bold())
                        .foregroundStyle(EleshTheme.neon)
                    TextField("Ask Parmana anything… (Return to send, ⌘K for commands)", text: $draft, axis: .vertical)
                        .textFieldStyle(.plain)
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(EleshTheme.text)
                        .lineLimit(1...6)
                        .onSubmit {
                            submit()
                        }
                }
                .padding(10)
                .background(EleshTheme.bg2)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(EleshTheme.border))

                Button {
                    submit()
                } label: {
                    if client.isGenerating {
                        ProgressView()
                            .controlSize(.small)
                            .tint(EleshTheme.neon)
                            .frame(width: 30, height: 30)
                    } else {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 28))
                            .foregroundStyle(canSend ? EleshTheme.neon : EleshTheme.muted)
                    }
                }
                .buttonStyle(.borderless)
                .disabled(!canSend || client.isGenerating || client.isConnecting)
            }
        }
        .padding(14)
        .background(EleshTheme.bg2.opacity(0.95))
    }

    private var canSend: Bool {
        !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || attachedImagePath != nil
    }

    private func submit() {
        let text = draft
        let img = attachedImagePath
        guard (!text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || img != nil), !client.isGenerating else { return }
        draft = ""
        attachedImagePath = nil
        client.sendMessage(text, imagePath: img)
    }

    private func pickImage() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.png, .jpeg, .webP, .gif]
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            attachedImagePath = url.path
        }
    }

    private func handleImageDrop(_ providers: [NSItemProvider]) -> Bool {
        guard let provider = providers.first(where: { $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) }) else {
            return false
        }
        provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
            guard let data = item as? Data,
                  let url = URL(dataRepresentation: data, relativeTo: nil) else { return }
            let ext = url.pathExtension.lowercased()
            if ["png", "jpg", "jpeg", "webp", "gif"].contains(ext) {
                Task { @MainActor in
                    self.attachedImagePath = url.path
                }
            }
        }
        return true
    }
}

private struct StarterCard: View {
    let tag: String
    let title: String
    let prompt: String
    let accent: Color
    let onTap: (String) -> Void

    @State private var hovered = false

    var body: some View {
        Button {
            onTap(prompt)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Text(tag)
                    .font(.caption2.monospaced().bold())
                    .foregroundStyle(accent)
                Text(title)
                    .font(.headline.monospaced())
                    .foregroundStyle(EleshTheme.text)
                Text(prompt)
                    .font(.caption)
                    .foregroundStyle(EleshTheme.muted)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .eleshCard(hovered: hovered, accent: accent)
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
    }
}

struct MessageBubble: View {
    let message: ChatMessage
    let isLastAssistant: Bool
    let onRegenerate: () -> Void
    let onRunCode: (String) -> Void

    @State private var hovered = false
    @State private var copied = false

    var body: some View {
        HStack {
            if message.role == .user { Spacer(minLength: 90) }

            VStack(alignment: .leading, spacing: 8) {
                if let img = message.imagePath {
                    HStack(spacing: 6) {
                        Image(systemName: "photo")
                            .foregroundStyle(EleshTheme.neon)
                        Text((img as NSString).lastPathComponent)
                            .font(.caption.monospaced())
                            .foregroundStyle(EleshTheme.muted)
                    }
                }

                if message.text.isEmpty && message.isStreaming {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small).tint(EleshTheme.neon)
                        Text("Routing via harness…")
                            .font(.caption.monospaced())
                            .foregroundStyle(EleshTheme.neon)
                    }
                } else {
                    RichMessageContent(text: message.text, onRunCode: onRunCode)
                }

                if !message.toolCalls.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(message.toolCalls, id: \.self) { tool in
                            Label(tool, systemImage: "gearshape.2")
                                .font(.caption2.monospaced().bold())
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(EleshTheme.blue.opacity(0.16))
                                .foregroundStyle(EleshTheme.blue)
                                .clipShape(RoundedRectangle(cornerRadius: 4))
                        }
                    }
                }

                if message.role == .assistant && !message.isStreaming {
                    HStack(spacing: 10) {
                        if let prov = message.provider {
                            Text("\(prov)/\(message.model ?? "")")
                                .foregroundStyle(EleshTheme.neonDim)
                        }
                        if let ms = message.latencyMs {
                            Text("· \(Int(ms))ms")
                                .foregroundStyle(EleshTheme.muted)
                        }
                        if let inT = message.inputTokens, let outT = message.outputTokens, (inT + outT) > 0 {
                            Text("· \(inT + outT) tok")
                                .foregroundStyle(EleshTheme.muted)
                        }
                        Spacer()

                        if hovered || copied {
                            Button {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(message.text, forType: .string)
                                copied = true
                                Task { @MainActor in
                                    try? await Task.sleep(for: .seconds(1.5))
                                    copied = false
                                }
                            } label: {
                                Label(copied ? "Copied" : "Copy", systemImage: copied ? "checkmark" : "doc.on.doc")
                                    .font(.caption2.monospaced())
                                    .foregroundStyle(copied ? EleshTheme.neon : EleshTheme.muted)
                            }
                            .buttonStyle(.plain)

                            if isLastAssistant {
                                Button {
                                    onRegenerate()
                                } label: {
                                    Label("Retry", systemImage: "arrow.clockwise")
                                        .font(.caption2.monospaced())
                                        .foregroundStyle(EleshTheme.muted)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .font(.caption2.monospaced())
                }
            }
            .padding(14)
            .background(bubbleBackground)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(borderColor, lineWidth: 1)
            )
            .onHover { hovered = $0 }

            if message.role != .user { Spacer(minLength: 48) }
        }
    }

    private var bubbleBackground: Color {
        switch message.role {
        case .user:
            return EleshTheme.bg3
        case .assistant:
            return EleshTheme.bg2
        case .error:
            return EleshTheme.danger.opacity(0.12)
        }
    }

    private var borderColor: Color {
        switch message.role {
        case .user:
            return EleshTheme.neon.opacity(0.35)
        case .assistant:
            return hovered ? EleshTheme.neon.opacity(0.45) : EleshTheme.border
        case .error:
            return EleshTheme.danger.opacity(0.55)
        }
    }
}

private struct RichMessageContent: View {
    let text: String
    let onRunCode: (String) -> Void

    private enum Segment: Identifiable {
        case prose(UUID, String)
        case code(UUID, String, String)

        var id: UUID {
            switch self {
            case .prose(let id, _), .code(let id, _, _): return id
            }
        }
    }

    private var segments: [Segment] {
        var result: [Segment] = []
        let lines = text.components(separatedBy: "\n")
        var inCode = false
        var lang = ""
        var buf: [String] = []

        func flushProse() {
            let s = buf.joined(separator: "\n").trimmingCharacters(in: .newlines)
            if !s.isEmpty { result.append(.prose(UUID(), s)) }
            buf.removeAll()
        }

        for line in lines {
            if line.hasPrefix("```") {
                if !inCode {
                    flushProse()
                    inCode = true
                    lang = String(line.dropFirst(3)).trimmingCharacters(in: .whitespaces)
                } else {
                    result.append(.code(UUID(), lang, buf.joined(separator: "\n")))
                    buf.removeAll()
                    inCode = false
                    lang = ""
                }
            } else {
                buf.append(line)
            }
        }
        if !buf.isEmpty {
            if inCode {
                result.append(.code(UUID(), lang, buf.joined(separator: "\n")))
            } else {
                flushProse()
            }
        }
        return result
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(segments) { seg in
                switch seg {
                case .prose(_, let content):
                    Text(content)
                        .textSelection(.enabled)
                        .foregroundStyle(EleshTheme.text)
                        .font(.body)
                case .code(_, let lang, let code):
                    CodeBlockCard(lang: lang, code: code, onRunCode: onRunCode)
                }
            }
        }
    }
}

private struct CodeBlockCard: View {
    let lang: String
    let code: String
    let onRunCode: (String) -> Void
    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(lang.isEmpty ? "code" : lang)
                    .font(.caption2.monospaced().bold())
                    .foregroundStyle(EleshTheme.neon)
                Spacer()
                if lang.lowercased().contains("py") || lang.isEmpty {
                    Button {
                        onRunCode(code)
                    } label: {
                        Label("Run", systemImage: "play.fill")
                            .font(.caption2.monospaced())
                            .foregroundStyle(EleshTheme.blue)
                    }
                    .buttonStyle(.plain)
                }
                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(code, forType: .string)
                    copied = true
                    Task { @MainActor in
                        try? await Task.sleep(for: .seconds(1.5))
                        copied = false
                    }
                } label: {
                    Label(copied ? "Copied" : "Copy", systemImage: copied ? "checkmark" : "doc.on.doc")
                        .font(.caption2.monospaced())
                        .foregroundStyle(copied ? EleshTheme.neon : EleshTheme.muted)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(EleshTheme.bg3)

            ScrollView(.horizontal, showsIndicators: false) {
                Text(code)
                    .font(.caption.monospaced())
                    .foregroundStyle(EleshTheme.text)
                    .textSelection(.enabled)
                    .padding(10)
            }
            .background(EleshTheme.bg)
        }
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(EleshTheme.border))
    }
}
