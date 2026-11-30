//
//  HistoryStore.swift
//  PY-Surf
//
//  Riwayat penjelajahan sederhana, disimpan sebagai JSON di
//  Application Support (di dalam container sandbox aplikasi).
//  Fase berikutnya: pindah ke SwiftData/SQLite dan dipakai
//  untuk saran address bar.
//

import Foundation
import Observation

struct HistoryEntry: Codable, Identifiable, Hashable {
    var id = UUID()
    let url: URL
    let title: String
    let visitedAt: Date
}

@MainActor
@Observable
final class HistoryStore {
    static let shared = HistoryStore()

    private(set) var entries: [HistoryEntry] = []

    @ObservationIgnored private let fileURL: URL
    @ObservationIgnored private let maxEntries = 5_000

    private init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let folder = support.appendingPathComponent("PY-Surf", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        fileURL = folder.appendingPathComponent("history.json")
        load()
    }

    func record(url: URL, title: String) {
        guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else { return }

        entries.insert(HistoryEntry(url: url, title: title, visitedAt: .now), at: 0)
        if entries.count > maxEntries {
            entries.removeLast(entries.count - maxEntries)
        }
        save()
    }

    func clear() {
        entries.removeAll()
        save()
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        entries = (try? JSONDecoder().decode([HistoryEntry].self, from: data)) ?? []
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(entries) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
