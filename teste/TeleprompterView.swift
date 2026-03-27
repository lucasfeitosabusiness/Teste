import SwiftUI

// MARK: - Hub principal
struct TeleprompterView: View {
    @EnvironmentObject var settings: SettingsModel
    @StateObject private var speechRecognizer = SpeechRecognizer()

    @State private var scrollOffset: CGFloat = 0
    @State private var showControls = false   // clique revela os ícones
    @State private var showMenu = false
    @State private var showEditor = false
    @State private var isPlaying = false
    @State private var autoScrollTimer: Timer?

    // Quebra o texto em grupos de 4 palavras por linha
    var formattedText: String {
        guard !settings.scriptText.isEmpty else { return "Cole seu\ntexto aqui..." }
        let words = settings.scriptText
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
        var lines: [String] = []
        var i = 0
        while i < words.count {
            lines.append(words[i..<min(i + 4, words.count)].joined(separator: " "))
            i += 4
        }
        return lines.joined(separator: "\n")
    }

    var body: some View {
        ZStack {
            // ── Texto rolante (sempre visível) ────────────────
            GeometryReader { geo in
                Text(formattedText)
                    .font(.custom("SFMono-Regular", size: CGFloat(settings.fontSize))
                            .weight(.medium))
                    .foregroundColor(settings.textColor)
                    .lineSpacing(CGFloat(settings.lineSpacing))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)  // cresce verticalmente
                    .frame(width: geo.size.width - 20, alignment: .center)
                    .padding(.horizontal, 10)
                    .offset(x: 0, y: 10 - scrollOffset)           // 10pt de padding topo
            }
            .clipped()

            // ── Estado: controles ocultos — tap abre ─────────
            if !showControls {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                            showControls = true
                        }
                    }
            }

            // ── Estado: controles visíveis — overlay fecha ao tocar fora
            if showControls {
                Color.black.opacity(0.55)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                            showControls = false
                        }
                    }
            }

            if showControls {
                HStack(spacing: 18) {

                    // Play / Pause
                    IconButton(
                        systemName: isPlaying ? "pause.fill" : "play.fill",
                        color: isPlaying ? .white : .white.opacity(0.85)
                    ) {
                        isPlaying ? pauseTeleprompter() : playTeleprompter()
                    }

                    // Mic — mute / unmute
                    IconButton(
                        systemName: speechRecognizer.isRunning ? "mic.fill" : "mic.slash.fill",
                        color: speechRecognizer.isRunning ? .green : .white.opacity(0.55)
                    ) {
                        toggleMic()
                    }

                    // Menu
                    IconButton(systemName: "line.3.horizontal", color: .white.opacity(0.8)) {
                        showMenu.toggle()
                    }
                    .popover(isPresented: $showMenu, arrowEdge: .bottom) {
                        MenuPopover(showEditor: $showEditor, showMenu: $showMenu)
                            .environmentObject(settings)
                    }

                    // Return
                    IconButton(systemName: "arrow.counterclockwise", color: .white.opacity(0.65)) {
                        withAnimation { scrollOffset = 0 }
                        pauseTeleprompter()
                    }
                }
                .transition(.opacity.combined(with: .scale(scale: 0.85)))
            }
        }
        .sheet(isPresented: $showEditor) {
            ScriptEditorSheet(isPresented: $showEditor)
                .environmentObject(settings)
        }
        .onChange(of: speechRecognizer.detectedSpeech) { _ in
            if speechRecognizer.detectedSpeech && isPlaying {
                advanceScroll()
            }
        }
        .onDisappear {
            stopAutoScroll()
            speechRecognizer.stop()
        }
    }

    // MARK: – Playback
    private func playTeleprompter() {
        isPlaying = true
        startAutoScroll()
    }

    private func pauseTeleprompter() {
        isPlaying = false
        stopAutoScroll()
    }

    private func toggleMic() {
        if speechRecognizer.isRunning {
            speechRecognizer.stop()
        } else {
            speechRecognizer.start(sensitivity: settings.micSensitivity)
        }
    }

    // MARK: – Scroll
    private func startAutoScroll() {
        stopAutoScroll()
        autoScrollTimer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { _ in
            if isPlaying && speechRecognizer.detectedSpeech {
                scrollOffset += CGFloat(settings.scrollSpeed) * 0.3
            }
        }
    }

    private func stopAutoScroll() {
        autoScrollTimer?.invalidate()
        autoScrollTimer = nil
    }

    private func advanceScroll() {
        withAnimation(.linear(duration: 0.25)) {
            scrollOffset += CGFloat(settings.scrollSpeed) * 0.6
        }
    }
}

// MARK: - Botão de ícone reutilizável
struct IconButton: View {
    let systemName: String
    let color: Color
    let action: () -> Void

    @State private var hovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 17, weight: .regular))
                .foregroundColor(color)
                .scaleEffect(hovered ? 1.18 : 1.0)
                .animation(.easeOut(duration: 0.12), value: hovered)
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
    }
}

// MARK: - Menu popup
struct MenuPopover: View {
    @EnvironmentObject var settings: SettingsModel
    @Binding var showEditor: Bool
    @Binding var showMenu: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {

            Text("Configurações")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundColor(.secondary)
                .padding(.horizontal, 14)
                .padding(.top, 12)
                .padding(.bottom, 8)

            Divider()

            // Scroll Speed
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Scroll Speed")
                        .font(.system(size: 12, design: .monospaced))
                    Spacer()
                    Text(String(format: "%.1f", settings.scrollSpeed))
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(.secondary)
                }
                Slider(value: $settings.scrollSpeed, in: 0.1...3.0, step: 0.1)
                    .controlSize(.small)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)

            Divider()

            // Line Spacing
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Line Spacing")
                        .font(.system(size: 12, design: .monospaced))
                    Spacer()
                    Text(String(format: "%.0fpx", settings.lineSpacing))
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(.secondary)
                }
                Slider(value: $settings.lineSpacing, in: 0...32, step: 1)
                    .controlSize(.small)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)

            Divider()

            // Editar script
            Button {
                showMenu = false
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    NSApp.activate(ignoringOtherApps: true)
                    showEditor = true
                }
            } label: {
                Label("Editar Script", systemImage: "pencil")
                    .font(.system(size: 12, design: .monospaced))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
        }
        .frame(width: 220)
        .background(Color(NSColor.windowBackgroundColor))
    }
}

// MARK: - Editor de script (sheet)
struct ScriptEditorSheet: View {
    @EnvironmentObject var settings: SettingsModel
    @Binding var isPresented: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Script")
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                Spacer()
                Button("Pronto") { isPresented = false }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            Divider()

            TextEditor(text: $settings.scriptText)
                .font(.system(size: 14, design: .monospaced))
                .padding(12)
        }
        .frame(width: 460, height: 320)
    }
}
