//
//  CitationPopover.swift
//  PY-Surf
//
//  Popover "Sitasi" dari address bar (atau ⇧⌘C): baca artikel di halaman,
//  ambil data lengkap dari DOI, tampilkan APA/IEEE/BibTeX/RIS, salin,
//  atau tambahkan ke referensi workspace.
//

import SwiftUI

struct CitationPopover: View {
    var tab: BrowserTab
    var manager: TabManager

    private enum Source { case doi, page, pageWithoutDOIData }

    @State private var isLoading = true
    @State private var reference: Reference?
    @State private var source: Source = .page
    @State private var feedback: String?

    @Environment(\.openWindow) private var openWindow

    private var store: ReferenceStore { manager.services.references }
    private var workspaceID: UUID? { manager.isPrivate ? nil : manager.workspaceID }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(tr("Sitasi", "Citation"), systemImage: "quote.opening")
                .font(.headline)

            if isLoading {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text(tr("Membaca data artikel…", "Reading article data…"))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 80)
            } else if let reference {
                details(reference)
            } else {
                Text(tr("Halaman ini tidak bisa disitasi.", "This page can't be cited."))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 80)
            }
        }
        .padding(16)
        .frame(width: 480)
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
                    Label(added ? tr("Perbarui di Referensi", "Update in References") : tr("Tambah ke Referensi", "Add to References"),
                          systemImage: added ? "checkmark.circle" : "plus.circle")
                }
                .help(tr("Simpan ke referensi workspace ini", "Save to this workspace's references"))
            }

            Spacer()

            Button(tr("Referensi…", "References…")) { openWindow(id: WindowID.references) }
                .buttonStyle(.borderless)
        }

        if let feedback {
            Text(feedback)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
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
        guard let info = await tab.detectArticle() else {
            reference = nil
            return
        }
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
