//
//  BookmarkStore.swift
//  PY-Surf
//
//  Bookmark dengan kategori (mis. "Jurnal", "Basis Data", "Kampus"),
//  disimpan sebagai JSON di Application Support.
//  Bookmark tanpa kategori masuk "Tanpa Kategori".
//

import Foundation
import Observation

struct Bookmark: Codable, Identifiable, Hashable {
    var id = UUID()
    let url: URL
    var title: String
    var addedAt = Date()
    /// Nama kategori; nil = tanpa kategori. (Bookmark dari versi lama otomatis nil.)
    var folder: String?

    var displayTitle: String {
        title.isEmpty ? (url.host() ?? url.absoluteString) : title
    }
}

@MainActor
@Observable
final class BookmarkStore {
    private(set) var items: [Bookmark] = []
    /// Urutan kategori (termasuk yang masih kosong).
    private(set) var folders: [String] = []

    /// Kategori terakhir yang dipakai saat menambah bookmark.
    var lastFolder: String? = nil {
        didSet { UserDefaults.standard.set(lastFolder, forKey: "bookmarkLastFolder") }
    }

    @ObservationIgnored private let fileURL = StorageLocation.file("bookmarks.json")
    @ObservationIgnored private let foldersURL = StorageLocation.file("bookmark-folders.json")

    init() {
        if let data = try? Data(contentsOf: fileURL) {
            items = (try? JSONDecoder().decode([Bookmark].self, from: data)) ?? []
        }
        if let data = try? Data(contentsOf: foldersURL) {
            folders = (try? JSONDecoder().decode([String].self, from: data)) ?? []
        }
        // Kategori yang dipakai bookmark tetapi belum terdaftar (mis. dari cadangan lama).
        for name in items.compactMap(\.folder) where !folders.contains(name) {
            folders.append(name)
        }
        let saved = UserDefaults.standard.string(forKey: "bookmarkLastFolder")
        lastFolder = saved.flatMap { folders.contains($0) ? $0 : nil }
    }

    // MARK: - Bookmark

    func contains(_ url: URL) -> Bool {
        items.contains { $0.url == url }
    }

    func bookmark(for url: URL) -> Bookmark? {
        items.first { $0.url == url }
    }

    /// Bookmark dalam satu kategori (nil = tanpa kategori), sesuai urutan ditambahkan.
    func items(in folder: String?) -> [Bookmark] {
        items.filter { $0.folder == folder }
    }

    var hasUncategorized: Bool { items.contains { $0.folder == nil } }

    /// ⌘D: tambah ke kategori terakhir dipakai, atau hapus jika sudah ada.
    func toggle(url: URL, title: String) {
        if let index = items.firstIndex(where: { $0.url == url }) {
            items.remove(at: index)
        } else {
            items.append(Bookmark(url: url, title: title, folder: lastFolder))
        }
        save()
    }

    func add(url: URL, title: String, folder: String?) {
        guard !contains(url) else { return }
        items.append(Bookmark(url: url, title: title, folder: folder))
        save()
    }

    func update(_ bookmark: Bookmark, title: String, folder: String?) {
        guard let index = items.firstIndex(where: { $0.id == bookmark.id }) else { return }
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        items[index].title = trimmed
        items[index].folder = folder
        if let folder, !folders.contains(folder) { folders.append(folder) }
        lastFolder = folder
        save()
    }

    func move(_ bookmark: Bookmark, to folder: String?) {
        guard let index = items.firstIndex(where: { $0.id == bookmark.id }) else { return }
        items[index].folder = folder
        save()
    }

    /// Tambah banyak bookmark sekaligus (yang sudah ada dilewati). Mengembalikan jumlah yang ditambahkan.
    @discardableResult
    func importItems(_ entries: [(url: URL, title: String, folder: String?)]) -> Int {
        var known = Set(items.map(\.url.absoluteString))
        var added = 0
        for entry in entries where known.insert(entry.url.absoluteString).inserted {
            let cleaned = entry.folder.map { BookmarkStore.cleanName($0) } ?? ""
            let folder: String? = cleaned.isEmpty ? nil : cleaned
            if let folder, !folders.contains(folder) { folders.append(folder) }
            items.append(Bookmark(url: entry.url, title: entry.title, folder: folder))
            added += 1
        }
        if added > 0 { save() }
        return added
    }

    func remove(_ bookmark: Bookmark) {
        items.removeAll { $0.id == bookmark.id }
        save()
    }

    // MARK: - Kategori

    static func cleanName(_ name: String) -> String {
        String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(60))
    }

    /// Buat kategori baru; mengembalikan nama yang dipakai (nil jika kosong).
    @discardableResult
    func addFolder(_ name: String) -> String? {
        let clean = Self.cleanName(name)
        guard !clean.isEmpty else { return nil }
        if !folders.contains(clean) {
            folders.append(clean)
            save()
        }
        return clean
    }

    func renameFolder(_ old: String, to new: String) {
        let clean = Self.cleanName(new)
        guard !clean.isEmpty, clean != old, let index = folders.firstIndex(of: old) else { return }
        if folders.contains(clean) {
            folders.remove(at: index)   // digabung ke kategori yang sudah ada
        } else {
            folders[index] = clean
        }
        for i in items.indices where items[i].folder == old { items[i].folder = clean }
        if lastFolder == old { lastFolder = clean }
        save()
    }

    /// Hapus kategori; bookmark di dalamnya pindah ke "Tanpa Kategori" (tidak ikut terhapus).
    func deleteFolder(_ name: String) {
        folders.removeAll { $0 == name }
        for i in items.indices where items[i].folder == name { items[i].folder = nil }
        if lastFolder == name { lastFolder = nil }
        save()
    }

    func moveFolder(_ name: String, by offset: Int) {
        guard let index = folders.firstIndex(of: name) else { return }
        let target = index + offset
        guard folders.indices.contains(target) else { return }
        folders.swapAt(index, target)
        save()
    }

    // MARK: - Simpan

    private func save() {
        if let data = try? JSONEncoder().encode(items) {
            try? data.write(to: fileURL, options: .atomic)
        }
        if let data = try? JSONEncoder().encode(folders) {
            try? data.write(to: foldersURL, options: .atomic)
        }
    }
}

extension BookmarkStore {
    /// Judul tampilan kategori (nil = "Tanpa Kategori").
    static func title(of folder: String?) -> String {
        folder ?? tr("Tanpa Kategori", "Uncategorized")
    }
}
