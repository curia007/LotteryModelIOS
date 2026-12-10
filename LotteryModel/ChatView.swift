import SwiftUI

struct ChatView: View {
    private struct Message: Identifiable {
        let id = UUID()
        let isUser: Bool
        let text: String
        var tickets: [String] = []
        var frequencies: [FrequencyRow] = []
    }

    private enum Draw: String, CaseIterable, Identifiable {
        case day = "Day"
        case night = "Night"

        var id: String { rawValue }
    }

    @AppStorage("chatbotAddress") private var address = ""
    @State private var messages: [Message] = []
    @State private var conversation = ChatState()
    @State private var input = ""
    @State private var draw = Draw.night
    @State private var isSending = false
    @State private var showServer = false
    @State private var failedPrompt: String?
    @State private var errorMessage: String?
    @FocusState private var composerFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                transcript
                Divider()
                composer
            }
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("Idaho Pick 3")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("New chat", systemImage: "square.and.pencil", action: reset)
                        .labelStyle(.iconOnly)
                        .disabled(messages.isEmpty || isSending)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Server settings", systemImage: "gearshape") {
                        showServer = true
                    }
                    .labelStyle(.iconOnly)
                    .disabled(isSending)
                }
            }
            .sheet(isPresented: $showServer) {
                ServerSettings(address: address) { newAddress in
                    if newAddress != address {
                        reset()
                        address = newAddress
                    }
                }
            }
        }
    }

    private var transcript: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 16) {
                    if messages.isEmpty { welcome }
                    ForEach(messages) { message in
                        bubble(message)
                    }
                    if isSending {
                        ProgressView("Waiting for the Mac…")
                            .padding(.vertical, 6)
                    }
                    if let errorMessage {
                        VStack(alignment: .leading, spacing: 8) {
                            Label(errorMessage, systemImage: "exclamationmark.circle")
                                .foregroundStyle(.secondary)
                            if let failedPrompt {
                                Button("Retry") { send(failedPrompt, appendUserMessage: false) }
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.background, in: RoundedRectangle(cornerRadius: 16))
                    }
                    Color.clear.frame(height: 1).id("end")
                }
                .padding(16)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: messages.count) { _, _ in proxy.scrollTo("end", anchor: .bottom) }
            .onChange(of: isSending) { _, _ in proxy.scrollTo("end", anchor: .bottom) }
        }
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 7) {
                Text("Lottery model")
                    .font(.largeTitle.bold())
                    .accessibilityAddTraits(.isHeader)
                Text("Generate model-ranked Exact tickets or explore your draw history.")
                    .foregroundStyle(.secondary)
            }
            if address.isEmpty {
                Button("Connect to your Mac", systemImage: "link") { showServer = true }
                    .buttonStyle(.borderedProminent)
            }
            Picker("Draw", selection: $draw) {
                ForEach(Draw.allCases) { value in
                    Text(value.rawValue).tag(value)
                }
            }
            .pickerStyle(.segmented)
            VStack(alignment: .leading, spacing: 8) {
                shortcut("Generate 5 model tickets", icon: "number",
                         prompt: "Give me five model Exact tickets for \(draw.rawValue)")
                shortcut("Analyze the last 100 draws", icon: "chart.bar",
                         prompt: "Analyze the last 100 \(draw.rawValue) draws")
                shortcut("Show the latest result", icon: "clock",
                         prompt: "Show the latest \(draw.rawValue) result")
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background, in: RoundedRectangle(cornerRadius: 20))
    }

    private func shortcut(_ title: String, icon: String, prompt: String) -> some View {
        Button {
            send(prompt)
        } label: {
            Label(title, systemImage: icon)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.bordered)
    }

    private var composer: some View {
        HStack(alignment: .bottom, spacing: 10) {
            TextField("Ask about Idaho Pick 3", text: $input, axis: .vertical)
                .lineLimit(1...4)
                .padding(10)
                .background(Color(uiColor: .secondarySystemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: 12))
                .focused($composerFocused)
            Button {
                send(input)
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 32))
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Send message")
            .disabled(isSending || input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color(uiColor: .systemBackground))
    }

    private func bubble(_ message: Message) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(message.isUser ? "You" : "Pick 3 Chat")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(message.text)
                .textSelection(.enabled)
            if !message.tickets.isEmpty {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 62), alignment: .leading)], spacing: 8) {
                    ForEach(Array(message.tickets.enumerated()), id: \.offset) { item in
                        Text(item.element)
                            .font(.body.monospacedDigit().weight(.semibold))
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(Color.accentColor.opacity(0.12), in: Capsule())
                            .textSelection(.enabled)
                    }
                }
            }
            if !message.frequencies.isEmpty {
                Grid(alignment: .trailing, horizontalSpacing: 18, verticalSpacing: 6) {
                    GridRow {
                        Text("Digit")
                        Text("Pos. 1")
                        Text("Pos. 2")
                        Text("Pos. 3")
                    }
                    .fontWeight(.semibold)
                    Divider()
                    ForEach(message.frequencies) { row in
                        GridRow {
                            Text(row.digit)
                            Text(row.first.formatted())
                            Text(row.second.formatted())
                            Text(row.third.formatted())
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Digit \(row.digit). Position one \(row.first), position two \(row.second), position three \(row.third).")
                    }
                }
                .font(.callout.monospacedDigit())
            }
        }
        .padding(14)
        .background {
            RoundedRectangle(cornerRadius: 16)
                .fill(message.isUser ? Color.accentColor.opacity(0.12) : Color(uiColor: .secondarySystemGroupedBackground))
        }
        .frame(maxWidth: .infinity, alignment: message.isUser ? .trailing : .leading)
    }

    private func send(_ prompt: String, appendUserMessage: Bool = true) {
        let message = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty, !isSending else { return }
        guard !address.isEmpty else {
            showServer = true
            return
        }
        guard message.count <= 2000 else {
            errorMessage = "Keep your message to 2,000 characters or fewer."
            failedPrompt = nil
            return
        }
        let server = address
        let previous = conversation
        if appendUserMessage {
            messages.append(Message(isUser: true, text: message))
            if message == input.trimmingCharacters(in: .whitespacesAndNewlines) { input = "" }
        }
        composerFocused = false
        errorMessage = nil
        failedPrompt = nil
        isSending = true
        Task { @MainActor in
            defer { isSending = false }
            do {
                let reply = try await ChatAPI().send(message, to: server, state: previous)
                conversation = reply.state
                messages.append(Message(isUser: false, text: reply.text,
                                        tickets: reply.tickets ?? [], frequencies: reply.table ?? []))
            } catch {
                errorMessage = error.localizedDescription
                failedPrompt = message
            }
        }
    }

    private func reset() {
        messages = []
        conversation = ChatState()
        input = ""
        errorMessage = nil
        failedPrompt = nil
    }
}

private struct ServerSettings: View {
    @Environment(\.dismiss) private var dismiss
    @State var address: String
    let onSave: (String) -> Void
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("http://192.168.1.42:8765", text: $address)
                        .textContentType(.URL)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    Text("Chatbot address")
                } footer: {
                    Text("Enter the Pick 3 chatbot address printed on your Mac. Use the same Wi‑Fi network and allow Local Network access when prompted.")
                }
                if let errorMessage {
                    Text(errorMessage).foregroundStyle(.red)
                }
            }
            .navigationTitle("Server settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        do {
                            let url = try ChatAPI.serverURL(address)
                            onSave(url.absoluteString)
                            dismiss()
                        } catch {
                            errorMessage = error.localizedDescription
                        }
                    }
                }
            }
        }
    }
}
