//
//  AIPanel.swift
//  PY-Surf
//
//  Panel AI di samping (1.4): Gemini, ChatGPT, Claude, Perplexity, Copilot, atau
//  NotebookLM dibuka di panel kanan dengan akun Anda sendiri (gratis, tanpa kunci API;
//  langganan yang sudah ada tetap berlaku). PY-Surf hanya membuka situsnya.
//
//  "Kirim ke AI" menyiapkan teks halaman (atau teks yang dipilih) + judul, alamat,
//  DOI, dan perintah siap pakai, menyalinnya ke clipboard, lalu menaruh kursor di
//  kotak chat AI dan menempelkannya. Pengguna tinggal menekan Enter.
//
//  Hemat RAM: halaman AI baru dimuat saat panel pertama kali dibuka, dan dilepas
//  dari memori bila panel tertutup lebih dari 10 menit.
//

import AppKit
import Observation
import SwiftUI
import WebKit

enum AIProvider: String, CaseIterable, Identifiable {
    case gemini, chatgpt, claude, perplexity, copilot, notebooklm

    var id: String { rawValue }

    var name: String {
        switch self {
        case .gemini: return "Gemini"
        case .chatgpt: return "ChatGPT"
        case .claude: return "Claude"
        case .perplexity: return "Perplexity"
        case .copilot: return "Copilot"
        case .notebooklm: return "NotebookLM"
        }
    }

    var url: URL {
        switch self {
        case .gemini: return URL(string: "https://gemini.google.com/app")!
        case .chatgpt: return URL(string: "https://chatgpt.com/")!
        case .claude: return URL(string: "https://claude.ai/new")!
        case .perplexity: return URL(string: "https://www.perplexity.ai/")!
        case .copilot: return URL(string: "https://copilot.microsoft.com/")!
        case .notebooklm: return URL(string: "https://notebooklm.google.com/")!
        }
    }

    var symbol: String {
        switch self {
        case .gemini: return "sparkles"
        case .chatgpt: return "bubble.left.and.bubble.right"
        case .claude: return "asterisk"
        case .perplexity: return "magnifyingglass.circle"
        case .copilot: return "wand.and.stars"
        case .notebooklm: return "book.closed"
        }
    }
}

/// Perintah siap pakai untuk "Kirim ke AI".
enum AIPrompt: String, CaseIterable, Identifiable {
    case summarize, method, weaknesses, literature, keyTerms, translate, plain

    var id: String { rawValue }

    @MainActor var title: String {
        switch self {
        case .summarize: return tr("Ringkas artikel ini", "Summarize this article")
        case .method: return tr("Jelaskan metodenya", "Explain the method")
        case .weaknesses: return tr("Kelemahan & keterbatasan penelitian", "Weaknesses & limitations")
        case .literature: return tr("Poin untuk tinjauan pustaka", "Points for a literature review")
        case .keyTerms: return tr("Jelaskan istilah-istilah penting", "Explain the key terms")
        case .translate: return tr("Terjemahkan ke Bahasa Indonesia", "Translate into English")
        case .plain: return tr("Kirim teksnya saja", "Send the text only")
        }
    }

    @MainActor var instruction: String {
        switch self {
        case .summarize:
            return tr("Ringkas teks berikut dalam Bahasa Indonesia: tujuan, metode, temuan utama, dan kesimpulan, masing-masing dalam poin singkat.",
                      "Summarize the following text: aim, method, main findings, and conclusion, each in short bullet points.")
        case .method:
            return tr("Jelaskan metode penelitian dalam teks berikut secara runtut dan mudah dipahami: desain, data/sampel, alat/instrumen, langkah analisis, dan alasan pemilihannya.",
                      "Explain the research method in the following text clearly and in order: design, data/sample, tools/instruments, analysis steps, and why they were chosen.")
        case .weaknesses:
            return tr("Tinjau teks berikut secara kritis: apa kelemahan, keterbatasan, dan potensi bias penelitiannya, serta saran untuk penelitian lanjutan?",
                      "Review the following text critically: what are the study's weaknesses, limitations, and possible biases, and what further research would you suggest?")
        case .literature:
            return tr("Dari teks berikut, buat poin-poin yang bisa dipakai di tinjauan pustaka: kontribusi utama, posisi terhadap penelitian lain, dan celah penelitian (research gap). Sertakan sitasinya.",
                      "From the following text, write points I can use in a literature review: main contribution, how it relates to other work, and the research gap. Include the citation.")
        case .keyTerms:
            return tr("Daftar dan jelaskan istilah teknis penting dalam teks berikut dengan bahasa sederhana.",
                      "List and explain the important technical terms in the following text in plain language.")
        case .translate:
            return tr("Terjemahkan teks berikut ke Bahasa Indonesia yang baku dan alami, pertahankan istilah teknis bila perlu.",
                      "Translate the following text into natural English, keeping technical terms where needed.")
        case .plain:
            return ""
        }
    }
}

