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

    private var services: AppServices { manager.services }
    private var theme: ThemeSettings { services.theme }

    private var workspace: Workspace? { services.workspaces.workspace(for: manager) }

    private var recent: [HistoryEntry] {
        guard !manager.isPrivate else { return [] }
        var seen = Set<String>()
        return HistoryStore.shared.entries.filter { seen.insert(SuggestionEngine.displayAddress($0.url)).inserted }.prefix(6).map { $0 }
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

                    Button {
                        manager.focusAddressBar()
                    } label: {
                        Label(tr("Cari atau ketik alamat", "Search or enter address"), systemImage: "magnifyingglass")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: 520, alignment: .leading)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 12)
                            .background(Capsule().fill(.regularMaterial))
                    }
                    .buttonStyle(.plain)
                    .help("⌘L")

                    if !services.bookmarks.items.isEmpty {
                        section(tr("Bookmark", "Bookmarks")) {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150, maximum: 190), spacing: 12)], spacing: 12) {
                                ForEach(services.bookmarks.items.prefix(12)) { bookmark in
                                    tile(title: bookmark.displayTitle, url: bookmark.url, icon: "star.fill")
                                }
                            }
                        }
                    }

                    if !recent.isEmpty {
                        section(tr("Terakhir Dikunjungi", "Recently Visited")) {
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150, maximum: 190), spacing: 12)], spacing: 12) {
                                ForEach(recent) { entry in
                                    tile(title: entry.title.isEmpty ? SuggestionEngine.displayAddress(entry.url) : entry.title,
                                         url: entry.url, icon: "clock")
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
