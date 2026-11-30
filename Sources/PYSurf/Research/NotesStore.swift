//
//  NotesStore.swift
//  PY-Surf
//
//  Catatan & highlight per halaman, dikelompokkan per workspace.
//  Disimpan sebagai JSON di Mac ini; bisa diekspor ke Markdown.
//

import AppKit
import Foundation
import Observation
import UniformTypeIdentifiers

struct PageHighlight: Codable, Identifiable, Hashable, Sendable {
    var id = UUID()
    var quote: String
    /// Sedikit teks sebelum kutipan, untuk membedakan kutipan yang muncul lebih dari sekali.
    var prefix: String
    var color: HighlightColor
    var createdAt = Date()
}

struct PageNote: Codable, Identifiable, Hashable, Sendable {
    var id = UUID()
    /// Alamat halaman tanpa #bagian.
    var key: String
    var url: String
    var title: String
    var doi: String
    var text: String = ""
    var highlights: [PageHighlight] = []
    var updatedAt = Date()

    var isEmpty: Bool { text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && highlights.isEmpty }
}

@MainActor
@Observable
final class NotesStore {
    /// Kunci: ID workspace.
    private(set) var byWorkspace: [String: [PageNote]] = [:]

    @ObservationIgnored private let fileURL = StorageLocation.file("notes.json")
    @ObservationIgnored private var saveTask: Task<Void, Never>?

    init() {
        if let data = try? Data(contentsOf: fileURL) {
            byWorkspace = (try? JSONDecoder().decode([String: [PageNote]].self, from: data)) ?? [:]
        }
    }

    static func key(for url: URL) -> String {
        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        components?.fragment = nil
        return components?.string ?? url.absoluteString
    }

    func notes(in workspace: UUID) -> [PageNote] {
        (byWorkspace[workspace.uuidString] ?? []).filter { !$0.isEmpty }
    }

    func note(for url: URL, workspace: UUID) -> PageNote? {
        let key = Self.key(for: url)
        return byWorkspace[workspace.uuidString]?.first { $0.key == key }
    }

    private func update(url: URL, title: String, doi: String, workspace: UUID, _ change: (inout PageNote) -> Void) {
        let key = Self.key(for: url)
        var list = byWorkspace[workspace.uuidString] ?? []
        if let index = list.firstIndex(where: { $0.key == key }) {
            if !title.isEmpty { list[index].title = title }
            if !doi.isEmpty { list[index].doi = doi }
            change(&list[index])
            list[index].updatedAt = Date()
        } else {
            var note = PageNote(key: key, url: url.absoluteString, title: title, doi: doi)
            change(&note)
            list.append(note)
        }
        list.removeAll { $0.isEmpty }
        byWorkspace[workspace.uuidString] = list
        scheduleSave()
    }

    func setText(_ text: String, page: URL, title: String, doi: String, workspace: UUID) {
        update(url: page, title: title, doi: doi, workspace: workspace) { $0.text = text }
    }

    func addHighlight(_ highlight: PageHighlight, page: URL, title: String, doi: String, workspace: UUID) {
        update(url: page, title: title, doi: doi, workspace: workspace) { $0.highlights.append(highlight) }
    }

    func removeHighlight(_ highlight: PageHighlight, page: URL, workspace: UUID) {
        update(url: page, title: "", doi: "", workspace: workspace) { note in
            note.highlights.removeAll { $0.id == highlight.id }
        }
    }

    func remove(_ note: PageNote, workspace: UUID) {
        byWorkspace[workspace.uuidString]?.removeAll { $0.id == note.id }
        scheduleSave()
    }

    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(1))
            guard !Task.isCancelled else { return }
            self?.saveNow()
        }
    }

    func saveNow() {
        guard let data = try? JSONEncoder().encode(byWorkspace) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    // MARK: - Ekspor Markdown

    func markdown(for workspace: Workspace, references: [Reference]) -> String {
        let date = Date().formatted(date: .long, time: .omitted)
        var lines = [
            "# \(tr("Catatan", "Notes")) — \(workspace.name)",
            "",
            "_\(tr("Diekspor dari PY-Surf", "Exported from PY-Surf")), \(date)_",
            "",
        ]
        for note in notes(in: workspace.id).sorted(by: { $0.updatedAt > $1.updatedAt }) {
            lines.append("## \(note.title.isEmpty ? note.url : note.title)")
            lines.append("")
            lines.append("<\(note.url)>")
            let match = references.first { ref in
                (!note.doi.isEmpty && ref.doi.lowercased() == note.doi.lowercased()) || ref.url == note.url
            }
            if let match {
                lines.append("")
                lines.append("**\(tr("Sitasi", "Citation")) (APA 7):** " + markdownCitation(CitationFormatter.apa(match)))
            }
            if !note.highlights.isEmpty {
                lines.append("")
                lines.append("### \(tr("Highlight", "Highlights"))")
                lines.append("")
                for highlight in note.highlights {
                    let quote = highlight.quote.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
                        .trimmingCharacters(in: .whitespaces)
                    lines.append("> \(quote)")
                    lines.append("")
                }
            }
            let text = note.text.trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty {
                lines.append("### \(tr("Catatan", "Notes"))")
                lines.append("")
                lines.append(text)
                lines.append("")
            }
            lines.append("---")
            lines.append("")
        }
        return lines.joined(separator: "\n")
    }

    private func markdownCitation(_ text: CitationText) -> String {
        text.segments.map { $0.italic ? "*\($0.text)*" : $0.text }.joined()
    }

    func exportMarkdown(for workspace: Workspace, references: [Reference]) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = PDFLibrary.sanitize("\(tr("Catatan", "Notes")) \(workspace.name)") + ".md"
        panel.allowedContentTypes = [UTType(filenameExtension: "md") ?? .plainText]
        panel.canCreateDirectories = true
        let content = markdown(for: workspace, references: references)
        guard panel.runModal() == .OK, let url = panel.url else { return }
        try? content.write(to: url, atomically: true, encoding: .utf8)
    }
}
