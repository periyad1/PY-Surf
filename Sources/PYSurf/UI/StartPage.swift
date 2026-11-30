//
//  StartPage.swift
//  PY-Surf
//
//  Halaman Tab Baru: latar tema (gradien atau gambar sendiri), nama workspace,
//  bookmark, dan situs yang terakhir dikunjungi.
//

import SwiftUI

struct StartPage: View {
    var manager: TabManager

    /// Kategori bookmark yang ditampilkan ("" = semua).
    @AppStorage("startPageBookmarkFolder") private var shownFolder = ""
    /// "Hapus Semua": kunjungan sebelum waktu ini tidak ditampilkan (riwayat tetap utuh).
    @AppStorage("startPageRecentClearedAt") private var recentClearedAt: Double = 0
    /// Situs yang disembunyikan dari Terakhir Dikunjungi: alamat → waktu disembunyikan (JSON).
    @AppStorage("startPageRecentHidden") private var hiddenJSON = "{}"

    @State private var query = ""
    @FocusState private var searchFocused: Bool

    private var services: AppServices { manager.services }
    private var theme: ThemeSettings { services.theme }

    private var workspace: Workspace? { services.workspaces.workspace(for: manager) }

    private var hidden: [String: Double] {
        (try? JSONDecoder().decode([String: Double].self, from: Data(hiddenJSON.utf8))) ?? [:]
    }

    private var recent: [HistoryEntry] {
        guard !manager.isPrivate else { return [] }
        let hiddenMap = hidden
        var seen = Set<String>()
        var result: [HistoryEntry] = []
        for entry in HistoryStore.shared.entries {
            let address = SuggestionEngine.displayAddress(entry.url)
            guard seen.insert(address).inserted else { continue }   // kunjungan terbaru per situs
            let visited = entry.visitedAt.timeIntervalSince1970
            if visited <= recentClearedAt { break }                  // riwayat terurut dari yang terbaru
            if let hiddenAt = hiddenMap[address], visited <= hiddenAt { continue }
            result.append(entry)
            if result.count == 6 { break }
        }
        return result
    }

    /// Sembunyikan satu situs dari Terakhir Dikunjungi (muncul lagi jika dikunjungi kembali).
    private func hide(_ entry: HistoryEntry) {
        var map = hidden
        map[SuggestionEngine.displayAddress(entry.url)] = Date().timeIntervalSince1970
        // Simpan ringkas: buang yang sudah lebih lama dari waktu "Hapus Semua".
        map = map.filter { $0.value > recentClearedAt }
        if let data = try? JSONEncoder().encode(map), let text = String(data: data, encoding: .utf8) {
            hiddenJSON = text
        }
    }

    private func clearRecent() {
        recentClearedAt = Date().timeIntervalSince1970
        hiddenJSON = "{}"
    }

    private func submitSearch() {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        query = ""
        manager.open(input: text)
    }

    var body: some View {
        ZStack {
            if theme.hasBackground {
                ThemeBackdrop(theme: theme)
            } else {
                LinearGradient(
                    colors: [Color(nsColor: .windowBackgroundColor), (workspace?.color ?? .accentColor).opacity(0.12)],
                    startPoint: .top, endPoint: .bottom
                )
            }

            ScrollView {
                VStack(spacing: 22) {
                    header

                    // Kolom pencarian yang benar-benar bisa diketik (Enter = cari/buka; DOI juga bisa).
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(.secondary)
                        TextField(tr("Cari atau ketik alamat, kata kunci, atau DOI", "Search or enter an address, keywords, or a DOI"),
                                  text: $query)
                            .textFieldStyle(.plain)
                            .focused($searchFocused)
                            .onSubmit(submitSearch)
                        if !query.isEmpty {
                            Button {
                                query = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                            .focusable(false)
                        }
                    }
                    .font(.title3)
                    .frame(maxWidth: 520)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .background(Capsule().fill(.regularMaterial))
                    .contentShape(Capsule())
                    .onTapGesture { searchFocused = true }
                    .help(tr("Ketik lalu tekan Enter. Mesin pencari bisa diganti di Pengaturan (⌘,).",
                             "Type, then press Return. Change the search engine in Settings (⌘,)."))

                    if !services.bookmarks.items.isEmpty {
                        section(tr("Bookmark", "Bookmarks")) {
                            folderChips
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150, maximum: 190), spacing: 12)], spacing: 12) {
                                ForEach(shownBookmarks.prefix(12)) { bookmark in
                                    tile(title: bookmark.displayTitle, url: bookmark.url, icon: "star.fill")
                                }
                            }
                        }
                    }

