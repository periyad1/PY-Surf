//
//  PDFAnnotator.swift
//  PY-Surf
//
//  Anotasi PDF (1.6): highlight 3 warna, garis bawah, dan catatan langsung di PDF jurnal,
//  memakai PDFKit bawaan macOS. Dibuka dari tab PDF (tombol ✎ di address bar / ⇧⌘E) atau
//  dari Referensi (klik kanan → Anotasi PDF). Anotasi tersimpan DI DALAM file PDF, jadi
//  terlihat juga di Preview, Adobe Reader, Zotero, dan lainnya. Sorotan bisa diekspor
//  sebagai catatan Markdown lengkap dengan nomor halaman dan sitasinya.
//

import AppKit
import PDFKit
import SwiftUI
import UniformTypeIdentifiers
import WebKit

@MainActor
enum PDFAnnotator {
    /// Jendela yang sedang terbuka (agar tidak dilepas dari memori).
    private static var windows: [NSWindow] = []

    /// PDF yang sedang tampil di tab.
    static func open(tab: BrowserTab) {
        Task {
            guard let data = await pdfData(of: tab) else {
                BrowserTab.showSaveProblem(tr("PDF di tab ini tidak bisa diambil untuk dianotasi. Simpan dulu ke proyek (Riset → Simpan PDF ke Proyek), lalu buka dari Referensi.",
                                              "Couldn't get this tab's PDF for annotation. Save it to your project first (Research → Save PDF to Project), then open it from References."))
                return
            }
            let source = Source(libraryFile: nil, suggestedName: tab.suggestedFileStem, citation: tab.article.map { "\($0.title)" + ($0.doi.isEmpty ? "" : " https://doi.org/\($0.doi)") })
            show(data: data, title: tab.title, source: source)
        }
    }

    /// PDF yang tersimpan di pustaka proyek.
    static func open(libraryFile: String, title: String) {
        guard let data = AppServices.shared.pdfLibrary.readFile(libraryFile) else {
            NSSound.beep()
            return
        }
        let name = ((libraryFile as NSString).lastPathComponent as NSString).deletingPathExtension
        show(data: data, title: title, source: Source(libraryFile: libraryFile, suggestedName: name, citation: title))
    }

    struct Source {
        let libraryFile: String?
        let suggestedName: String
        let citation: String?
    }

    private static func show(data: Data, title: String, source: Source) {
        guard let document = PDFDocument(data: data) else {
            NSSound.beep()
            return
        }
        let model = AnnotatorModel(document: document, source: source)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 980, height: 820),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable],
                              backing: .buffered, defer: false)
        window.title = tr("Anotasi: ", "Annotate: ") + title
        window.isReleasedWhenClosed = false
        window.contentViewController = NSHostingController(rootView: AnnotatorView(model: model))
        window.center()
        window.makeKeyAndOrderFront(nil)
        windows.append(window)
        NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification, object: window, queue: .main) { note in
            MainActor.assumeIsolated {
                if let closing = note.object as? NSWindow { windows.removeAll { $0 === closing } }
            }
        }
    }

    /// Isi PDF asli dari tab: dari arsip web halaman (tanpa mengunduh ulang, jadi login
    /// jurnal tetap berlaku), atau unduh ulang bila perlu.
    private static func pdfData(of tab: BrowserTab) async -> Data? {
        let archive: Data? = await withCheckedContinuation { continuation in
            tab.webView.createWebArchiveData { continuation.resume(returning: try? $0.get()) }
        }
        if let archive,
           let plist = try? PropertyListSerialization.propertyList(from: archive, format: nil) as? [String: Any],
           let main = plist["WebMainResource"] as? [String: Any],
           let data = main["WebResourceData"] as? Data, data.starts(with: Array("%PDF".utf8)) {
            return data
        }
        guard let url = tab.displayURL,
              let (data, _) = try? await URLSession.shared.data(from: url),
              data.starts(with: Array("%PDF".utf8)) else { return nil }
        return data
    }
}

