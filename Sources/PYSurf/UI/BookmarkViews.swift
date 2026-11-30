//
//  BookmarkViews.swift
//  PY-Surf
//
//  - BookmarkEditor: popover dari tombol ☆ (judul + kategori).
//  - BookmarksWindow: jendela "Kelola Bookmark" (⌥⌘B) dengan daftar kategori,
//    pencarian, pindah kategori (juga dengan seret ke kategori), ubah nama, hapus.
//

import AppKit
import SwiftUI

// MARK: - Pilih kategori (dipakai bersama)

struct BookmarkFolderPicker: View {
    var store: BookmarkStore
    @Binding var folder: String?
    @State private var creating = false
    @State private var newName = ""

    var body: some View {
        if creating {
            HStack {
                TextField(tr("Nama kategori baru", "New category name"), text: $newName)
                    .onSubmit(create)
                Button(tr("Buat", "Create"), action: create)
                    .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
                Button(tr("Batal", "Cancel")) { creating = false }
            }
        } else {
            Picker(tr("Kategori", "Category"), selection: $folder) {
                Text(BookmarkStore.title(of: nil)).tag(String?.none)
                if !store.folders.isEmpty { Divider() }
                ForEach(store.folders, id: \.self) { name in
                    Text(name).tag(Optional(name))
                }
            }
            Button(tr("Kategori Baru…", "New Category…")) {
                newName = ""
                creating = true
            }
            .controlSize(.small)
        }
    }

    private func create() {
        if let name = store.addFolder(newName) { folder = name }
        creating = false
    }
}

// MARK: - Popover ☆

struct BookmarkEditor: View {
    var store: BookmarkStore
    let bookmark: Bookmark
    var onClose: () -> Void

    @State private var title = ""
    @State private var folder: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(tr("Bookmark Ditambahkan", "Bookmark Added"), systemImage: "star.fill")
                .font(.headline)
                .foregroundStyle(.yellow)
            Form {
                TextField(tr("Judul", "Title"), text: $title)
                BookmarkFolderPicker(store: store, folder: $folder)
            }
            .formStyle(.columns)
            HStack {
                Button(tr("Hapus Bookmark", "Remove Bookmark"), role: .destructive) {
                    store.remove(bookmark)
                    onClose()
                }
                Spacer()
                Button(tr("Selesai", "Done")) {
                    store.update(bookmark, title: title, folder: folder)
                    onClose()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(14)
        .frame(width: 340)
        .onAppear {
            title = bookmark.title
            folder = bookmark.folder
        }
        .onDisappear {
            // Ditutup dengan klik di luar: simpan juga perubahan.
            if store.contains(bookmark.url), title != bookmark.title || folder != bookmark.folder {
                store.update(bookmark, title: title, folder: folder)
            }
        }
    }
}

// MARK: - Jendela Kelola Bookmark

struct BookmarksWindow: View {
    var store: BookmarkStore
    var openURL: (URL) -> Void

    private enum Selection: Hashable {
        case all
        case uncategorized
        case folder(String)
    }

    @State private var selection: Selection? = .all
    @State private var query = ""
    @State private var renaming: String?
    @State private var renameText = ""
    @State private var creating = false
    @State private var newName = ""
    @State private var editing: Bookmark?

    private var shown: [Bookmark] {
        var list: [Bookmark]
        switch selection ?? .all {
        case .all: list = store.items
        case .uncategorized: list = store.items(in: nil)
        case .folder(let name): list = store.items(in: name)
        }
        let terms = WorkspaceSearch.terms(of: query)
        if !terms.isEmpty {
            list = list.filter { WorkspaceSearch.matches(terms, in: $0.title, $0.url.absoluteString, $0.folder ?? "") }
        }
        return list
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                row(tr("Semua Bookmark", "All Bookmarks"), icon: "star", count: store.items.count)
                    .tag(Selection.all)
                row(BookmarkStore.title(of: nil), icon: "tray", count: store.items(in: nil).count)
                    .tag(Selection.uncategorized)
                    .dropDestination(for: String.self) { ids, _ in drop(ids, into: nil) }

                Section(tr("Kategori", "Categories")) {
                    ForEach(store.folders, id: \.self) { name in
                        row(name, icon: "folder", count: store.items(in: name).count)
                            .tag(Selection.folder(name))
                            .dropDestination(for: String.self) { ids, _ in drop(ids, into: name) }
                            .contextMenu {
                                Button(tr("Ganti Nama…", "Rename…")) {
                                    renameText = name
                                    renaming = name
                                }
                                Button(tr("Naikkan", "Move Up")) { store.moveFolder(name, by: -1) }
                                Button(tr("Turunkan", "Move Down")) { store.moveFolder(name, by: 1) }
                                Divider()
                                Button(tr("Buka Semua di Tab Baru", "Open All in New Tabs")) {
                                    store.items(in: name).forEach { openURL($0.url) }
                                }
                                Divider()
                                Button(tr("Hapus Kategori", "Delete Category"), role: .destructive) {
                                    if selection == .folder(name) { selection = .all }
                                    store.deleteFolder(name)
                                }
                            }
                    }
                }
            }
            .navigationSplitViewColumnWidth(min: 190, ideal: 220)
            .safeAreaInset(edge: .bottom) {
                Button {
                    newName = ""
                    creating = true
                } label: {
                    Label(tr("Kategori Baru", "New Category"), systemImage: "plus")
                }
                .buttonStyle(.borderless)
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        } detail: {
            detail
        }
        .searchable(text: $query, placement: .toolbar, prompt: tr("Cari bookmark", "Search bookmarks"))
        .navigationTitle(tr("Bookmark", "Bookmarks"))
        .frame(minWidth: 680, minHeight: 420)
        .alert(tr("Kategori Baru", "New Category"), isPresented: $creating) {
            TextField(tr("Nama kategori", "Category name"), text: $newName)
            Button(tr("Buat", "Create")) {
                if let name = store.addFolder(newName) { selection = .folder(name) }
            }
            Button(tr("Batal", "Cancel"), role: .cancel) {}
        } message: {
            Text(tr("Mis. Jurnal, Basis Data, Kampus, Alat Bantu Menulis", "E.g. Journals, Databases, University, Writing Tools"))
        }
        .alert(tr("Ganti Nama Kategori", "Rename Category"), isPresented: Binding(
            get: { renaming != nil },
            set: { if !$0 { renaming = nil } }
        )) {
            TextField(tr("Nama kategori", "Category name"), text: $renameText)
            Button(tr("Simpan", "Save")) {
                if let old = renaming {
                    store.renameFolder(old, to: renameText)
                    let clean = BookmarkStore.cleanName(renameText)
                    if selection == .folder(old), !clean.isEmpty { selection = .folder(clean) }
                }
                renaming = nil
            }
            Button(tr("Batal", "Cancel"), role: .cancel) { renaming = nil }
        }
        .sheet(item: $editing) { bookmark in
            BookmarkEditSheet(store: store, bookmark: bookmark)
        }
    }

