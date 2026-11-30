//
//  BookmarkStore.swift
//  PY-Surf
//
//  Bookmark sederhana, disimpan sebagai JSON di Application Support.
//

import Foundation
import Observation

struct Bookmark: Codable, Identifiable, Hashable {
    var id = UUID()
    let url: URL
    var title: String
    var addedAt = Date()

    var displayTitle: String {
        title.isEmpty ? (url.host() ?? url.absoluteString) : title
    }
}

@MainActor
@Observable
final class BookmarkStore {
    private(set) var items: [Bookmark] = []

    @ObservationIgnored private let fileURL = StorageLocation.file("bookmarks.json")

    init() {
        if let data = try? Data(contentsOf: fileURL) {
            items = (try? JSONDecoder().decode([Bookmark].self, from: data)) ?? []
        }
    }

    func contains(_ url: URL) -> Bool {
        items.contains { $0.url == url }
    }

    func toggle(url: URL, title: String) {
        if let index = items.firstIndex(where: { $0.url == url }) {
            items.remove(at: index)
        } else {
            items.append(Bookmark(url: url, title: title))
        }
        save()
    }

    func remove(_ bookmark: Bookmark) {
        items.removeAll { $0.id == bookmark.id }
        save()
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(items) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
