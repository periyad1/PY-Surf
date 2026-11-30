//
//  HistoryStore.swift
//  PY-Surf
//
//  Riwayat penjelajahan, disimpan sebagai JSON di Application Support
//  (di dalam container sandbox aplikasi). Dipakai oleh jendela Riwayat (⌘Y)
//  dan saran address bar. Jendela private tidak pernah dicatat.
//

import Foundation
import Observation

struct HistoryEntry: Codable, Identifiable, Hashable {
    var id = UUID()
    let url: URL
    var title: String
    var visitedAt: Date
}

@MainActor
@Observable
final class HistoryStore {
    static let shared = HistoryStore()

    private(set) var entries: [HistoryEntry] = []

    @ObservationIgnored private let fileURL = StorageLocation.file("history.json")
    @ObservationIgnored private let maxEntries = 10_000
    @ObservationIgnored private var saveTask: Task<Void, Never>?

    private init() {
        load()
    }

    func record(url: URL, title: String) {
        guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else { return }

        // Muat ulang halaman yang sama dalam 1 menit: perbarui saja, jangan dobel.
        if let first = entries.first, first.url == url, Date().timeIntervalSince(first.visitedAt) < 60 {
            entries[0].title = title.isEmpty ? first.title : title
            entries[0].visitedAt = .now
        } else {
            entries.insert(HistoryEntry(url: url, title: title, visitedAt: .now), at: 0)
            if entries.count > maxEntries {
                entries.removeLast(entries.count - maxEntries)
            }
        }
        scheduleSave()
    }

    func remove(_ entry: HistoryEntry) {
        entries.removeAll { $0.id == entry.id }
        scheduleSave()
    }

    /// Hapus semua kunjungan ke alamat ini.
    func removeAll(url: URL) {
        entries.removeAll { $0.url == url }
        scheduleSave()
    }

    /// Hapus riwayat sejak tanggal tertentu (nil = semua).
    func clear(since date: Date? = nil) {
        if let date {
            entries.removeAll { $0.visitedAt >= date }
        } else {
            entries.removeAll()
        }
        scheduleSave()
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        entries = (try? JSONDecoder().decode([HistoryEntry].self, from: data)) ?? []
    }

    /// Simpan sesaat setelah perubahan terakhir, supaya tidak menulis file di setiap halaman.
    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            self?.saveNow()
        }
    }

    func saveNow() {
        guard let data = try? JSONEncoder().encode(entries) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
