//
//  DownloadHistoryView.swift
//  PY-Surf
//
//  Jendela "Riwayat Unduhan" (⌥⌘L): semua unduhan yang pernah dilakukan
//  (kecuali dari jendela private), bisa dicari, dibuka, ditampilkan di Finder,
//  atau dihapus dari riwayat. Menghapus dari riwayat tidak menghapus file.
//

import AppKit
import SwiftUI

struct DownloadHistoryView: View {
    var history: DownloadHistoryStore

    @State private var query = ""
    @State private var confirmClear = false

    private var filtered: [DownloadRecord] {
        let text = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !text.isEmpty else { return history.records }
        return history.records.filter {
            $0.filename.lowercased().contains(text)
                || ($0.sourceURL?.absoluteString.lowercased().contains(text) ?? false)
        }
    }

    var body: some View {
        Group {
            if history.records.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "arrow.down.circle")
                        .font(.system(size: 40))
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                    Text(tr("Belum ada riwayat unduhan", "No download history yet"))
                        .font(.headline)
                    Text(tr("File yang Anda unduh di PY-Surf akan muncul di sini. Unduhan dari jendela private tidak dicatat.",
                            "Files you download in PY-Surf will appear here. Downloads from private windows aren't recorded."))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 360)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if filtered.isEmpty {
                Text(tr("Tidak ada yang cocok dengan “\(query)”.", "Nothing matches “\(query)”."))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(filtered) { record in
                        DownloadHistoryRow(record: record, history: history)
                    }
                }
                .listStyle(.inset(alternatesRowBackgrounds: true))
            }
        }
        .frame(minWidth: 560, minHeight: 380)
        .navigationTitle(tr("Riwayat Unduhan", "Download History"))
        .searchable(text: $query, placement: .toolbar, prompt: tr("Cari nama file atau situs", "Search file name or site"))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    NSWorkspace.shared.open(DownloadManager.downloadsFolder)
                } label: {
                    Label(tr("Buka Folder Downloads", "Open Downloads Folder"), systemImage: "folder")
                }
                .help(tr("Buka Folder Downloads", "Open Downloads Folder"))
            }
            ToolbarItem(placement: .primaryAction) {
                Button {
                    confirmClear = true
                } label: {
                    Label(tr("Hapus Riwayat", "Clear History"), systemImage: "trash")
                }
                .help(tr("Hapus semua riwayat (file tidak ikut terhapus)", "Clear all history (files aren't deleted)"))
                .disabled(history.records.isEmpty)
            }
        }
        .confirmationDialog(
            tr("Hapus semua riwayat unduhan?", "Clear all download history?"),
            isPresented: $confirmClear
        ) {
            Button(tr("Hapus Riwayat", "Clear History"), role: .destructive) { history.clear() }
            Button(tr("Batal", "Cancel"), role: .cancel) {}
        } message: {
            Text(tr("File di folder Downloads tidak ikut terhapus.", "Files in your Downloads folder aren't deleted."))
        }
    }
}

private struct DownloadHistoryRow: View {
    let record: DownloadRecord
    var history: DownloadHistoryStore

    private var fileExists: Bool {
        guard let path = record.path else { return false }
        return FileManager.default.fileExists(atPath: path)
    }

    private var detail: String {
        var parts: [String] = []
        if let host = record.sourceURL?.host() { parts.append(host) }
        parts.append(record.date.formatted(date: .abbreviated, time: .shortened))
        if let failure = record.failure {
            parts.append(tr("Gagal: ", "Failed: ") + failure)
        } else if !fileExists {
            parts.append(tr("File sudah dipindah atau dihapus", "File was moved or deleted"))
        } else if let path = record.path,
                  let size = (try? FileManager.default.attributesOfItem(atPath: path)[.size]) as? Int64 {
            parts.append(ByteCountFormatter.string(fromByteCount: size, countStyle: .file))
        }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: record.succeeded ? (fileExists ? "doc" : "doc.badge.ellipsis") : "exclamationmark.triangle")
                .font(.title2)
                .foregroundStyle(record.succeeded ? Color.secondary : Color.orange)
                .frame(width: 28)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(record.filename)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)

            if fileExists, let url = record.fileURL {
                Button {
                    NSWorkspace.shared.open(url)
                } label: {
                    Image(systemName: "arrow.up.forward.app")
                }
                .buttonStyle(.borderless)
                .help(tr("Buka", "Open"))
                .accessibilityLabel(tr("Buka ", "Open ") + record.filename)

                Button {
                    NSWorkspace.shared.activateFileViewerSelecting([url])
                } label: {
                    Image(systemName: "magnifyingglass")
                }
                .buttonStyle(.borderless)
                .help(tr("Tampilkan di Finder", "Show in Finder"))
                .accessibilityLabel(tr("Tampilkan di Finder: ", "Show in Finder: ") + record.filename)
            }

            Button {
                history.remove(record)
            } label: {
                Image(systemName: "xmark")
            }
            .buttonStyle(.borderless)
            .help(tr("Hapus dari riwayat", "Remove from history"))
            .accessibilityLabel(tr("Hapus dari riwayat: ", "Remove from history: ") + record.filename)
        }
        .padding(.vertical, 4)
        .contextMenu {
            if fileExists, let url = record.fileURL {
                Button(tr("Buka", "Open")) { NSWorkspace.shared.open(url) }
                Button(tr("Tampilkan di Finder", "Show in Finder")) { NSWorkspace.shared.activateFileViewerSelecting([url]) }
            }
            if let source = record.sourceURL {
                Button(tr("Salin Alamat Sumber", "Copy Source Address")) {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(source.absoluteString, forType: .string)
                }
            }
            Divider()
            Button(tr("Hapus dari Riwayat", "Remove from History"), role: .destructive) { history.remove(record) }
        }
    }
}
