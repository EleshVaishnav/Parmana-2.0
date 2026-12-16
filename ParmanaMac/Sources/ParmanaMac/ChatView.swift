import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct ChatView: View {
    @Bindable var client: HarnessClient
    @State private var draft = ""
    @State private var attachedImagePath: String?

    var body: some View {
        VStack(spacing: 0) {
            if let error = client.connectionError {
                HStack(spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.yellow)
                    Text(error)
                        .font(.caption)
                        .lineLimit(2)
                    Spacer()
                    Button("Locate Folder…") {
                        client.chooseRepoFolder()
                    }
                    Button("Retry") {
                        client.restart()
                    }
                }
                .padding(10)
                .background(Color.red.opacity(0.12))
                Divider()
            }

            ScrollViewReader { proxy in
                ScrollView {
                    if client.messages.isEmpty {
                        emptyState
                    } else {
                        LazyVStack(alignment: .leading, spacing: 14) {
                            ForEach(client.messages) { msg in
                                MessageBubble(message: msg)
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

            Divider()
            composerBar
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Spacer(minLength: 70)
            Image(systemName: "cpu")
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(Color.accentColor)
            Text("Parmana 2.0 — AI Harness")
                .font(.title2.bold())
            Text("27 providers · Hybrid ChromaDB memory · Sandboxed Python, Math & Web Search")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            HStack(spacing: 10) {
                quickPrompt("Solve x^2 - 5x + 6 = 0")
                quickPrompt("Search latest AI news today")
                quickPrompt("Run Python to compute first 10 primes")
            }
            .padding(.top, 8)
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding(32)
    }

    private func quickPrompt(_ text: String) -> some View {
        Button {
            client.sendMessage(text)
        } label: {
            Text(text)
                .font(.caption)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color(nsColor: .controlBackgroundColor))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.secondary.opacity(0.25)))
        }
        .buttonStyle(.plain)
    }

    private var composerBar: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let img = attachedImagePath {
                HStack(spacing: 6) {
                    Image(systemName: "photo")
                        .foregroundStyle(Color.accentColor)
                    Text((img as NSString).lastPathComponent)
                        .font(.caption)
                        .lineLimit(1)
                    Button {
                        attachedImagePath = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Color.accentColor.opacity(0.1))
                .clipShape(Capsule())
            }

            HStack(alignment: .bottom, spacing: 10) {
                Button {
                    pickImage()
                } label: {
                    Image(systemName: "photo.badge.plus")
                        .font(.title3)
                }
                .buttonStyle(.borderless)
                .help("Attach image for Vision / OCR")

                TextField("Ask Parmana anything…", text: $draft, axis: .vertical)
                    .textFieldStyle(.plain)
                    .lineLimit(1...6)
                    .padding(8)
                    .background(Color(nsColor: .controlBackgroundColor))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.secondary.opacity(0.25)))
                    .onSubmit {
                        submit()
                    }

                Button {
                    submit()
                } label: {
                    if client.isGenerating {
                        ProgressView()
                            .controlSize(.small)
                            .frame(width: 28, height: 28)
                    } else {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 26))
                    }
                }
                .buttonStyle(.borderless)
                .disabled((draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && attachedImagePath == nil) || client.isGenerating || client.isConnecting)
            }
        }
        .padding(14)
        .background(.bar)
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
}

struct MessageBubble: View {
    let message: ChatMessage

    var body: some View {
        HStack {
            if message.role == .user { Spacer(minLength: 80) }

            VStack(alignment: .leading, spacing: 6) {
                if let img = message.imagePath {
                    Label((img as NSString).lastPathComponent, systemImage: "photo")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if message.text.isEmpty && message.isStreaming {
                    HStack(spacing: 6) {
                        ProgressView().controlSize(.small)
                        Text("Thinking…")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Text(message.text)
                        .textSelection(.enabled)
                        .font(.body)
                }

                if !message.toolCalls.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(message.toolCalls, id: \.self) { tool in
                            Label(tool, systemImage: "gearshape.2")
                                .font(.caption2.monospaced())
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.orange.opacity(0.15))
                                .foregroundStyle(.orange)
                                .clipShape(RoundedRectangle(cornerRadius: 4))
                        }
                    }
                }

                if message.role == .assistant && !message.isStreaming, let prov = message.provider {
                    HStack(spacing: 8) {
                        Text("\(prov)/\(message.model ?? "")")
                        if let ms = message.latencyMs {
                            Text("· \(Int(ms)) ms")
                        }
                        if let inT = message.inputTokens, let outT = message.outputTokens, (inT + outT) > 0 {
                            Text("· \(inT + outT) tok")
                        }
                    }
                    .font(.caption2.monospaced())
                    .foregroundStyle(.secondary)
                }
            }
            .padding(12)
            .background(bubbleBackground)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(message.role == .error ? Color.red.opacity(0.4) : Color.secondary.opacity(0.15))
            )

            if message.role != .user { Spacer(minLength: 60) }
        }
    }

    private var bubbleBackground: Color {
        switch message.role {
        case .user:
            return Color.accentColor.opacity(0.14)
        case .assistant:
            return Color(nsColor: .controlBackgroundColor)
        case .error:
            return Color.red.opacity(0.10)
        }
    }
}
