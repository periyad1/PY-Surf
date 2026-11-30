//
//  WorkspaceSearchView.swift
//  PY-Surf
//
//  Lembar "Cari di Workspace" (⇧⌘F). Ketik, pilih dengan ↑/↓, buka dengan Enter.
//

import SwiftUI

struct WorkspaceSearchView: View {
    var manager: TabManager

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var allWorkspaces = false
    @State private var hits: [SearchHit] = []
    @State private var selected = 0
    @State private var searchTask: Task<Void, Never>?
    @FocusState private var fieldFocused: Bool

    private var services: AppServices { manager.services }
    private var store: WorkspaceStore { services.workspaces }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            results
            Divider()
            footer
        }
        .frame(width: 640, height: 500)
        .onAppear {
            fieldFocused = true
        }
        .onChange(of: query) { scheduleSearch() }
        .onChange(of: allWorkspaces) { runSearch() }
    }

    // MARK: - Bagian atas

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .font(.title3)
            TextField(tr("Cari tab, referensi, catatan, highlight, bookmark, riwayat…",
                         "Search tabs, references, notes, highlights, bookmarks, history…"), text: $query)
                .textFieldStyle(.plain)
                .font(.title3)
                .focused($fieldFocused)
                .onSubmit(openSelected)
                .onKeyPress(.downArrow) { move(1); return .handled }
                .onKeyPress(.upArrow) { move(-1); return .handled }
            Picker("", selection: $allWorkspaces) {
                Text(store.active.name).tag(false)
                Text(tr("Semua Workspace", "All Workspaces")).tag(true)
            }
            .pickerStyle(.segmented)
            .fixedSize()
            .labelsHidden()
        }
        .padding(14)
    }

    // MARK: - Hasil

    @ViewBuilder
    private var results: some View {
        if query.trimmingCharacters(in: .whitespaces).isEmpty {
            placeholder(symbol: "text.magnifyingglass",
                        text: tr("Semua dicari di Mac ini: tab yang terbuka, referensi, isi catatan, teks highlight, bookmark, dan riwayat.",
                                 "Everything is searched on this Mac: open tabs, references, note text, highlighted text, bookmarks, and history."))
        } else if hits.isEmpty {
            placeholder(symbol: "magnifyingglass",
                        text: allWorkspaces
                            ? tr("Tidak ditemukan.", "Nothing found.")
                            : tr("Tidak ditemukan di workspace ini. Coba \"Semua Workspace\".",
                                 "Nothing found in this workspace. Try \"All Workspaces\"."))
        } else {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 2) {
                        ForEach(Array(hits.enumerated()), id: \.element.id) { index, hit in
                            if index == 0 || hits[index - 1].kind != hit.kind {
                                Text(hit.kind.title.uppercased())
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 10)
                                    .padding(.top, index == 0 ? 4 : 12)
                                    .padding(.bottom, 2)
                            }
                            row(hit, isSelected: index == selected)
                                .id(hit.id)
                                .onTapGesture { open(hit) }
                                .onHover { inside in if inside { selected = index } }
                        }
                    }
                    .padding(8)
                }
                .onChange(of: selected) {
                    if hits.indices.contains(selected) {
                        proxy.scrollTo(hits[selected].id)
                    }
                }
            }
        }
    }

    private func row(_ hit: SearchHit, isSelected: Bool) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: hit.kind.symbol)
                .frame(width: 18)
                .foregroundStyle(isSelected ? Color.white : Color.accentColor)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 2) {
                Text(hit.title)
                    .lineLimit(hit.kind == .highlight ? 3 : 1)
                    .font(hit.kind == .highlight ? .body.italic() : .body)
                if !hit.snippet.isEmpty {
                    Text(hit.snippet)
                        .font(.caption)
                        .lineLimit(2)
                        .foregroundStyle(isSelected ? Color.white.opacity(0.85) : Color.secondary)
                }
            }
            Spacer(minLength: 8)
            if hit.pdfFile != nil {
                Image(systemName: "doc.richtext")
                    .foregroundStyle(isSelected ? Color.white : Color.red)
                    .help(tr("Membuka PDF tersimpan", "Opens the saved PDF"))
            }
            if allWorkspaces, let id = hit.workspaceID, let workspace = store.workspaces.first(where: { $0.id == id }) {
                Label(workspace.name, systemImage: workspace.icon)
                    .font(.caption)
                    .lineLimit(1)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(workspace.color.opacity(isSelected ? 0.5 : 0.18)))
            }
        }
        .foregroundStyle(isSelected ? Color.white : Color.primary)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 6).fill(isSelected ? Color.accentColor : Color.clear))
        .contentShape(Rectangle())
    }

    private func placeholder(symbol: String, text: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 34))
                .foregroundStyle(.tertiary)
            Text(text)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .frame(maxWidth: 420)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var footer: some View {
        HStack {
            if !hits.isEmpty {
                Text(tr("\(hits.count) hasil", "\(hits.count) results"))
            }
            Spacer()
            Text(tr("↑↓ pilih · ↩ buka · esc tutup", "↑↓ select · ↩ open · esc close"))
            Button(tr("Tutup", "Close")) { dismiss() }
                .keyboardShortcut(.cancelAction)
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }

    // MARK: - Aksi

    private func scheduleSearch() {
        searchTask?.cancel()
        searchTask = Task {
            try? await Task.sleep(for: .milliseconds(150))
            guard !Task.isCancelled else { return }
            runSearch()
        }
    }

    private func runSearch() {
        hits = WorkspaceSearch.run(query, allWorkspaces: allWorkspaces, services: services)
        selected = 0
    }

    private func move(_ offset: Int) {
        guard !hits.isEmpty else { return }
        selected = min(max(selected + offset, 0), hits.count - 1)
    }

    private func openSelected() {
        guard hits.indices.contains(selected) else { return }
        open(hits[selected])
    }

    private func open(_ hit: SearchHit) {
        dismiss()
        manager.isWorkspaceSearchVisible = false
        WorkspaceSearch.open(hit, services: services)
    }
}
