//
//  WorkspaceStore.swift
//  PY-Surf
//
//  Workspace per proyek (mis. "Disertasi", "Manuskrip Jurnal", "Mengajar", "Pribadi").
//  Setiap workspace punya tab dan sesinya sendiri; login/cookie dipakai bersama.
//  Workspace yang ditinggalkan tetap mengingat tabnya, tetapi semua tabnya
//  ditidurkan agar tidak memakan RAM.
//

import Foundation
import Observation
import SwiftUI

struct Workspace: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var colorName: String
    var icon: String

    var color: Color { WorkspaceStyle.color(named: colorName) }
}

/// Warna & ikon yang bisa dipilih untuk workspace.
enum WorkspaceStyle {
    static let colorNames = ["blue", "purple", "pink", "red", "orange", "yellow", "green", "teal", "gray"]
    static let icons = [
        "square.stack", "graduationcap", "doc.text", "book.closed", "flask",
        "person.2", "briefcase", "house", "globe", "lightbulb", "chart.bar", "cpu",
    ]

    static func color(named name: String) -> Color {
        switch name {
        case "purple": return .purple
        case "pink": return .pink
        case "red": return .red
        case "orange": return .orange
        case "yellow": return .yellow
        case "green": return .green
        case "teal": return .teal
        case "gray": return .gray
        default: return .blue
        }
    }

    /// Template siap pakai saat membuat workspace baru.
    @MainActor
    static var templates: [Workspace] {
        [
            Workspace(name: tr("Disertasi", "Dissertation"), colorName: "blue", icon: "graduationcap"),
            Workspace(name: tr("Manuskrip Jurnal", "Journal Manuscript"), colorName: "purple", icon: "doc.text"),
            Workspace(name: tr("Mengajar", "Teaching"), colorName: "orange", icon: "person.2"),
            Workspace(name: tr("Pribadi", "Personal"), colorName: "green", icon: "house"),
        ]
    }
}

/// Isian lembar "Workspace Baru" / "Ubah Workspace".
struct WorkspaceDraft: Identifiable {
    let id = UUID()
    /// nil = membuat baru; selain itu workspace yang sedang diubah.
    let editingID: UUID?
    var name: String
    var colorName: String
    var icon: String
}

@MainActor
@Observable
final class WorkspaceStore {
    private(set) var workspaces: [Workspace] = []
    private(set) var activeID: UUID

    /// Lembar buat/ubah workspace yang sedang terbuka (nil = tertutup).
    var draft: WorkspaceDraft?

    @ObservationIgnored private var managers: [UUID: TabManager] = [:]
    @ObservationIgnored private unowned let services: AppServices
    @ObservationIgnored private let fileURL = StorageLocation.file("workspaces.json")

    private struct Saved: Codable {
        var workspaces: [Workspace]
        var activeID: UUID
    }

    init(services: AppServices) {
        self.services = services

        if let data = try? Data(contentsOf: fileURL),
           let saved = try? JSONDecoder().decode(Saved.self, from: data),
           !saved.workspaces.isEmpty {
            workspaces = saved.workspaces
            activeID = saved.workspaces.contains { $0.id == saved.activeID } ? saved.activeID : saved.workspaces[0].id
        } else {
            // Pertama kali (atau dari versi sebelum 0.4): satu workspace "Utama" berisi sesi lama.
            let main = Workspace(name: tr("Utama", "Main"), colorName: "blue", icon: "square.stack")
            workspaces = [main]
            activeID = main.id
            let legacy = SessionStore.legacyFileURL
            if FileManager.default.fileExists(atPath: legacy.path) {
                try? FileManager.default.moveItem(at: legacy, to: SessionStore.fileURL(for: main.id))
            }
            save()
        }
    }

    // MARK: - Akses

    var active: Workspace {
        workspaces.first { $0.id == activeID } ?? workspaces[0]
    }

    /// Tab manager workspace aktif (dibuat saat pertama dibutuhkan).
    var activeManager: TabManager {
        manager(for: activeID, loadSelected: true)
    }

