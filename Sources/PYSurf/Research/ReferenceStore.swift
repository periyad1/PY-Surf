//
//  ReferenceStore.swift
//  PY-Surf
//
//  Daftar referensi per workspace, disimpan sebagai JSON di Mac ini.
//

import AppKit
import Foundation
import Observation
import UniformTypeIdentifiers

@MainActor
@Observable
final class ReferenceStore {
    /// Kunci: ID workspace.
    private(set) var byWorkspace: [String: [Reference]] = [:]

    /// Gaya sitasi terakhir yang dipilih pengguna.
    var preferredStyle: CitationStyle {
        didSet { UserDefaults.standard.set(preferredStyle.rawValue, forKey: "citationStyle") }
    }

    @ObservationIgnored private let fileURL = StorageLocation.file("references.json")

    init() {
        preferredStyle = CitationStyle(rawValue: UserDefaults.standard.string(forKey: "citationStyle") ?? "") ?? .apa
        if let data = try? Data(contentsOf: fileURL) {
            byWorkspace = (try? JSONDecoder().decode([String: [Reference]].self, from: data)) ?? [:]
        }
    }

    func references(for workspace: UUID) -> [Reference] {
        byWorkspace[workspace.uuidString] ?? []
    }

    func contains(_ ref: Reference, in workspace: UUID) -> Bool {
        references(for: workspace).contains { $0.dedupeKey == ref.dedupeKey }
    }

    /// Tambah ke workspace; referensi yang sama (DOI/alamat) diperbarui, bukan dobel.
    func add(_ ref: Reference, to workspace: UUID) {
        var list = references(for: workspace)
        if let index = list.firstIndex(where: { $0.dedupeKey == ref.dedupeKey }) {
            var updated = ref
            updated.id = list[index].id
            updated.addedAt = list[index].addedAt
            if updated.pdfFile == nil { updated.pdfFile = list[index].pdfFile }
            list[index] = updated
        } else {
            list.append(ref)
        }
        byWorkspace[workspace.uuidString] = list
        save()
    }

    func remove(_ ref: Reference, from workspace: UUID) {
        byWorkspace[workspace.uuidString]?.removeAll { $0.id == ref.id }
        save()
    }

    func removeAll(in workspace: UUID) {
        byWorkspace[workspace.uuidString] = nil
        save()
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(byWorkspace) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    // MARK: - Salin & ekspor

    /// Salin sitasi: teks biasa + HTML (agar huruf miring ikut saat ditempel ke Word).
    static func copy(_ text: CitationText, formatted: Bool) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        if formatted {
            pasteboard.setString(text.html, forType: .html)
        }
        pasteboard.setString(text.plain, forType: .string)
    }

    /// Simpan berkas .bib atau .ris lewat panel Simpan.
    static func export(_ refs: [Reference], style: CitationStyle, suggestedName: String, from window: NSWindow?) {
        guard style == .bibtex || style == .ris, !refs.isEmpty else { return }
        let panel = NSSavePanel()
        let ext = style == .bibtex ? "bib" : "ris"
        panel.nameFieldStringValue = "\(suggestedName).\(ext)"
        panel.allowedContentTypes = [UTType(filenameExtension: ext) ?? .plainText]
        panel.canCreateDirectories = true
        let content = CitationFormatter.bibliography(refs, style: style).plain + "\n"

        let write: (NSApplication.ModalResponse) -> Void = { response in
            guard response == .OK, let url = panel.url else { return }
            try? content.write(to: url, atomically: true, encoding: .utf8)
        }
        if let window {
            panel.beginSheetModal(for: window, completionHandler: write)
        } else {
            write(panel.runModal())
        }
    }
}
