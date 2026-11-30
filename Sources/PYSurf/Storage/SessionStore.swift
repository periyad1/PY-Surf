//
//  SessionStore.swift
//  PY-Surf
//
//  Menyimpan tab jendela utama agar dipulihkan saat PY-Surf dibuka lagi,
//  termasuk setelah crash. Jendela private tidak pernah disimpan.
//

import Foundation

struct Session: Codable {
    var urls: [URL]
    var selectedIndex: Int
    /// Judul tab (sejak 0.3.0), agar tab yang belum dimuat tetap berjudul.
    var titles: [String]?
}

enum SessionStore {
    private static let fileURL = StorageLocation.file("session.json")

    static func load() -> Session? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return try? JSONDecoder().decode(Session.self, from: data)
    }

    static func save(_ session: Session) {
        guard let data = try? JSONEncoder().encode(session) else { return }
        try? data.write(to: fileURL, options: .atomic)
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
