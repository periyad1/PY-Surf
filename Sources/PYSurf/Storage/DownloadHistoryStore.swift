//
//  DownloadHistoryStore.swift
//  PY-Surf
//
//  Riwayat unduhan permanen (JSON di Application Support).
//  Unduhan dari jendela private tidak dicatat.
//

import Foundation
import Observation

struct DownloadRecord: Codable, Identifiable, Hashable {
    var id = UUID()
    let filename: String
    /// Lokasi file di disk (kosong jika unduhan gagal).
    let path: String?
    let sourceURL: URL?
    let date: Date
    /// nil = berhasil; selain itu alasan gagal.
    let failure: String?

    var fileURL: URL? { path.map { URL(fileURLWithPath: $0) } }
    var succeeded: Bool { failure == nil }
}

@MainActor
@Observable
final class DownloadHistoryStore {
    private(set) var records: [DownloadRecord] = []

    @ObservationIgnored private let fileURL = StorageLocation.file("downloads.json")
    @ObservationIgnored private let maxRecords = 2_000

    init() {
        if let data = try? Data(contentsOf: fileURL) {
            records = (try? JSONDecoder().decode([DownloadRecord].self, from: data)) ?? []
        }
    }

    func add(filename: String, fileURL: URL?, sourceURL: URL?, failure: String? = nil) {
        let record = DownloadRecord(
            filename: filename,
            path: fileURL?.path,
            sourceURL: sourceURL,
            date: .now,
            failure: failure
        )
        records.insert(record, at: 0)
        if records.count > maxRecords {
            records.removeLast(records.count - maxRecords)
        }
        save()
    }

    func remove(_ record: DownloadRecord) {
        records.removeAll { $0.id == record.id }
        save()
    }

    func clear() {
        records.removeAll()
        save()
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(records) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
