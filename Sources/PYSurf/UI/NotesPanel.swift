//
//  NotesPanel.swift
//  PY-Surf
//
//  Panel "Catatan" di sisi kanan jendela (⌥⌘N): catatan dan daftar highlight
//  untuk halaman yang sedang dibuka, plus ekspor catatan workspace ke Markdown.
//

import AppKit
import SwiftUI

struct NotesPanel: View {
    var manager: TabManager

    private var services: AppServices { manager.services }
    private var tab: BrowserTab? { manager.selectedTab }
    private var page: URL? { tab?.displayURL }
    private var workspaceID: UUID? { manager.isPrivate ? nil : manager.workspaceID }

    private var note: PageNote? {
        guard let page, let workspaceID else { return nil }
        return services.notes.note(for: page, workspace: workspaceID)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if manager.isPrivate {
                unavailable(tr("Catatan dan highlight tidak disimpan di jendela private.",
                               "Notes and highlights aren't saved in private windows."))
            } else if let tab, let page, let workspaceID,
                      let scheme = page.scheme?.lowercased(), scheme == "http" || scheme == "https" {
                header(tab)
                noteEditor(tab: tab, page: page, workspaceID: workspaceID)
                highlightList(tab: tab, page: page, workspaceID: workspaceID)
                Spacer(minLength: 0)
                exportButton
            } else {
                unavailable(tr("Buka sebuah halaman untuk menulis catatan.", "Open a page to write notes."))
                Spacer(minLength: 0)
                exportButton
            }
        }
        .padding(14)
        .frame(minWidth: 260, idealWidth: 300, maxWidth: 420, maxHeight: .infinity, alignment: .topLeading)
    }

    private func copyQuote(_ highlight: PageHighlight, tab: BrowserTab, page: URL, workspaceID: UUID, includeReference: Bool) {
        let doi = note?.doi.isEmpty == false ? note!.doi : (tab.article?.doi ?? "")
        Task {
            let ref = await QuoteCitation.reference(doi: doi, url: page, title: note?.title ?? tab.title, article: tab.article,
                                                    workspace: workspaceID, services: services)
            QuoteCitation.copy(quote: highlight.quote, reference: ref, includeReference: includeReference)
        }
    }

    private func unavailable(_ text: String) -> some View {
        Text(text)
            .font(.callout)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func header(_ tab: BrowserTab) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Label(tr("Catatan Halaman", "Page Notes"), systemImage: "note.text")
                .font(.headline)
            Text(tab.title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
    }

    private func noteEditor(tab: BrowserTab, page: URL, workspaceID: UUID) -> some View {
        TextEditor(text: Binding(
            get: { note?.text ?? "" },
            set: { services.notes.setText($0, page: page, title: tab.title, doi: tab.article?.doi ?? "", workspace: workspaceID) }
        ))
        .font(.callout)
        .scrollContentBackground(.hidden)
        .padding(6)
        .frame(minHeight: 120, maxHeight: 220)
        .background(RoundedRectangle(cornerRadius: 8).fill(.quaternary.opacity(0.5)))
        .overlay(alignment: .topLeading) {
            if (note?.text ?? "").isEmpty {
                Text(tr("Tulis catatan untuk halaman ini…", "Write a note for this page…"))
                    .font(.callout)
                    .foregroundStyle(.tertiary)
                    .padding(12)
                    .allowsHitTesting(false)
            }
        }
    }

    @ViewBuilder
    private func highlightList(tab: BrowserTab, page: URL, workspaceID: UUID) -> some View {
        let highlights = note?.highlights ?? []
        Text(tr("Highlight (\(highlights.count))", "Highlights (\(highlights.count))"))
            .font(.subheadline.weight(.semibold))

        if highlights.isEmpty {
            Text(tr("Pilih teks di halaman, lalu klik kanan → Highlight (atau ⇧⌘H).",
                    "Select text on the page, then right-click → Highlight (or ⇧⌘H)."))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(highlights) { highlight in
                        Button {
                            Task { await tab.scrollToHighlight(highlight) }
                        } label: {
                            HStack(alignment: .top, spacing: 8) {
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(Color(hex: highlight.color.css))
                                    .frame(width: 4)
                                Text(highlight.quote.trimmingCharacters(in: .whitespacesAndNewlines))
                                    .font(.callout)
                                    .lineLimit(4)
                                    .multilineTextAlignment(.leading)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .help(tr("Klik untuk melompat ke highlight ini", "Click to jump to this highlight"))
                        .contextMenu {
                            Button(tr("Salin Kutipan", "Copy Quote")) {
                                NSPasteboard.general.clearContents()
                                NSPasteboard.general.setString(highlight.quote, forType: .string)
                            }
                            Button(tr("Salin Kutipan + Sitasi (APA)", "Copy Quote + Citation (APA)")) {
                                copyQuote(highlight, tab: tab, page: page, workspaceID: workspaceID, includeReference: false)
                            }
                            Button(tr("Salin Kutipan + Daftar Pustaka", "Copy Quote + Reference Entry")) {
                                copyQuote(highlight, tab: tab, page: page, workspaceID: workspaceID, includeReference: true)
                            }
                            Divider()
                            Button(tr("Hapus Highlight", "Remove Highlight"), role: .destructive) {
                                services.notes.removeHighlight(highlight, page: page, workspace: workspaceID)
                                Task { await tab.removeHighlight(highlight) }
                            }
                        }
                    }
                }
            }
        }
    }

    private var exportButton: some View {
        Button {
            guard let workspaceID,
                  let workspace = services.workspaces.workspaces.first(where: { $0.id == workspaceID }) else { return }
            services.notes.exportMarkdown(for: workspace, references: services.references.references(for: workspaceID))
        } label: {
            Label(tr("Ekspor Catatan Workspace (Markdown)…", "Export Workspace Notes (Markdown)…"),
                  systemImage: "square.and.arrow.up")
        }
        .disabled(manager.isPrivate)
        .help(tr("Semua catatan, highlight, dan sitasinya dalam satu berkas .md (untuk Obsidian, Word, dll.)",
                 "All notes, highlights, and their citations in one .md file (for Obsidian, Word, etc.)"))
    }
}

extension Color {
    /// "#fff176" → Color
    init(hex: String) {
        let value = UInt64(hex.trimmingCharacters(in: CharacterSet(charactersIn: "#")), radix: 16) ?? 0
        self.init(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }
}