                    if !recent.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text(tr("Terakhir Dikunjungi", "Recently Visited"))
                                    .font(.headline)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(.regularMaterial))
                                Spacer()
                                Button(tr("Hapus Semua", "Clear All")) { clearRecent() }
                                    .buttonStyle(.borderless)
                                    .focusable(false)
                                    .help(tr("Kosongkan daftar ini. Riwayat (⌘Y) tetap tersimpan.",
                                             "Clear this list. History (⌘Y) is kept."))
                            }
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150, maximum: 190), spacing: 12)], spacing: 12) {
                                ForEach(recent) { entry in
                                    RemovableTile(onRemove: { hide(entry) }) {
                                        tile(title: entry.title.isEmpty ? SuggestionEngine.displayAddress(entry.url) : entry.title,
                                             url: entry.url, icon: "clock")
                                    }
                                }
                            }
                        }
                    }
                }
                .frame(maxWidth: 860)
                .padding(.horizontal, 32)
                .padding(.vertical, 56)
                .frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: - Bookmark per kategori

    private var shownBookmarks: [Bookmark] {
        let store = services.bookmarks
        if shownFolder.isEmpty || !store.folders.contains(shownFolder) { return store.items }
        return store.items(in: shownFolder)
    }

    @ViewBuilder
    private var folderChips: some View {
        let store = services.bookmarks
        if !store.folders.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    chip(tr("Semua", "All"), value: "")
                    ForEach(store.folders, id: \.self) { name in
                        if !store.items(in: name).isEmpty {
                            chip(name, value: name)
                        }
                    }
                    Button {
                        manager.services.openBookmarksWindow?()
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                    }
                    .buttonStyle(.borderless)
                    .help(tr("Kelola bookmark & kategori (⌥⌘B)", "Manage bookmarks & categories (⌥⌘B)"))
                }
            }
        }
    }

    private func chip(_ title: String, value: String) -> some View {
        let selected = shownFolder == value || (value.isEmpty && !services.bookmarks.folders.contains(shownFolder))
        return Button {
            shownFolder = value
        } label: {
            Text(title)
                .font(.callout.weight(selected ? .semibold : .regular))
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Capsule().fill(selected ? AnyShapeStyle((workspace?.color ?? .accentColor).opacity(0.35)) : AnyShapeStyle(.regularMaterial)))
        }
        .buttonStyle(.plain)
        .focusable(false)
    }

    private var header: some View {
        VStack(spacing: 6) {
            if manager.isPrivate {
                Label(tr("Jendela Private", "Private Window"), systemImage: "eye.slash")
                    .font(.largeTitle.weight(.semibold))
                Text(tr("Riwayat, cookie, dan data situs di jendela ini tidak disimpan.",
                        "History, cookies, and site data in this window aren't saved."))
                    .foregroundStyle(.secondary)
            } else {
                if let workspace {
                    Label(workspace.name, systemImage: workspace.icon)
                        .font(.largeTitle.weight(.semibold))
                        .foregroundStyle(.primary)
                }
                Text(Date().formatted(Date.FormatStyle(date: .complete, time: .omitted)
                    .locale(Locale(identifier: Language.shared.isIndonesian ? "id_ID" : "en_US"))))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 14)
        .background(RoundedRectangle(cornerRadius: 16).fill(theme.hasBackground ? AnyShapeStyle(.regularMaterial) : AnyShapeStyle(Color.clear)))
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Capsule().fill(.regularMaterial))
            content()
        }
    }

    private func tile(title: String, url: URL, icon: String) -> some View {
        Button {
            manager.open(url)
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Image(systemName: icon)
                    .foregroundStyle(workspace?.color ?? .accentColor)
                Text(title)
                    .font(.callout.weight(.medium))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Text(SuggestionEngine.displayAddress(url))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, minHeight: 74, alignment: .topLeading)
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 12).fill(.regularMaterial))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(url.absoluteString)
    }
}

/// Kotak dengan tombol ✕ yang muncul saat kursor di atasnya.
private struct RemovableTile<Content: View>: View {
    var onRemove: () -> Void
    @ViewBuilder var content: Content

    @State private var hovering = false

    var body: some View {
        content
            .overlay(alignment: .topTrailing) {
                if hovering {
                    Button(action: onRemove) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 16))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .focusable(false)
                    .padding(6)
                    .help(tr("Hapus dari Terakhir Dikunjungi", "Remove from Recently Visited"))
                }
            }
            .onHover { hovering = $0 }
            .contextMenu {
                Button(tr("Hapus dari Terakhir Dikunjungi", "Remove from Recently Visited"), action: onRemove)
            }
    }
}
