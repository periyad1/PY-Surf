//
//  HistoryView.swift
//  PY-Surf
//
//  Jendela "Riwayat" (⌘Y): situs yang pernah dikunjungi, dikelompokkan per hari.
//  Bisa dicari, dibuka (klik dua kali / Enter), atau dihapus.
//  Jendela private tidak pernah tercatat di sini.
//

import AppKit
import SwiftUI

struct HistoryView: View {
    var history: HistoryStore
    var openURL: (URL) -> Void

    @State private var query = ""
    @State private var confirmClear = false

    private struct DayGroup: Identifiable {
        let id: Date
        let entries: [HistoryEntry]
    }

    private var groups: [DayGroup] {
        let text = query.trimmingCharacters(in: .whitespaces).lowercased()
        let source = text.isEmpty ? history.entries : history.entries.filter {
            $0.title.lowercased().contains(text) || $0.url.absoluteString.lowercased().contains(text)
        }
        let calendar = Calendar.current
        var order: [Date] = []
        var buckets: [Date: [HistoryEntry]] = [:]
        for entry in source.prefix(3_000) {
            let day = calendar.startOfDay(for: entry.visitedAt)
            if buckets[day] == nil { order.append(day) }
            buckets[day, default: []].append(entry)
        }
        return order.map { DayGroup(id: $0, entries: buckets[$0] ?? []) }
    }

    var body: some View {
        Group {
            if history.entries.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "clock")
                        .font(.system(size: 40))
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                    Text(tr("Belum ada riwayat", "No history yet"))
                        .font(.headline)
                    Text(tr("Situs yang Anda kunjungi akan muncul di sini. Jendela private tidak dicatat.",
                            "Sites you visit will appear here. Private windows aren't recorded."))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 360)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if groups.isEmpty {
                Text(tr("Tidak ada yang cocok dengan “\(query)”.", "Nothing matches “\(query)”."))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(groups) { group in
                        Section(Self.dayTitle(group.id)) {
                            ForEach(group.entries) { entry in
                                HistoryRow(entry: entry, history: history, openURL: openURL)
                            }
                        }
                    }
                }
                .listStyle(.inset(alternatesRowBackgrounds: true))
            }
        }
        .frame(minWidth: 620, minHeight: 420)
        .navigationTitle(tr("Riwayat", "History"))
        .searchable(text: $query, placement: .toolbar, prompt: tr("Cari judul atau alamat", "Search title or address"))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button(tr("Satu jam terakhir", "The last hour")) {
                        history.clear(since: Date().addingTimeInterval(-3_600))
                    }
                    Button(tr("Hari ini", "Today")) {
                        history.clear(since: Calendar.current.startOfDay(for: Date()))
                    }
                    Divider()
                    Button(tr("Semua riwayat…", "All history…")) { confirmClear = true }
                } label: {
                    Label(tr("Hapus Riwayat", "Clear History"), systemImage: "trash")
                }
                .help(tr("Hapus riwayat", "Clear history"))
                .disabled(history.entries.isEmpty)
            }
        }
        .confirmationDialog(
            tr("Hapus semua riwayat penjelajahan?", "Clear all browsing history?"),
            isPresented: $confirmClear
        ) {
            Button(tr("Hapus Semua", "Clear All"), role: .destructive) { history.clear() }
            Button(tr("Batal", "Cancel"), role: .cancel) {}
        } message: {
            Text(tr("Bookmark dan riwayat unduhan tidak ikut terhapus.", "Bookmarks and download history aren't affected."))
        }
    }

    private static func dayTitle(_ day: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(day) { return tr("Hari ini", "Today") }
        if calendar.isDateInYesterday(day) { return tr("Kemarin", "Yesterday") }
        let style = Date.FormatStyle(date: .complete, time: .omitted)
            .locale(Locale(identifier: Language.shared.isIndonesian ? "id_ID" : "en_US"))
        return day.formatted(style)
    }
}

private struct HistoryRow: View {
    let entry: HistoryEntry
    var history: HistoryStore
    var openURL: (URL) -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "globe")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 1) {
                Text(entry.title.isEmpty ? SuggestionEngine.displayAddress(entry.url) : entry.title)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Text(SuggestionEngine.displayAddress(entry.url))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer(minLength: 8)

            Text(entry.visitedAt.formatted(date: .omitted, time: .shortened))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)

            Button {
                openURL(entry.url)
            } label: {
                Image(systemName: "arrow.up.forward.square")
            }
            .buttonStyle(.borderless)
            .help(tr("Buka di tab baru", "Open in new tab"))
            .accessibilityLabel(tr("Buka di tab baru: ", "Open in new tab: ") + entry.title)
        }
        .padding(.vertical, 2)
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { openURL(entry.url) }
        .contextMenu {
            Button(tr("Buka di Tab Baru", "Open in New Tab")) { openURL(entry.url) }
            Button(tr("Salin Alamat", "Copy Address")) {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(entry.url.absoluteString, forType: .string)
            }
            Divider()
            Button(tr("Hapus Kunjungan Ini", "Remove This Visit"), role: .destructive) { history.remove(entry) }
            Button(tr("Hapus Semua Kunjungan ke Alamat Ini", "Remove All Visits to This Address"), role: .destructive) {
                history.removeAll(url: entry.url)
            }
        }
    }
}
