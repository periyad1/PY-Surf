//
//  AddressBarView.swift
//  PY-Surf
//
//  Address bar: menampilkan URL tab aktif, menerima URL atau kata kunci,
//  saran saat mengetik (↑/↓ untuk memilih, Enter untuk membuka),
//  indikator HTTPS, progres loading, zoom, dan tombol bookmark.
//

import AppKit
import SwiftUI

struct AddressBarView: View {
    var manager: TabManager

    @State private var text = ""
    @State private var showCitation = false
    @State private var justCopied = false
    @State private var showBookmarkEditor = false
    @FocusState private var isFocused: Bool

    private var tab: BrowserTab? { manager.selectedTab }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: tab?.isSecure == true ? "lock.fill" : "globe")
                .foregroundStyle(.secondary)
                .accessibilityLabel(tab?.isSecure == true ? tr("Koneksi aman", "Secure connection") : tr("Situs", "Site"))

            TextField(manager.isPrivate ? tr("Cari atau ketik alamat (private)", "Search or enter address (private)") : tr("Cari atau ketik alamat", "Search or enter address"), text: $text)
                .textFieldStyle(.plain)
                .focused($isFocused)
                .onSubmit(submit)
                .onExitCommand {   // Esc: tutup saran, lalu batalkan pengetikan
                    if manager.suggestions.isEmpty {
                        syncText()
                        isFocused = false
                    } else {
                        manager.clearSuggestions()
                    }
                }
                .onKeyPress(.downArrow) {
                    guard !manager.suggestions.isEmpty else { return .ignored }
                    manager.moveSuggestionSelection(by: 1)
                    return .handled
                }
                .onKeyPress(.upArrow) {
                    guard !manager.suggestions.isEmpty else { return .ignored }
                    manager.moveSuggestionSelection(by: -1)
                    return .handled
                }

            clipboardButtons

            if let tab, abs(tab.zoom - 1.0) > 0.001 {
                Button {
                    manager.resetZoom()
                } label: {
                    Text("\(Int((tab.zoom * 100).rounded()))%")
                        .font(.caption.monospacedDigit())
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(.quaternary))
                }
                .buttonStyle(.borderless)
                .help(tr("Zoom situs ini. Klik untuk kembali ke 100% (⌘0)", "Zoom for this site. Click to reset to 100% (⌘0)"))
            }

            if !manager.loginsForSelectedTab.isEmpty {
                PasswordFillButton(manager: manager)
            }

            if let tab, tab.article != nil || tab.isPDF || showCitation {
                Button {
                    showCitation.toggle()
                } label: {
                    Image(systemName: "quote.opening")
                        .foregroundStyle(Color.accentColor)
                }
                .buttonStyle(.borderless)
                .help(tab.isPDF
                    ? tr("PDF: simpan ke proyek & buat sitasi (⇧⌘C)", "PDF: save to project & cite (⇧⌘C)")
                    : tr("Artikel ilmiah terdeteksi: buat sitasi (⇧⌘C)", "Scholarly article detected: create a citation (⇧⌘C)"))
                .accessibilityLabel(tr("Buat sitasi", "Create citation"))
                .popover(isPresented: $showCitation, arrowEdge: .bottom) {
                    CitationPopover(tab: tab, manager: manager)
                }
            }

            if let tab, tab.article != nil {
                ScholarlyBadges(tab: tab, manager: manager)
            }

            if let doi = tab?.article?.doi, !doi.isEmpty {
                JournalBadge(doi: doi, manager: manager)
            }

            if let tab, tab.isPDF {
                Button {
                    PDFAnnotator.open(tab: tab)
                } label: {
                    Image(systemName: "pencil.tip.crop.circle")
                }
                .buttonStyle(.borderless)
                .focusable(false)
                .help(tr("Anotasi PDF: sorot, garis bawah, dan catatan langsung di PDF (⇧⌘E)",
                         "Annotate PDF: highlight, underline, and notes right in the PDF (⇧⌘E)"))
                .accessibilityLabel(tr("Anotasi PDF", "Annotate PDF"))
            }

            if let doi = tab?.article?.doi, !doi.isEmpty {
                Button {
                    manager.citationTrail = CitationTrailRequest(doi: doi)
                } label: {
                    Image(systemName: "point.3.connected.trianglepath.dotted")
                }
                .buttonStyle(.borderless)
                .focusable(false)
                .help(tr("Jejak Sitasi: siapa yang mengutip artikel ini, dan apa yang dikutipnya (⇧⌘J)",
                         "Citation Trail: who cites this article, and what it cites (⇧⌘J)"))
                .accessibilityLabel(tr("Jejak Sitasi", "Citation Trail"))
            }

            if let tab, tab.displayURL != nil, !tab.isPDF {
                Button {
                    manager.toggleReader()
                } label: {
                    Image(systemName: "doc.plaintext")
                        .foregroundStyle(manager.readerArticle != nil ? Color.accentColor : Color.secondary)
                }
                .buttonStyle(.borderless)
                .focusable(false)
                .help(tr("Mode Baca: teks artikel tanpa iklan dan menu (⌥⌘R)", "Reader: article text without ads and menus (⌥⌘R)"))
                .accessibilityLabel(tr("Mode Baca", "Reader"))
            }

            if let url = tab?.displayURL {
                Button {
                    // Belum di-bookmark: tambahkan (ke kategori terakhir), lalu tampilkan pilihan judul & kategori.
                    let store = manager.services.bookmarks
                    if !store.contains(url) {
                        store.add(url: url, title: tab?.title ?? "", folder: store.lastFolder)
                    }
                    showBookmarkEditor = true
                } label: {
                    Image(systemName: manager.isSelectedBookmarked ? "star.fill" : "star")
                        .foregroundStyle(manager.isSelectedBookmarked ? Color.yellow : Color.secondary)
                }
                .buttonStyle(.borderless)
                .help(manager.isSelectedBookmarked ? tr("Ubah kategori atau hapus bookmark", "Change category or remove bookmark") : tr("Tambah bookmark dan pilih kategorinya (⌘D)", "Add a bookmark and choose its category (⌘D)"))
                .accessibilityLabel(manager.isSelectedBookmarked ? tr("Ubah bookmark", "Edit bookmark") : tr("Tambah bookmark", "Add bookmark"))
                .popover(isPresented: $showBookmarkEditor, arrowEdge: .bottom) {
                    if let bookmark = manager.services.bookmarks.bookmark(for: url) {
                        BookmarkEditor(store: manager.services.bookmarks, bookmark: bookmark) {
                            showBookmarkEditor = false
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(RoundedRectangle(cornerRadius: 8).fill(.quaternary))
        .overlay(alignment: .bottom) {
            if let tab, tab.isLoading {
                GeometryReader { proxy in
                    Capsule()
                        .fill(Color.accentColor)
                        .frame(width: proxy.size.width * tab.progress, height: 2)
                }
                .frame(height: 2)
                .padding(.horizontal, 6)
            }
        }
        .onAppear(perform: syncText)
        .onChange(of: manager.selectedID) {
            manager.clearSuggestions()
            syncText()
        }
        .onChange(of: tab?.displayURL) {
            if !isFocused { syncText() }
        }
        .onChange(of: text) {
            // Saran hanya saat pengguna sedang mengetik di address bar.
            if isFocused, text != tab?.displayURL?.absoluteString {
                manager.updateSuggestions(for: text)
            }
        }
        .onChange(of: isFocused) {
            if !isFocused {
                // Beri waktu agar klik pada saran sempat diproses.
                Task {
                    try? await Task.sleep(for: .milliseconds(300))
                    if !isFocused { manager.clearSuggestions() }
                }
            }
        }
        .onChange(of: manager.addressBarFocusRequest) {
            isFocused = true
        }
        .onChange(of: manager.copyAddressRequest) {
            if let url = tab?.displayURL { copy(url.absoluteString) }
        }
        .onChange(of: manager.pasteAndGoRequest) {
            pasteAndGo()
        }
        .onChange(of: manager.citationRequest) {
            if tab?.displayURL != nil { showCitation = true }
        }
    }

    // MARK: - Salin & tempel

    /// Tombol Salin (alamat halaman) dan Tempel (isi clipboard langsung dibuka).
    @ViewBuilder
    private var clipboardButtons: some View {
        if let tab, let url = tab.displayURL {
            Menu {
                Button(tr("Salin Alamat", "Copy Address")) { copy(url.absoluteString) }
                Button(tr("Salin Judul & Alamat", "Copy Title & Address")) {
                    copy(tab.title.isEmpty ? url.absoluteString : "\(tab.title)\n\(url.absoluteString)")
                }
                Button(tr("Salin sebagai Tautan Markdown", "Copy as Markdown Link")) {
                    let title = (tab.title.isEmpty ? url.absoluteString : tab.title)
                        .replacingOccurrences(of: "[", with: "(")
                        .replacingOccurrences(of: "]", with: ")")
                    copy("[\(title)](\(url.absoluteString))")
                }
                if let doi = tab.article?.doi, !doi.isEmpty {
                    Button(tr("Salin Tautan DOI", "Copy DOI Link")) { copy("https://doi.org/\(doi)") }
                }
            } label: {
                Image(systemName: justCopied ? "checkmark" : "doc.on.doc")
                    .foregroundStyle(justCopied ? Color.green : Color.secondary)
            } primaryAction: {
                copy(url.absoluteString)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help(tr("Salin alamat (⌃⌘C). Tahan klik untuk pilihan lain: judul, Markdown, DOI",
                     "Copy address (⌃⌘C). Click and hold for more: title, Markdown, DOI"))
            .accessibilityLabel(tr("Salin alamat", "Copy address"))
        }

        Menu {
            Button(tr("Tempel dan Buka", "Paste and Go")) { pasteAndGo() }
            Button(tr("Tempel untuk Diedit", "Paste to Edit")) { pasteToEdit() }
        } label: {
            Image(systemName: "doc.on.clipboard")
                .foregroundStyle(Color.secondary)
        } primaryAction: {
            pasteAndGo()
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .help(tr("Tempel alamat, DOI, atau kata kunci lalu buka (⌃⌘V). Tahan klik untuk menempel tanpa membuka",
                 "Paste an address, DOI, or keywords and go (⌃⌘V). Click and hold to paste without opening"))
        .accessibilityLabel(tr("Tempel dan buka", "Paste and go"))
    }

    private func copy(_ string: String) {
        AddressClipboard.copy(string)
        justCopied = true
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            justCopied = false
        }
    }

    private func pasteAndGo() {
        guard let pasted = AddressClipboard.read() else { NSSound.beep(); return }
        text = pasted
        manager.clearSuggestions()
        manager.open(input: pasted)
        isFocused = false
    }

    private func pasteToEdit() {
        guard let pasted = AddressClipboard.read() else { NSSound.beep(); return }
        text = pasted
        isFocused = true
    }

    private func submit() {
        if let index = manager.selectedSuggestionIndex, manager.suggestions.indices.contains(index) {
            manager.choose(manager.suggestions[index])
        } else {
            manager.clearSuggestions()
            manager.open(input: text)
        }
        isFocused = false
    }

    private func syncText() {
        text = tab?.displayURL?.absoluteString ?? ""
    }
}

/// Clipboard untuk address bar.
@MainActor
enum AddressClipboard {
    static func copy(_ string: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(string, forType: .string)
    }

    /// Teks atau URL dari clipboard, dirapikan (baris pertama yang berisi, tanpa spasi tepi).
    static func read() -> String? {
        let pasteboard = NSPasteboard.general
        var raw = pasteboard.string(forType: .string)
        if raw == nil, let urls = pasteboard.readObjects(forClasses: [NSURL.self]) as? [URL] {
            raw = urls.first?.absoluteString
        }
        guard let raw else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        // Alamat yang terpotong baris (sering terjadi saat menyalin dari PDF): gabungkan.
        let lines = trimmed.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        if lines.count > 1, let first = lines.first,
           first.hasPrefix("http") || URLResolver.bareDOI(in: first) != nil || first.lowercased().hasPrefix("doi:"),
           !lines.joined().contains(" ") {
            return lines.joined()
        }
        return String(trimmed.prefix(2000))
    }
}
