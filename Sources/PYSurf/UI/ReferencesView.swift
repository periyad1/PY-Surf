//
//  ReferencesView.swift
//  PY-Surf
//
//  Jendela "Referensi" (⇧⌘R): daftar referensi tiap workspace.
//  Salin daftar pustaka (APA urut abjad, IEEE bernomor) atau ekspor ke
//  BibTeX/RIS untuk Zotero, Mendeley, dan LaTeX.
//

import AppKit
import SwiftUI

struct ReferencesView: View {
    var store: ReferenceStore
    var workspaces: WorkspaceStore
    var openURL: (URL) -> Void

    @State private var viewedWorkspaceID: UUID?
    @State private var query = ""
    @State private var feedback: String?
    @State private var confirmClear = false
    @State private var readingFilter: ReadingFilter = .all

    private var workspaceID: UUID { viewedWorkspaceID ?? workspaces.activeID }

    private var workspaceName: String {
        workspaces.workspaces.first { $0.id == workspaceID }?.name ?? workspaces.active.name
    }

    private var allReferences: [Reference] { store.references(for: workspaceID) }

    private var filtered: [Reference] {
        let text = query.trimmingCharacters(in: .whitespaces).lowercased()
        let byStatus = allReferences.filter { readingFilter.matches($0) }
        guard !text.isEmpty else { return byStatus }
        return byStatus.filter { ref in
            ref.title.lowercased().contains(text)
                || ref.container.lowercased().contains(text)
                || ref.doi.lowercased().contains(text)
                || (ref.summary?.lowercased().contains(text) ?? false)
                || ref.authors.contains { $0.family.lowercased().contains(text) }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            if allReferences.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "quote.opening")
                        .font(.system(size: 40))
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                    Text(tr("Belum ada referensi di “\(workspaceName)”", "No references in “\(workspaceName)” yet"))
                        .font(.headline)
                    Text(tr("Buka artikel jurnal, klik tombol ❝ di address bar (atau ⇧⌘C), lalu “Tambah ke Referensi”.",
                            "Open a journal article, click the ❝ button in the address bar (or ⇧⌘C), then “Add to References”."))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 380)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(filtered) { ref in
                        ReferenceRow(reference: ref, style: store.preferredStyle, store: store,
                                     workspaceID: workspaceID, openURL: openURL)
                    }
                }
                .listStyle(.inset(alternatesRowBackgrounds: true))
            }

            if let feedback {
                Divider()
                Text(feedback)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
            }
        }
        .frame(minWidth: 640, minHeight: 440)
        .navigationTitle(tr("Referensi", "References"))
        .navigationSubtitle(tr("\(allReferences.count) referensi · \(workspaceName)", "\(allReferences.count) references · \(workspaceName)"))
        .searchable(text: $query, placement: .toolbar, prompt: tr("Cari judul, penulis, jurnal, DOI", "Search title, author, journal, DOI"))
        .onChange(of: workspaces.activeID) { viewedWorkspaceID = nil }
        .task(id: "\(workspaceID)-\(allReferences.count)") {
            // Periksa retraksi & versi gratis semua referensi ber-DOI (hasil disimpan 7 hari).
            let services = AppServices.shared
            guard services.settings.scholarlyChecks else { return }
            await services.scholarly.checkAll(allReferences.map(\.doi))
        }
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Picker(tr("Status baca", "Reading status"), selection: $readingFilter) {
                    Text(tr("Semua status", "All statuses")).tag(ReadingFilter.all)
                    ForEach(ReadingStatus.allCases) { status in
                        Text("\(status.title) (\(allReferences.filter { $0.readingStatus == status }.count))").tag(ReadingFilter.status(status))
                    }
                    Text(tr("Belum diberi status", "No status")).tag(ReadingFilter.unset)
                }
                .help(tr("Saring menurut status baca", "Filter by reading status"))
            }
            ToolbarItem(placement: .navigation) {
                Picker(tr("Workspace", "Workspace"), selection: Binding(
                    get: { workspaceID },
                    set: { viewedWorkspaceID = $0 }
                )) {
                    ForEach(workspaces.workspaces) { workspace in
                        Label(workspace.name, systemImage: workspace.icon).tag(workspace.id)
                    }
                }
                .help(tr("Lihat referensi workspace", "Show references of workspace"))
            }

            ToolbarItem(placement: .primaryAction) {
                Picker(tr("Gaya", "Style"), selection: Bindable(store).preferredStyle) {
                    ForEach(CitationStyle.allCases) { style in
                        Text(style.title).tag(style)
                    }
                }
                .pickerStyle(.menu)
                .help(tr("Gaya sitasi", "Citation style"))
            }

            ToolbarItem(placement: .primaryAction) {
                Button {
                    let style = store.preferredStyle
                    ReferenceStore.copy(CitationFormatter.bibliography(allReferences, style: style), formatted: style.isFormatted)
                    feedback = tr("Daftar pustaka (\(style.title)) disalin ✓", "Bibliography (\(style.title)) copied ✓")
                } label: {
                    Label(tr("Salin Daftar Pustaka", "Copy Bibliography"), systemImage: "doc.on.doc")
                }
                .help(tr("Salin semua referensi sebagai daftar pustaka", "Copy all references as a bibliography"))
                .disabled(allReferences.isEmpty)
            }

            ToolbarItem(placement: .primaryAction) {
                Button {
                    let library = AppServices.shared.pdfLibrary
                    if library.rootURL != nil || library.chooseRoot(),
                       let workspace = workspaces.workspaces.first(where: { $0.id == workspaceID }) {
                        library.openFolder(for: workspace)
                    }
                } label: {
                    Label(tr("Folder PDF", "PDF Folder"), systemImage: "folder")
                }
                .help(tr("Buka folder PDF workspace ini di Finder", "Open this workspace's PDF folder in Finder"))
            }

            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button(tr("BibTeX (.bib)…", "BibTeX (.bib)…")) {
                        ReferenceStore.export(allReferences, style: .bibtex, suggestedName: fileName, from: NSApp.keyWindow)
                    }
                    Button(tr("RIS (.ris)…", "RIS (.ris)…")) {
                        ReferenceStore.export(allReferences, style: .ris, suggestedName: fileName, from: NSApp.keyWindow)
                    }
                    Divider()
                    Button(tr("Hapus Semua Referensi…", "Remove All References…"), role: .destructive) { confirmClear = true }
                } label: {
                    Label(tr("Ekspor", "Export"), systemImage: "square.and.arrow.up")
                }
                .help(tr("Ekspor untuk Zotero, Mendeley, atau LaTeX", "Export for Zotero, Mendeley, or LaTeX"))
                .disabled(allReferences.isEmpty)
            }
        }
        .confirmationDialog(
            tr("Hapus semua referensi di “\(workspaceName)”?", "Remove all references in “\(workspaceName)”?"),
            isPresented: $confirmClear
        ) {
            Button(tr("Hapus Semua", "Remove All"), role: .destructive) { store.removeAll(in: workspaceID) }
            Button(tr("Batal", "Cancel"), role: .cancel) {}
        }
    }

    private var fileName: String {
        let safe = workspaceName.replacingOccurrences(of: "/", with: "-")
        return tr("Referensi \(safe)", "References \(safe)")
    }
}

