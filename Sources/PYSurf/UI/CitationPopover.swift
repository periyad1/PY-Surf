//
//  CitationPopover.swift
//  PY-Surf
//
//  Popover "Sitasi" dari address bar (atau ⇧⌘C): baca artikel di halaman
//  (atau PDF yang sedang terbuka), ambil data lengkap dari DOI, tampilkan
//  APA/IEEE/BibTeX/RIS, salin, tambahkan ke referensi workspace, dan
//  simpan PDF-nya ke pustaka proyek.
//

import SwiftUI

struct CitationPopover: View {
    var tab: BrowserTab
    var manager: TabManager

    private enum Source { case doi, page, pageWithoutDOIData }

    @State private var isLoading = true
    @State private var reference: Reference?
    @State private var source: Source = .page
    @State private var pdfURL: URL?
    @State private var isSavingPDF = false
    @State private var feedback: String?

    @Environment(\.openWindow) private var openWindow

    private var services: AppServices { manager.services }
    private var store: ReferenceStore { services.references }
    private var workspaceID: UUID? { manager.isPrivate ? nil : manager.workspaceID }

    /// Referensi versi tersimpan (punya info PDF jika sudah disimpan).
    private var savedReference: Reference? {
        guard let reference, let workspaceID else { return nil }
        return store.references(for: workspaceID).first { $0.dedupeKey == reference.dedupeKey }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(tr("Sitasi", "Citation"), systemImage: "quote.opening")
                .font(.headline)

            if let doi = tab.article?.doi, let status = manager.services.scholarly.status(for: doi), status.isProblematic {
                Label(tr("Artikel ini ditarik atau diragukan (lihat lencana merah di address bar). Pertimbangkan ulang sebelum mengutip.",
                         "This article was retracted or flagged (see the red badge in the address bar). Reconsider before citing it."),
                      systemImage: "exclamationmark.triangle.fill")
                    .font(.callout)
                    .foregroundStyle(Color.red)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if isLoading {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text(tr("Membaca data artikel…", "Reading article data…"))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 80)
            } else if let reference {
                details(reference)
            } else if pdfURL != nil {
                Text(tr("Dokumen PDF. Simpan ke proyek: PY-Surf akan mencari DOI di dalam PDF dan membuat referensinya.",
                        "PDF document. Save it to the project: PY-Surf will look for the DOI inside the PDF and create its reference."))
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                pdfButtonRow
            } else {
                Text(tr("Halaman ini tidak bisa disitasi.", "This page can't be cited."))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 80)
            }

            if let feedback {
                Text(feedback)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(width: 500)
        .task { await load() }
    }