@MainActor
@Observable
final class AIPanelModel {
    var isVisible = false {
        didSet {
            if isVisible { ensureLoaded(); unloadTask?.cancel() } else { scheduleUnload() }
        }
    }
    var provider: AIProvider {
        didSet {
            UserDefaults.standard.set(provider.rawValue, forKey: Keys.provider)
            webView?.load(URLRequest(url: provider.url))
        }
    }
    var width: CGFloat {
        didSet { UserDefaults.standard.set(Double(width), forKey: Keys.width) }
    }
    /// Pesan singkat di bawah header panel (mis. "Teks ditempel. Tekan Enter.").
    var hint: String?
    private(set) var webView: WKWebView?

    @ObservationIgnored private var unloadTask: Task<Void, Never>?
    @ObservationIgnored private var delegate: AIPanelDelegate?

    private enum Keys {
        static let provider = "aiPanelProvider"
        static let width = "aiPanelWidth"
    }

    static let minWidth: CGFloat = 320
    static let maxWidth: CGFloat = 720

    init() {
        let defaults = UserDefaults.standard
        provider = AIProvider(rawValue: defaults.string(forKey: Keys.provider) ?? "") ?? .gemini
        let saved = defaults.double(forKey: Keys.width)
        width = saved > 0 ? min(max(CGFloat(saved), Self.minWidth), Self.maxWidth) : 420
    }

    private func ensureLoaded() {
        guard webView == nil else { return }
        let config = WKWebViewConfiguration()
        // Data situs yang sama dengan tab biasa: login Google/OpenAI/Anthropic tetap berlaku.
        config.websiteDataStore = .default()
        config.applicationNameForUserAgent = "Version/26.0 Safari/605.1.15"
        config.preferences.isElementFullscreenEnabled = true
        let view = WKWebView(frame: .zero, configuration: config)
        view.allowsBackForwardNavigationGestures = true
        view.allowsMagnification = true
        let delegate = AIPanelDelegate()
        view.uiDelegate = delegate
        view.navigationDelegate = delegate
        self.delegate = delegate
        view.load(URLRequest(url: provider.url))
        webView = view
    }