    /// Semua tab manager yang sudah dibuat (untuk menyimpan sesi saat keluar).
    var loadedManagers: [TabManager] { Array(managers.values) }

    func workspace(for manager: TabManager) -> Workspace? {
        guard let id = manager.workspaceID else { return nil }
        return workspaces.first { $0.id == id }
    }

    /// Tab sebuah workspace untuk pencarian: dari tab manager jika sudah dibuat,
    /// jika belum dari berkas sesinya (tanpa memuat halaman apa pun).
    func tabSnapshot(for id: UUID) -> [(tabID: UUID?, title: String, url: URL)] {
        if let manager = managers[id] {
            return manager.tabs.compactMap { tab in
                tab.displayURL.map { (tabID: Optional(tab.id), title: tab.title, url: $0) }
            }
        }
        guard let session = SessionStore.load(workspace: id) else { return [] }
        return session.urls.enumerated().map { index, url in
            (tabID: nil, title: session.titles?[safe: index] ?? "", url: url)
        }
    }

    private func manager(for id: UUID, loadSelected: Bool) -> TabManager {
        if let existing = managers[id] { return existing }
        let manager = TabManager(mode: .standard, services: services, workspaceID: id, loadSelected: loadSelected)
        managers[id] = manager
        return manager
    }

    // MARK: - Pindah workspace

    func activate(_ id: UUID) {
        guard id != activeID, workspaces.contains(where: { $0.id == id }) else { return }
        let previous = managers[activeID]
        previous?.saveSession()

        activeID = id
        save()

        let manager = manager(for: id, loadSelected: true)
        manager.selectedTab?.resumeIfSuspended()

        // Workspace yang ditinggal: semua tabnya ditidurkan (riwayat back/forward tetap ada).
        previous?.suspendAllTabs()
    }

    func activate(at index: Int) {
        guard workspaces.indices.contains(index) else { return }
        activate(workspaces[index].id)
    }

    // MARK: - Buat, ubah, hapus

    func beginCreate() {
        draft = WorkspaceDraft(editingID: nil, name: "", colorName: "teal", icon: "flask")
    }

    func beginEditActive() {
        let current = active
        draft = WorkspaceDraft(editingID: current.id, name: current.name, colorName: current.colorName, icon: current.icon)
    }

    func commit(_ draft: WorkspaceDraft) {
        let name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }

        if let id = draft.editingID, let index = workspaces.firstIndex(where: { $0.id == id }) {
            workspaces[index].name = name
            workspaces[index].colorName = draft.colorName
            workspaces[index].icon = draft.icon
            save()
        } else {
            let workspace = Workspace(name: name, colorName: draft.colorName, icon: draft.icon)
            workspaces.append(workspace)
            save()
            activate(workspace.id)
        }
        self.draft = nil
    }

    /// Hapus workspace beserta tabnya (riwayat & bookmark tidak terhapus). Workspace terakhir tidak bisa dihapus.
    func delete(_ id: UUID) {
        guard workspaces.count > 1, let index = workspaces.firstIndex(where: { $0.id == id }) else { return }
        if id == activeID {
            let next = workspaces[index == 0 ? 1 : index - 1]
            activate(next.id)
        }
        managers[id] = nil
        SessionStore.delete(workspace: id)
        workspaces.remove(at: index)
        draft = nil
        save()
    }

    // MARK: - Pindahkan tab

    /// Pindahkan tab ke workspace lain. Tab dibuka di sana saat workspace itu dibuka.
    func move(_ tab: BrowserTab, from source: TabManager, to targetID: UUID) {
        guard let url = tab.displayURL, targetID != source.workspaceID else { return }
        let target = manager(for: targetID, loadSelected: targetID == activeID)
        target.appendSuspendedTab(url: url, title: tab.title, pinned: tab.isPinned)
        target.saveSession()
        source.close(tab, force: true)
    }

    // MARK: - Simpan

    func saveAll() {
        managers.values.forEach { $0.saveSession() }
        save()
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(Saved(workspaces: workspaces, activeID: activeID)) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
