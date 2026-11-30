//
//  TabBarView.swift
//  PY-Surf
//
//  Baris tab horizontal dengan tombol tutup dan tombol tab baru.
//

import SwiftUI

struct TabBarView: View {
    var manager: TabManager

    var body: some View {
        HStack(spacing: 0) {
            if manager.isPrivate {
                Label("Private", systemImage: "eye.slash")
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.purple.opacity(0.18)))
                    .padding(.leading, 8)
                    .help(tr("Jendela private: riwayat, cookie, dan data situs tidak disimpan", "Private window: history, cookies, and site data aren't saved"))
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(manager.tabs) { tab in
                        TabItemView(
                            tab: tab,
                            isSelected: tab.id == manager.selectedID,
                            onSelect: { manager.select(tab) },
                            onClose: { manager.close(tab) }
                        )
                        .contextMenu {
                            Button(tr("Tutup Tab", "Close Tab")) { manager.close(tab) }
                            Button(tr("Tidurkan Tab", "Put Tab to Sleep")) {
                                Task { await tab.suspendIfIdle() }
                            }
                            .disabled(tab.isSuspended || tab.id == manager.selectedID)
                            if !manager.isPrivate {
                                Divider()
                                MoveTabToWorkspaceMenu(workspaces: manager.services.workspaces, tab: tab, source: manager)
                            }
                        }
                    }
                }
                .padding(.horizontal, 8)
            }

            Button {
                manager.newTab()
            } label: {
                Image(systemName: "plus")
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.borderless)
            .help(tr("Tab Baru (⌘T)", "New Tab (⌘T)"))
            .accessibilityLabel(tr("Tab Baru", "New Tab"))
            .padding(.trailing, 8)
        }
        .frame(height: 36)
        .background(.bar)
    }
}

private struct TabItemView: View {
    var tab: BrowserTab
    let isSelected: Bool
    let onSelect: () -> Void
    let onClose: () -> Void

    @State private var isHovering = false

    var body: some View {
        HStack(spacing: 6) {
            Button(action: onSelect) {
                HStack(spacing: 6) {
                    if tab.isLoading {
                        ProgressView().controlSize(.mini)
                    } else if tab.isSuspended {
                        Image(systemName: "moon.zzz")
                            .foregroundStyle(.secondary)
                            .help(tr("Tab sedang tidur untuk menghemat RAM; dimuat lagi saat dibuka",
                                     "This tab is asleep to save RAM; it reloads when you open it"))
                    } else {
                        Image(systemName: "globe")
                            .foregroundStyle(.secondary)
                    }
                    Text(tab.title)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .foregroundStyle(tab.isSuspended ? .secondary : .primary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .frame(width: 16, height: 16)
            }
            .buttonStyle(.borderless)
            .opacity(isHovering || isSelected ? 1 : 0)
            .help(tr("Tutup Tab (⌘W)", "Close Tab (⌘W)"))
            .accessibilityLabel(tr("Tutup tab ", "Close tab ") + tab.title)
        }
        .padding(.horizontal, 10)
        .frame(width: 200, height: 28)
        .background(
            RoundedRectangle(cornerRadius: 7)
                .fill(isSelected ? Color(nsColor: .controlBackgroundColor) : .clear)
        )
        .onHover { isHovering = $0 }
    }
}