    /// Panel tertutup > 10 menit: halaman AI dilepas dari memori.
    private func scheduleUnload() {
        unloadTask?.cancel()
        unloadTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(600))
            guard let self, !Task.isCancelled, !self.isVisible else { return }
            self.webView = nil
            self.delegate = nil
        }
    }

    func reload() {
        webView?.load(URLRequest(url: provider.url))
    }

    // MARK: - Kirim ke AI

    func send(_ prompt: AIPrompt, from manager: TabManager) {
        guard let tab = manager.selectedTab, tab.displayURL != nil, !tab.isSuspended else {
            showHint(tr("Buka halaman artikel dulu.", "Open an article page first."))
            return
        }
        isVisible = true
        Task {
            let selection = await Self.selectedText(in: tab)
            var body = selection
            let usedSelection = !selection.isEmpty
            if body.isEmpty, let article = await Reader.extract(from: tab) {
                body = Self.plainText(fromHTML: article.contentHTML)
            }
            if body.isEmpty, !tab.isPDF {
                body = await Self.pageText(in: tab)
            }
            guard !body.isEmpty else {
                showHint(tab.isPDF
                         ? tr("Teks PDF tidak bisa diambil. Blok teksnya di PDF, salin (⌘C), lalu tempel di AI. Atau unggah PDF-nya langsung ke AI.",
                              "Couldn't read the PDF text. Select text in the PDF, copy (⌘C), and paste it into the AI, or upload the PDF to the AI.")
                         : tr("Teks halaman ini tidak bisa diambil.", "Couldn't read this page's text."))
                return
            }
            var truncated = false
            let limit = 30_000
            if body.count > limit {
                body = String(body.prefix(limit))
                truncated = true
            }

            var lines: [String] = []
            if !prompt.instruction.isEmpty { lines.append(prompt.instruction); lines.append("") }
            lines.append(tr("Judul", "Title") + ": " + tab.title)
            if let doi = tab.article?.doi, !doi.isEmpty { lines.append("DOI: https://doi.org/\(doi)") }
            if let url = tab.displayURL { lines.append(tr("Sumber", "Source") + ": " + url.absoluteString) }
            lines.append("")
            lines.append(usedSelection ? tr("Teks yang dipilih:", "Selected text:") : tr("Teks:", "Text:"))
            lines.append("\"\"\"")
            lines.append(body)
            lines.append("\"\"\"")
            if truncated {
                lines.append(tr("(Teks dipotong karena terlalu panjang.)", "(Text was cut because it was too long.)"))
            }
            let text = lines.joined(separator: "\n")

            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(text, forType: .string)
            await pasteIntoChat()
        }
    }

    /// Fokus ke kotak chat situs AI lalu tempel. Bila gagal, pengguna cukup menekan ⌘V.
    private func pasteIntoChat() async {
        ensureLoaded()
        guard let webView else { return }
        // Tunggu panel tampil & halaman AI selesai dimuat (maks. ±8 detik).
        for _ in 0..<40 where webView.window == nil || webView.isLoading {
            try? await Task.sleep(for: .milliseconds(200))
        }
        let focusScript = """
        const box = document.querySelector('rich-textarea [contenteditable="true"], #prompt-textarea, div.ProseMirror[contenteditable="true"], textarea, [contenteditable="true"]');
        if (!box) return false;
        box.focus();
        return true;
        """
        let focused = (try? await webView.callAsyncJavaScript(focusScript, arguments: [:], in: nil, contentWorld: .defaultClient)) as? Bool ?? false
        webView.window?.makeFirstResponder(webView)
        if focused {
            try? await Task.sleep(for: .milliseconds(150))
            NSApp.sendAction(#selector(NSText.paste(_:)), to: nil, from: nil)
            showHint(tr("Teks sudah ditempel di kotak chat. Periksa, lalu tekan Enter.", "The text is pasted into the chat box. Check it, then press Enter."))
        } else {
            showHint(tr("Teks sudah disalin. Klik kotak chat lalu tekan ⌘V.", "The text is copied. Click the chat box and press ⌘V."))
        }
    }

    private func showHint(_ text: String) {
        hint = text
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(8))
            if self?.hint == text { self?.hint = nil }
        }
    }

    // MARK: - Ambil teks

    private static func selectedText(in tab: BrowserTab) async -> String {
        let result = try? await tab.webView.callAsyncJavaScript("return String(window.getSelection() || '');",
                                                                arguments: [:], in: nil, contentWorld: .defaultClient)
        return ((result as? String) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func pageText(in tab: BrowserTab) async -> String {
        let result = try? await tab.webView.callAsyncJavaScript("return document.body ? document.body.innerText : '';",
                                                                arguments: [:], in: nil, contentWorld: .defaultClient)
        return ((result as? String) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func plainText(fromHTML html: String) -> String {
        guard let data = html.data(using: .utf8),
              let attributed = try? NSAttributedString(data: data, options: [
                  .documentType: NSAttributedString.DocumentType.html,
                  .characterEncoding: String.Encoding.utf8.rawValue,
              ], documentAttributes: nil) else { return "" }
        return attributed.string
            .replacingOccurrences(of: "\n{3,}", with: "\n\n", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

/// Tautan yang membuka jendela baru (mis. sumber jawaban, login Google) dibuka sebagai tab PY-Surf.
@MainActor
private final class AIPanelDelegate: NSObject, WKUIDelegate, WKNavigationDelegate {
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        // Popup login (window.open) butuh konfigurasi dari WebKit agar bisa membalas ke panel.
        let tab = AppServices.shared.mainManager.newTab(configuration: configuration)
        return tab.webView
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.reload()
    }
}

// MARK: - Tampilan

struct AIPanelView: View {
    let model: AIPanelModel
    let manager: TabManager

    var body: some View {
        @Bindable var model = model
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Picker("", selection: $model.provider) {
                    ForEach(AIProvider.allCases) { provider in
                        Label(provider.name, systemImage: provider.symbol).tag(provider)
                    }
                }
                .labelsHidden()
                .fixedSize()

                Menu {
                    ForEach(AIPrompt.allCases) { prompt in
                        Button(prompt.title) { model.send(prompt, from: manager) }
                    }
                } label: {
                    Label(tr("Kirim ke AI", "Send to AI"), systemImage: "paperplane")
                }
                .fixedSize()
                .help(tr("Kirim teks halaman (atau teks yang dipilih) ke AI dengan perintah siap pakai (⇧⌥⌘I)",
                         "Send the page text (or the selected text) to the AI with a ready-made prompt (⇧⌥⌘I)"))

                Spacer()

                Button {
                    model.reload()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(.borderless)
                .help(tr("Muat ulang / chat baru", "Reload / new chat"))

                Button {
                    manager.newTab(url: model.webView?.url ?? model.provider.url)
                } label: {
                    Image(systemName: "arrow.up.right.square")
                }
                .buttonStyle(.borderless)
                .help(tr("Buka di tab", "Open in a tab"))

                Button {
                    model.isVisible = false
                } label: {
                    Image(systemName: "xmark")
                }
                .buttonStyle(.borderless)
                .help(tr("Tutup panel AI (⌥⌘I)", "Close the AI panel (⌥⌘I)"))
            }
            .controlSize(.small)
            .padding(.horizontal, 8)
            .padding(.vertical, 6)

            if let hint = model.hint {
                Text(hint)
                    .font(.caption)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.accentColor.opacity(0.12))
            }

            Divider()

            if let webView = model.webView {
                AIWebView(webView: webView)
            } else {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(width: model.width)
        .background(Color(nsColor: .windowBackgroundColor))
    }
}

/// Garis tipis di kiri panel untuk mengubah lebarnya.
struct AIPanelResizeHandle: View {
    let model: AIPanelModel
    @State private var startWidth: CGFloat?

    var body: some View {
        Rectangle()
            .fill(Color(nsColor: .separatorColor))
            .frame(width: 1)
            .overlay {
                Color.clear
                    .frame(width: 8)
                    .contentShape(Rectangle())
                    .onHover { inside in
                        if inside { NSCursor.resizeLeftRight.push() } else { NSCursor.pop() }
                    }
                    .gesture(
                        DragGesture(minimumDistance: 1)
                            .onChanged { value in
                                let start = startWidth ?? model.width
                                startWidth = start
                                model.width = min(max(start - value.translation.width, AIPanelModel.minWidth), AIPanelModel.maxWidth)
                            }
                            .onEnded { _ in startWidth = nil }
                    )
            }
    }
}

private struct AIWebView: NSViewRepresentable {
    let webView: WKWebView

    func makeNSView(context: Context) -> NSView {
        let container = NSView()
        attach(to: container)
        return container
    }

    func updateNSView(_ container: NSView, context: Context) {
        if webView.superview !== container { attach(to: container) }
    }

    private func attach(to container: NSView) {
        webView.removeFromSuperview()
        webView.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(webView)
        NSLayoutConstraint.activate([
            webView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            webView.topAnchor.constraint(equalTo: container.topAnchor),
            webView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
        ])
    }
}
