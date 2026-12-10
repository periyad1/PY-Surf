//
//  ReadingStatus.swift
//  PY-Surf
//
//  Antrean baca (1.6): setiap referensi bisa diberi status Akan dibaca → Sedang dibaca →
//  Sudah dibaca → Dikutip, plus ringkasan singkat. Membantu mengelola puluhan paper
//  untuk tinjauan pustaka atau disertasi. Disimpan bersama referensinya.
//

import AppKit
import SwiftUI

enum ReadingStatus: String, Codable, CaseIterable, Identifiable, Sendable {
    case toRead, reading, read, cited

    var id: String { rawValue }

    @MainActor var title: String {
        switch self {
        case .toRead: return tr("Akan dibaca", "To read")
        case .reading: return tr("Sedang dibaca", "Reading")
        case .read: return tr("Sudah dibaca", "Read")
        case .cited: return tr("Dikutip", "Cited")
        }
    }

    var symbol: String {
        switch self {
        case .toRead: return "bookmark"
        case .reading: return "book"
        case .read: return "checkmark.circle"
        case .cited: return "quote.bubble.fill"
        }
    }

    var color: Color {
        switch self {
        case .toRead: return .secondary
        case .reading: return .orange
        case .read: return .green
        case .cited: return .blue
        }
    }
}

/// Saringan di jendela Referensi.
enum ReadingFilter: Hashable {
    case all
    case unset
    case status(ReadingStatus)

    func matches(_ ref: Reference) -> Bool {
        switch self {
        case .all: return true
        case .unset: return ref.readingStatus == nil
        case .status(let status): return ref.readingStatus == status
        }
    }
}

extension ReferenceStore {
    func setStatus(_ status: ReadingStatus?, for ref: Reference, in workspace: UUID) {
        var updated = ref
        updated.readingStatus = status
        add(updated, to: workspace)
    }

    func setSummary(_ summary: String?, for ref: Reference, in workspace: UUID) {
        var updated = ref
        let trimmed = summary?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        updated.summary = trimmed.isEmpty ? nil : trimmed
        add(updated, to: workspace)
    }

    /// Minta ringkasan lewat jendela kecil.
    func editSummary(for ref: Reference, in workspace: UUID) {
        let alert = NSAlert()
        alert.messageText = tr("Ringkasan", "Summary")
        alert.informativeText = ref.title
        let field = NSTextView(frame: NSRect(x: 0, y: 0, width: 380, height: 120))
        field.string = ref.summary ?? ""
        field.font = .systemFont(ofSize: 13)
        field.isRichText = false
        let scroll = NSScrollView(frame: field.frame)
        scroll.documentView = field
        scroll.hasVerticalScroller = true
        scroll.borderType = .bezelBorder
        alert.accessoryView = scroll
        alert.addButton(withTitle: tr("Simpan", "Save"))
        alert.addButton(withTitle: tr("Batal", "Cancel"))
        alert.window.initialFirstResponder = field
        if alert.runModal() == .alertFirstButtonReturn {
            setSummary(field.string, for: ref, in: workspace)
        }
    }
}

/// Tombol status di setiap baris referensi.
struct ReadingStatusMenu: View {
    let reference: Reference
    let store: ReferenceStore
    let workspaceID: UUID

    var body: some View {
        Menu {
            ForEach(ReadingStatus.allCases) { status in
                Button {
                    store.setStatus(status, for: reference, in: workspaceID)
                } label: {
                    Label(status.title, systemImage: reference.readingStatus == status ? "checkmark" : status.symbol)
                }
            }
            if reference.readingStatus != nil {
                Divider()
                Button(tr("Hapus status", "Clear status")) { store.setStatus(nil, for: reference, in: workspaceID) }
            }
            Divider()
            Button(reference.summary == nil ? tr("Tulis Ringkasan…", "Write Summary…") : tr("Ubah Ringkasan…", "Edit Summary…")) {
                store.editSummary(for: reference, in: workspaceID)
            }
        } label: {
            Image(systemName: reference.readingStatus?.symbol ?? "circle.dashed")
                .foregroundStyle(reference.readingStatus?.color ?? .secondary)
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .help(reference.readingStatus?.title ?? tr("Beri status baca", "Set reading status"))
        .accessibilityLabel(tr("Status baca: ", "Reading status: ") + (reference.readingStatus?.title ?? tr("belum ada", "none")))
    }
}