@MainActor
@Observable
final class AnnotatorModel {
    enum Tool: String, CaseIterable, Identifiable {
        case yellow, green, blue, underline
        var id: String { rawValue }
        var color: NSColor {
            switch self {
            case .yellow: return NSColor.systemYellow.withAlphaComponent(0.45)
            case .green: return NSColor.systemGreen.withAlphaComponent(0.4)
            case .blue: return NSColor.systemBlue.withAlphaComponent(0.35)
            case .underline: return NSColor.systemRed
            }
        }
    }

    let document: PDFDocument
    let source: AnnotatorSource
    var hasChanges = false
    var message: String?
    @ObservationIgnored weak var pdfView: PDFView?

    typealias AnnotatorSource = PDFAnnotator.Source

    init(document: PDFDocument, source: AnnotatorSource) {
        self.document = document
        self.source = source
    }

    /// Tandai teks yang sedang dipilih.
    func mark(_ tool: Tool) {
        guard let selection = pdfView?.currentSelection, !(selection.string ?? "").isEmpty else {
            flash(tr("Pilih teks di PDF dulu, lalu klik warna.", "Select text in the PDF first, then click a color."))
            return
        }
        for line in selection.selectionsByLine() {
            for page in line.pages {
                let bounds = line.bounds(for: page)
                let type: PDFAnnotationSubtype = tool == .underline ? .underline : .highlight
                let annotation = PDFAnnotation(bounds: bounds, forType: type, withProperties: nil)
                annotation.color = tool.color
                annotation.userName = NSFullUserName()
                annotation.modificationDate = Date()
                page.addAnnotation(annotation)
            }
        }
        pdfView?.clearSelection()
        hasChanges = true
    }

    /// Catatan tempel di samping teks terpilih (atau di pojok halaman yang tampil).
    func addNote() {
        let alert = NSAlert()
        alert.messageText = tr("Catatan", "Note")
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 340, height: 24))
        field.placeholderString = tr("Tulis catatan…", "Write a note…")
        alert.accessoryView = field
        alert.addButton(withTitle: tr("Tambah", "Add"))
        alert.addButton(withTitle: tr("Batal", "Cancel"))
        alert.window.initialFirstResponder = field
        guard alert.runModal() == .alertFirstButtonReturn, !field.stringValue.isEmpty,
              let page = pdfView?.currentSelection?.pages.first ?? pdfView?.currentPage else { return }
        var origin = CGPoint(x: page.bounds(for: .cropBox).maxX - 40, y: page.bounds(for: .cropBox).maxY - 60)
        if let selection = pdfView?.currentSelection {
            let b = selection.bounds(for: page)
            if !b.isEmpty { origin = CGPoint(x: min(b.maxX + 6, page.bounds(for: .cropBox).maxX - 24), y: b.maxY - 20) }
        }
        let note = PDFAnnotation(bounds: CGRect(origin: origin, size: CGSize(width: 20, height: 20)), forType: .text, withProperties: nil)
        note.contents = field.stringValue
        note.color = .systemYellow
        note.userName = NSFullUserName()
        page.addAnnotation(note)
        hasChanges = true
    }

    /// Hapus anotasi di bawah teks terpilih.
    func removeAtSelection() {
        guard let selection = pdfView?.currentSelection else {
            flash(tr("Pilih teks yang anotasinya ingin dihapus.", "Select the text whose annotation you want to remove."))
            return
        }
        var removed = 0
        for page in selection.pages {
            let area = selection.bounds(for: page)
            for annotation in page.annotations where annotation.bounds.intersects(area) {
                page.removeAnnotation(annotation)
                removed += 1
            }
        }
        if removed > 0 { hasChanges = true }
        pdfView?.clearSelection()
    }

    /// Semua sorotan sebagai daftar Markdown: "- p. 3: teks …".
    func highlightsMarkdown() -> String {
        var lines: [String] = []
        if let citation = source.citation { lines.append("## \(citation)") ; lines.append("") }
        for index in 0..<document.pageCount {
            guard let page = document.page(at: index) else { continue }
            for annotation in page.annotations {
                switch annotation.type {
                case "Highlight", "Underline":
                    let text = page.selection(for: annotation.bounds.insetBy(dx: 0, dy: 1))?.string?
                        .replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespaces) ?? ""
                    if !text.isEmpty { lines.append("- \(tr("hlm.", "p.")) \(index + 1): \"\(text)\"") }
                case "Text":
                    if let contents = annotation.contents, !contents.isEmpty {
                        lines.append("- \(tr("hlm.", "p.")) \(index + 1) — \(tr("catatan", "note")): \(contents)")
                    }
                default:
                    break
                }
            }
        }
        return lines.joined(separator: "\n")
    }

    func copyHighlights() {
        let text = highlightsMarkdown()
        guard text.contains("- ") else {
            flash(tr("Belum ada sorotan.", "No highlights yet."))
            return
        }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        flash(tr("Sorotan disalin sebagai Markdown. Tempel di Catatan, Word, atau Notion.", "Highlights copied as Markdown. Paste them into Notes, Word, or Notion."))
    }

    /// Simpan: kembali ke file pustaka bila dari sana, selain itu pilih lokasi.
    func save() {
        guard let data = document.dataRepresentation() else {
            flash(tr("PDF tidak bisa disimpan.", "The PDF couldn't be saved."))
            return
        }
        if let file = source.libraryFile {
            if AppServices.shared.pdfLibrary.writeFile(data, to: file) {
                hasChanges = false
                flash(tr("Tersimpan di pustaka proyek.", "Saved to the project library."))
            } else {
                flash(tr("Gagal menyimpan ke pustaka.", "Couldn't save to the library."))
            }
            return
        }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = source.suggestedName + ".pdf"
        panel.allowedContentTypes = [.pdf]
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try data.write(to: url, options: .atomic)
            hasChanges = false
            flash(tr("Tersimpan: ", "Saved: ") + url.lastPathComponent)
        } catch {
            NSAlert(error: error).runModal()
        }
    }

    private func flash(_ text: String) {
        message = text
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(5))
            if self?.message == text { self?.message = nil }
        }
    }
}