private struct ReferenceRow: View {
    let reference: Reference
    let style: CitationStyle
    var store: ReferenceStore
    let workspaceID: UUID
    var openURL: (URL) -> Void

    private var link: URL? {
        URL(string: reference.doi.isEmpty ? reference.url : reference.doiURL)
    }

    private var library: PDFLibrary { AppServices.shared.pdfLibrary }

    private var scholarly: ScholarlyStatus? { AppServices.shared.scholarly.status(for: reference.doi) }

    /// PDF tersimpan yang masih ada di disk.
    private var pdf: String? {
        guard let file = reference.pdfFile, library.fileExists(file) else { return nil }
        return file
    }

    var body: some View {
        let formatted = CitationFormatter.format(reference, style: style)
        HStack(alignment: .top, spacing: 10) {
            ReadingStatusMenu(reference: reference, store: store, workspaceID: workspaceID)

            VStack(alignment: .leading, spacing: 4) {
                Text(formatted.attributed)
                    .font(style.isFormatted ? .callout : .system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                if let summary = reference.summary {
                    Text(summary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                        .textSelection(.enabled)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let scholarly, scholarly.isProblematic || scholarly.hasCorrection {
                let serious = scholarly.isProblematic
                Image(systemName: serious ? "exclamationmark.triangle.fill" : "exclamationmark.circle")
                    .foregroundStyle(serious ? Color.red : Color.orange)
                    .help(scholarly.notices.isEmpty
                          ? tr("Artikel ini ditandai ditarik (retracted). Periksa sebelum mengutip.",
                               "This article is marked as retracted. Check before citing it.")
                          : scholarly.notices.map(\.title).joined(separator: ", ")
                            + tr(". Periksa sebelum mengutip.", ". Check before citing it."))
                    .accessibilityLabel(serious ? tr("Peringatan retraksi", "Retraction warning") : tr("Ada koreksi", "Has correction"))
            }

            if pdf == nil, let scholarly, let oa = scholarly.oaURL, let free = URL(string: oa) {
                Button {
                    openURL(free)
                } label: {
                    Image(systemName: "lock.open.fill")
                        .foregroundStyle(Color.green)
                }
                .buttonStyle(.borderless)
                .help(tr("Buka versi gratis (Open Access)", "Open the free (Open Access) version")
                      + (scholarly.oaHost.map { " · \($0)" } ?? ""))
                .accessibilityLabel(tr("Buka versi gratis: ", "Open free version: ") + reference.title)
            }

            if let pdf {
                Button {
                    library.open(pdf)
                } label: {
                    Image(systemName: "doc.richtext")
                        .foregroundStyle(Color.accentColor)
                }
                .buttonStyle(.borderless)
                .help(tr("Buka PDF", "Open PDF"))
                .accessibilityLabel(tr("Buka PDF: ", "Open PDF: ") + reference.title)
            }

            Button {
                ReferenceStore.copy(formatted, formatted: style.isFormatted)
            } label: {
                Image(systemName: "doc.on.doc")
            }
            .buttonStyle(.borderless)
            .help(tr("Salin sitasi", "Copy citation"))
            .accessibilityLabel(tr("Salin sitasi: ", "Copy citation: ") + reference.title)

            if let link {
                Button {
                    openURL(link)
                } label: {
                    Image(systemName: "arrow.up.forward.square")
                }
                .buttonStyle(.borderless)
                .help(tr("Buka artikel", "Open article"))
                .accessibilityLabel(tr("Buka artikel: ", "Open article: ") + reference.title)
            }
        }
        .padding(.vertical, 4)
        .contextMenu {
            ForEach(CitationStyle.allCases) { other in
                Button(tr("Salin sebagai \(other.title)", "Copy as \(other.title)")) {
                    ReferenceStore.copy(CitationFormatter.format(reference, style: other), formatted: other.isFormatted)
                }
            }
            if let link {
                Divider()
                Button(tr("Buka Artikel", "Open Article")) { openURL(link) }
            }
            if let pdf {
                Button(tr("Anotasi PDF…", "Annotate PDF…")) {
                    PDFAnnotator.open(libraryFile: pdf, title: reference.title)
                }
                Button(tr("Buka PDF", "Open PDF")) { library.open(pdf) }
                Button(tr("Tampilkan PDF di Finder", "Show PDF in Finder")) { library.reveal(pdf) }
            }
            Divider()
            Button(tr("Hapus dari Referensi", "Remove from References"), role: .destructive) {
                store.remove(reference, from: workspaceID)
            }
        }
    }
}