    @ViewBuilder
    private func details(_ ref: Reference) -> some View {
        let style = Bindable(store).preferredStyle
        let formatted = CitationFormatter.format(ref, style: store.preferredStyle)

        VStack(alignment: .leading, spacing: 3) {
            Text(ref.title)
                .font(.callout.weight(.semibold))
                .lineLimit(2)
            Text(summary(ref))
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }

        Picker(tr("Gaya", "Style"), selection: style) {
            ForEach(CitationStyle.allCases) { item in
                Text(item.title).tag(item)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()

        ScrollView {
            Text(formatted.attributed)
                .font(store.preferredStyle.isFormatted ? .callout : .system(.caption, design: .monospaced))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
        }
        .frame(maxHeight: 170)
        .background(RoundedRectangle(cornerRadius: 8).fill(.quaternary.opacity(0.5)))

        if let note = sourceNote(ref) {
            Text(note)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }

        HStack(spacing: 8) {
            Button {
                ReferenceStore.copy(formatted, formatted: store.preferredStyle.isFormatted)
                feedback = tr("Disalin ✓", "Copied ✓")
            } label: {
                Label(tr("Salin", "Copy"), systemImage: "doc.on.doc")
            }

            if let workspaceID {
                let added = store.contains(ref, in: workspaceID)
                Button {
                    store.add(ref, to: workspaceID)
                    feedback = tr("Ditambahkan ke referensi ✓", "Added to references ✓")
                } label: {
                    Label(added ? tr("Perbarui", "Update") : tr("Tambah ke Referensi", "Add to References"),
                          systemImage: added ? "checkmark.circle" : "plus.circle")
                }
                .help(tr("Simpan ke referensi workspace ini", "Save to this workspace's references"))
            }

            Spacer()

            Button(tr("Referensi…", "References…")) { openWindow(id: WindowID.references) }
                .buttonStyle(.borderless)
        }

        pdfButtonRow
    }

    /// Baris "Simpan PDF ke Proyek" / "Buka PDF".
    @ViewBuilder
    private var pdfButtonRow: some View {
        if workspaceID != nil {
            if let saved = savedReference?.pdfFile, services.pdfLibrary.fileExists(saved) {
                HStack(spacing: 8) {
                    Label(tr("PDF tersimpan di proyek", "PDF saved in the project"), systemImage: "checkmark.seal")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button(tr("Buka PDF", "Open PDF")) { services.pdfLibrary.open(saved) }
                    Button(tr("Tampilkan di Finder", "Show in Finder")) { services.pdfLibrary.reveal(saved) }
                        .buttonStyle(.borderless)
                }
            } else if let pdfURL {
                HStack(spacing: 8) {
                    Button {
                        Task { await savePDF(pdfURL) }
                    } label: {
                        Label(tr("Simpan PDF ke Proyek", "Save PDF to Project"), systemImage: "arrow.down.doc")
                    }
                    .disabled(isSavingPDF)
                    .help(tr("Unduh PDF ke folder workspace ini dan hubungkan ke referensinya",
                             "Download the PDF into this workspace's folder and link it to its reference"))

                    if isSavingPDF {
                        ProgressView().controlSize(.small)
                    }
                }
            }
        }
    }

    private func savePDF(_ url: URL) async {
        isSavingPDF = true
        feedback = tr("Mengunduh PDF…", "Downloading the PDF…")
        let result = await ResearchActions.savePDF(from: url, tab: tab, knownReference: reference)
        if let saved = result.reference {
            reference = saved
            if source != .doi, !saved.doi.isEmpty { source = .doi }
        }
        feedback = result.message
        isSavingPDF = false
    }

    private func summary(_ ref: Reference) -> String {
        var parts: [String] = []
        if let first = ref.authors.first {
            parts.append(ref.authors.count > 1 ? "\(first.family) et al." : first.family)
        }
        if !ref.container.isEmpty { parts.append(ref.container) }
        if let year = ref.year { parts.append(String(year)) }
        if !ref.doi.isEmpty { parts.append("DOI \(ref.doi)") }
        return parts.joined(separator: " · ")
    }

    private func sourceNote(_ ref: Reference) -> String? {
        switch source {
        case .doi:
            return nil
        case .pageWithoutDOIData:
            return tr("doi.org tidak bisa dihubungi; data diambil dari halaman. Periksa kembali sebelum dipakai.",
                      "Couldn't reach doi.org; data was taken from the page. Double-check it before use.")
        case .page:
            return ref.kind == .webpage
                ? tr("Halaman ini tidak memuat data artikel, jadi disitasi sebagai halaman web.",
                     "This page has no article data, so it's cited as a web page.")
                : tr("Data diambil dari halaman (tanpa DOI). Periksa kembali sebelum dipakai.",
                     "Data was taken from the page (no DOI). Double-check it before use.")
        }
    }

    private func load() async {
        isLoading = true
        defer { isLoading = false }

        // Tab yang sedang menampilkan PDF.
        if tab.isPDF, let url = tab.displayURL {
            pdfURL = url
            let doi = ArticleDetector.normalizeDOI(url.absoluteString)
            if !doi.isEmpty, let ref = await ArticleDetector.fetchReference(doi: doi, fallbackURL: url.absoluteString) {
                reference = ref
                source = .doi
            }
            return
        }

        guard let info = await tab.detectArticle() else {
            reference = nil
            return
        }
        pdfURL = info.pdfURL
        if !info.doi.isEmpty {
            if let ref = await ArticleDetector.fetchReference(doi: info.doi, fallbackURL: info.pageURL) {
                reference = ref
                source = .doi
                return
            }
            source = .pageWithoutDOIData
        } else {
            source = .page
        }
        reference = info.makeReference()
    }
}