    @ViewBuilder
    private var detail: some View {
        if shown.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "star")
                    .font(.system(size: 36))
                    .foregroundStyle(.tertiary)
                Text(query.isEmpty
                     ? tr("Belum ada bookmark di sini. Tekan ⌘D atau ☆ di address bar untuk menambah, lalu pilih kategorinya.",
                          "No bookmarks here yet. Press ⌘D or ☆ in the address bar to add one, then choose its category.")
                     : tr("Tidak ditemukan.", "Nothing found."))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 360)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            List {
                ForEach(shown) { bookmark in
                    bookmarkRow(bookmark)
                }
            }
        }
    }

    private func bookmarkRow(_ bookmark: Bookmark) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "globe")
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(bookmark.displayTitle).lineLimit(1)
                Text(SuggestionEngine.displayAddress(bookmark.url))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            if selection == .all, let folder = bookmark.folder {
                Text(folder)
                    .font(.caption)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(.quaternary))
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { openURL(bookmark.url) }
        .draggable(bookmark.id.uuidString)
        .help(tr("Klik dua kali untuk membuka. Seret ke kategori di kiri untuk memindahkan.",
                 "Double-click to open. Drag onto a category on the left to move it."))
        .contextMenu {
            Button(tr("Buka", "Open")) { openURL(bookmark.url) }
            Button(tr("Ubah…", "Edit…")) { editing = bookmark }
            Menu(tr("Pindahkan ke", "Move To")) {
                Button(BookmarkStore.title(of: nil)) { store.move(bookmark, to: nil) }
                    .disabled(bookmark.folder == nil)
                Divider()
                ForEach(store.folders, id: \.self) { name in
                    Button(name) { store.move(bookmark, to: name) }
                        .disabled(bookmark.folder == name)
                }
            }
            Button(tr("Salin Alamat", "Copy Address")) { AddressClipboard.copy(bookmark.url.absoluteString) }
            Divider()
            Button(tr("Hapus", "Delete"), role: .destructive) { store.remove(bookmark) }
        }
    }

    private func row(_ title: String, icon: String, count: Int) -> some View {
        HStack {
            Label(title, systemImage: icon)
            Spacer()
            Text("\(count)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }

    private func drop(_ ids: [String], into folder: String?) -> Bool {
        var moved = false
        for id in ids {
            if let bookmark = store.items.first(where: { $0.id.uuidString == id }) {
                store.move(bookmark, to: folder)
                moved = true
            }
        }
        return moved
    }
}

/// Lembar "Ubah Bookmark" dari jendela Kelola Bookmark.
private struct BookmarkEditSheet: View {
    var store: BookmarkStore
    let bookmark: Bookmark

    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var folder: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(tr("Ubah Bookmark", "Edit Bookmark")).font(.headline)
            Form {
                TextField(tr("Judul", "Title"), text: $title)
                LabeledContent(tr("Alamat", "Address")) {
                    Text(bookmark.url.absoluteString).lineLimit(1).truncationMode(.middle).foregroundStyle(.secondary)
                }
                BookmarkFolderPicker(store: store, folder: $folder)
            }
            .formStyle(.columns)
            HStack {
                Spacer()
                Button(tr("Batal", "Cancel")) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(tr("Simpan", "Save")) {
                    store.update(bookmark, title: title, folder: folder)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(18)
        .frame(width: 420)
        .onAppear {
            title = bookmark.title
            folder = bookmark.folder
        }
    }
}
