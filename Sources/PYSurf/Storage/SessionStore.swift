//
//  SessionStore.swift
//  PY-Surf
//
//  Menyimpan tab tiap workspace agar dipulihkan saat PY-Surf dibuka lagi,
//  termasuk setelah crash. Jendela private tidak pernah disimpan.
//

import Foundation

struct Session: Codable {
    var urls: [URL]
    var selectedIndex: Int
    /// Judul tab (sejak 0.3.0), agar tab yang belum dimuat tetap berjudul.
    var titles: [String]?
    /// Tab yang disematkan (sejak 1.0); tetap ada sampai sematannya dilepas.
    var pinned: [Bool]?
}

enum SessionStore {
    /// Berkas sesi sebelum ada workspace (0.1–0.3); dipindahkan ke workspace pertama.
    static let legacyFileURL = StorageLocation.file("session.json")

    static func fileURL(for workspace: UUID?) -> URL {
        guard let workspace else { return legacyFileURL }
        return StorageLocation.file("session-\(workspace.uuidString).json")
    }

    static func load(workspace: UUID?) -> Session? {
        guard let data = try? Data(contentsOf: fileURL(for: workspace)) else { return nil }
        return try? JSONDecoder().decode(Session.self, from: data)
    }

    static func save(_ session: Session, workspace: UUID?) {
        guard let data = try? JSONEncoder().encode(session) else { return }
        try? data.write(to: fileURL(for: workspace), options: .atomic)
    }

    static func delete(workspace: UUID) {
        try? FileManager.default.removeItem(at: fileURL(for: workspace))
    }
}

/// Folder data PY-Surf di Application Support (di dalam container sandbox).
enum StorageLocation {
    static let folder: URL = {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let folder = support.appendingPathComponent("PY-Surf", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }()

    static func file(_ name: String) -> URL {
        folder.appendingPathComponent(name)
    }
}