struct AnnotatorView: View {
    let model: AnnotatorModel

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Text(tr("Sorot:", "Highlight:")).font(.callout).foregroundStyle(.secondary)
                ForEach([AnnotatorModel.Tool.yellow, .green, .blue], id: \.self) { tool in
                    Button {
                        model.mark(tool)
                    } label: {
                        Circle().fill(Color(nsColor: tool.color.withAlphaComponent(0.9))).frame(width: 18, height: 18)
                    }
                    .buttonStyle(.borderless)
                    .help(tr("Sorot teks terpilih", "Highlight the selected text"))
                    .accessibilityLabel(tr("Sorot ", "Highlight ") + tool.rawValue)
                }
                Button {
                    model.mark(.underline)
                } label: {
                    Image(systemName: "underline")
                }
                .help(tr("Garis bawahi teks terpilih", "Underline the selected text"))
                Button {
                    model.addNote()
                } label: {
                    Image(systemName: "note.text.badge.plus")
                }
                .help(tr("Tambah catatan", "Add a note"))
                Button {
                    model.removeAtSelection()
                } label: {
                    Image(systemName: "eraser")
                }
                .help(tr("Hapus anotasi pada teks terpilih", "Remove annotations on the selected text"))

                Spacer()

                if let message = model.message {
                    Text(message).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }

                Button(tr("Salin Sorotan", "Copy Highlights")) { model.copyHighlights() }
                    .help(tr("Salin semua sorotan & catatan sebagai Markdown, dengan nomor halaman", "Copy all highlights & notes as Markdown, with page numbers"))
                Button(model.source.libraryFile == nil ? tr("Simpan PDF…", "Save PDF…") : tr("Simpan", "Save")) { model.save() }
                    .keyboardShortcut("s", modifiers: .command)
                    .buttonStyle(.borderedProminent)
                    .disabled(!model.hasChanges && model.source.libraryFile != nil)
            }
            .buttonStyle(.borderless)
            .controlSize(.small)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            Divider()
            AnnotatorPDFView(model: model)
        }
        .frame(minWidth: 640, minHeight: 480)
    }
}

private struct AnnotatorPDFView: NSViewRepresentable {
    let model: AnnotatorModel

    func makeNSView(context: Context) -> PDFView {
        let view = PDFView()
        view.document = model.document
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.displaysPageBreaks = true
        model.pdfView = view
        return view
    }

    func updateNSView(_ nsView: PDFView, context: Context) {}
}
