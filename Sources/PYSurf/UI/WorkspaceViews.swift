//
//  WorkspaceViews.swift
//  PY-Surf
//
//  Tampilan workspace: akar jendela utama, pemilih di toolbar,
//  lembar buat/ubah workspace (dengan template), dan menu pindah tab.
//

import SwiftUI

/// Jendela utama menampilkan workspace yang sedang aktif.
struct MainWindowRoot: View {
    var workspaces: WorkspaceStore

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        BrowserWindowView(manager: workspaces.activeManager)
            .id(workspaces.activeID)
            .sheet(item: Bindable(workspaces).draft) { draft in
                WorkspaceEditorSheet(workspaces: workspaces, draft: draft)
            }
            .task {
                // Sambutan pertama kali: jendela terpisah, dibuka setelah jendela utama siap.
                guard WelcomeGuide.shared.isPresented else { return }
                try? await Task.sleep(for: .milliseconds(700))
                openWindow(id: WindowID.welcome)
            }
    }
}

/// Pemilih workspace di toolbar.
struct WorkspaceMenu: View {
    var workspaces: WorkspaceStore

    var body: some View {
        Menu {
            ForEach(Array(workspaces.workspaces.enumerated()), id: \.element.id) { index, workspace in
                Button {
                    workspaces.activate(workspace.id)
                } label: {
                    Label(
                        index < 9 ? "\(workspace.name)    ⌃\(index + 1)" : workspace.name,
                        systemImage: workspace.id == workspaces.activeID ? "checkmark" : workspace.icon
                    )
                }
            }
            Divider()
            Button(tr("Workspace Baru…", "New Workspace…")) { workspaces.beginCreate() }
            Button(tr("Ubah Workspace Ini…", "Edit This Workspace…")) { workspaces.beginEditActive() }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: workspaces.active.icon)
                    .foregroundStyle(workspaces.active.color)
                Text(workspaces.active.name)
                    .lineLimit(1)
            }
        }
        .menuIndicator(.visible)
        .fixedSize()
        .help(tr("Workspace: pisahkan tab per proyek", "Workspace: keep tabs separate per project"))
        .accessibilityLabel(tr("Workspace: ", "Workspace: ") + workspaces.active.name)
    }
}

/// Lembar "Workspace Baru" / "Ubah Workspace".
struct WorkspaceEditorSheet: View {
    var workspaces: WorkspaceStore
    @State var draft: WorkspaceDraft

    @State private var confirmDelete = false
    @FocusState private var nameFocused: Bool
    @Environment(\.dismiss) private var dismiss

    private var isEditing: Bool { draft.editingID != nil }
    private var canSave: Bool { !draft.name.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(isEditing ? tr("Ubah Workspace", "Edit Workspace") : tr("Workspace Baru", "New Workspace"))
                .font(.title2.bold())

            if !isEditing {
                VStack(alignment: .leading, spacing: 8) {
                    Text(tr("Mulai dari template", "Start from a template"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 8) {
                        ForEach(WorkspaceStyle.templates, id: \.name) { template in
                            Button {
                                draft.name = template.name
                                draft.colorName = template.colorName
                                draft.icon = template.icon
                            } label: {
                                Label(template.name, systemImage: template.icon)
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(tr("Nama", "Name"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                TextField(tr("mis. Disertasi", "e.g. Dissertation"), text: $draft.name)
                    .textFieldStyle(.roundedBorder)
                    .focused($nameFocused)
                    .onSubmit(save)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(tr("Warna", "Color"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                HStack(spacing: 10) {
                    ForEach(WorkspaceStyle.colorNames, id: \.self) { name in
                        Button {
                            draft.colorName = name
                        } label: {
                            Circle()
                                .fill(WorkspaceStyle.color(named: name))
                                .frame(width: 22, height: 22)
                                .overlay(
                                    Circle()
                                        .strokeBorder(Color.primary, lineWidth: draft.colorName == name ? 2 : 0)
                                        .padding(-3)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(name)
                        .accessibilityAddTraits(draft.colorName == name ? .isSelected : [])
                    }
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(tr("Ikon", "Icon"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(34), spacing: 8), count: 6), alignment: .leading, spacing: 8) {
                    ForEach(WorkspaceStyle.icons, id: \.self) { icon in
                        Button {
                            draft.icon = icon
                        } label: {
                            Image(systemName: icon)
                                .frame(width: 34, height: 30)
                                .background(
                                    RoundedRectangle(cornerRadius: 7)
                                        .fill(draft.icon == icon ? WorkspaceStyle.color(named: draft.colorName).opacity(0.25) : Color.clear)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(icon)
                        .accessibilityAddTraits(draft.icon == icon ? .isSelected : [])
                    }
                }
            }

            HStack {
                if isEditing, workspaces.workspaces.count > 1 {
                    Button(tr("Hapus Workspace…", "Delete Workspace…"), role: .destructive) { confirmDelete = true }
                }
                Spacer()
                Button(tr("Batal", "Cancel")) {
                    workspaces.draft = nil
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
                Button(isEditing ? tr("Simpan", "Save") : tr("Buat", "Create"), action: save)
                    .keyboardShortcut(.defaultAction)
                    .disabled(!canSave)
            }
        }
        .padding(24)
        .frame(width: 520)
        .onAppear { nameFocused = true }
        .confirmationDialog(
            tr("Hapus workspace “\(draft.name)”?", "Delete workspace “\(draft.name)”?"),
            isPresented: $confirmDelete
        ) {
            Button(tr("Hapus", "Delete"), role: .destructive) {
                if let id = draft.editingID { workspaces.delete(id) }
            }
            Button(tr("Batal", "Cancel"), role: .cancel) {}
        } message: {
            Text(tr("Semua tab di workspace ini ditutup. Riwayat, bookmark, dan unduhan tidak ikut terhapus.",
                    "All tabs in this workspace are closed. History, bookmarks, and downloads aren't affected."))
        }
    }

    private func save() {
        guard canSave else { return }
        workspaces.commit(draft)
    }
}

/// Submenu "Pindahkan ke Workspace" untuk satu tab.
struct MoveTabToWorkspaceMenu: View {
    var workspaces: WorkspaceStore
    var tab: BrowserTab
    var source: TabManager

    var body: some View {
        let others = workspaces.workspaces.filter { $0.id != source.workspaceID }
        Menu(tr("Pindahkan ke Workspace", "Move to Workspace")) {
            if others.isEmpty {
                Button(tr("Workspace Baru…", "New Workspace…")) { workspaces.beginCreate() }
            } else {
                ForEach(others) { workspace in
                    Button {
                        workspaces.move(tab, from: source, to: workspace.id)
                    } label: {
                        Label(workspace.name, systemImage: workspace.icon)
                    }
                }
            }
        }
        .disabled(tab.displayURL == nil)
    }
}
