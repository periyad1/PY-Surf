//
//  TabBarView.swift
//  PY-Surf
//
//  Baris tab horizontal dengan tombol tutup dan tombol tab baru.
//  Tab yang sedang dibuka diberi warna workspace (ungu di jendela private),
//  garis penanda, dan judul tebal. Latar baris tab mengikuti tema.
//

import SwiftUI

struct TabBarView: View {
    var manager: TabManager

    private var theme: ThemeSettings { manager.services.theme }

    /// Warna penanda tab aktif: warna workspace, atau ungu untuk jendela private.
    private var accent: Color {
        if manager.isPrivate { return .purple }
        return manager.services.workspaces.workspace(for: manager)?.color ?? .accentColor
    }

    /// Jarak setelah tab tersemat terakhir, sebagai pemisah dari tab biasa.
    private func gap(after tab: BrowserTab) -> CGFloat {
        guard tab.isPinned, manager.tabs.count > manager.pinnedCount else { return 0 }
        let lastPinned = manager.tabs.last { $0.isPinned }
        return lastPinned?.id == tab.id ? 8 : 0
    }

    var body: some View {
        HStack(spacing: 0) {
            if manager.isPrivate {
                Label("Private", systemImage: "eye.slash")
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(.regularMaterial))
                    .background(Capsule().fill(Color.purple.opacity(0.25)))
                    .padding(.leading, 8)
                    .help(tr("Jendela private: riwayat, cookie, dan data situs tidak disimpan", "Private window: history, cookies, and site data aren't saved"))
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(manager.tabs) { tab in
                        TabItemView(
                            tab: tab,
                            isSelected: tab.id == manager.selectedID,
                            accent: accent,
                            onTheme: theme.hasBackground,
                            onSelect: { manager.select(tab) },
                            onClose: { manager.close(tab) }
                        )
                        // Jarak kecil antara kelompok tab tersemat dan tab biasa.
                        .padding(.trailing, gap(after: tab))
                        // Seret tab untuk mengubah urutan.
                        .draggable(tab.id.uuidString)
                        .dropDestination(for: String.self) { ids, _ in
                            guard let raw = ids.first, let id = UUID(uuidString: raw),
                                  manager.tabs.contains(where: { $0.id == id }) else { return false }
                            withAnimation(.easeOut(duration: 0.15)) { manager.moveTab(id: id, to: tab) }
                            return true
                        }
                        .contextMenu {
                            if !manager.isPrivate {
                                Button(tab.isPinned ? tr("Lepas Sematan Tab", "Unpin Tab") : tr("Sematkan Tab", "Pin Tab")) {
                                    manager.togglePin(tab)
                                }
                                Divider()
                            }
                            if tab.id != manager.selectedID {
                                Button(manager.splitTabID == tab.id ? tr("Tutup Split View", "Close Split View")
                                                                    : tr("Buka di Sebelah Kanan (Split View)", "Open on the Right (Split View)")) {
                                    if manager.splitTabID == tab.id { manager.closeSplit() } else { manager.openInSplit(tab) }
                                }
                                Divider()
                            }
                            Button(tr("Tutup Tab", "Close Tab")) { manager.close(tab) }
                                .disabled(tab.isPinned)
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
                    .background(Circle().fill(theme.hasBackground ? AnyShapeStyle(.regularMaterial) : AnyShapeStyle(Color.clear)))
            }
            .buttonStyle(.borderless)
            .focusable(false)
            .help(tr("Tab Baru (⌘T)", "New Tab (⌘T)"))
            .accessibilityLabel(tr("Tab Baru", "New Tab"))
            .padding(.trailing, 8)
        }
        .frame(height: 38)
        .focusEffectDisabled()   // tidak ada garis biru di baris tab; penanda hanya tab aktif
        .background {
            if theme.hasBackground {
                ThemeBackdrop(theme: theme).clipped()
            } else {
                Rectangle().fill(.bar)
            }
        }
    }
}

private struct TabItemView: View {
    var tab: BrowserTab
    let isSelected: Bool
    let accent: Color
    let onTheme: Bool
    let onSelect: () -> Void
    let onClose: () -> Void

    @State private var isHovering = false

    var body: some View {
        if tab.isPinned {
            pinnedBody
        } else {
            regularBody
        }
    }

    /// Tab tersemat: ringkas, hanya ikon + tanda pin, tanpa tombol tutup.
    private var pinnedBody: some View {
        Button(action: onSelect) {
            ZStack(alignment: .topTrailing) {
                Group {
                    if tab.isLoading {
                        ProgressView().controlSize(.mini)
                    } else if tab.isSuspended {
                        Image(systemName: "moon.zzz")
                            .foregroundStyle(.secondary)
                    } else {
                        Image(systemName: tab.isPDF ? "doc.richtext" : "globe")
                            .foregroundStyle(isSelected ? accent : .secondary)
                    }
                }
                .frame(width: 44, height: 30)
                Image(systemName: "pin.fill")
                    .font(.system(size: 8, weight: .bold))
                    .rotationEffect(.degrees(45))
                    .foregroundStyle(isSelected ? accent : .secondary)
                    .padding(.top, 3)
                    .padding(.trailing, 5)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusable(false)
        .frame(width: 44, height: 30)
        .background { background }
        .overlay(alignment: .bottom) {
            if isSelected {
                Capsule().fill(accent).frame(height: 3).padding(.horizontal, 6)
            }
        }
        .onHover { isHovering = $0 }
        .help((tab.title.isEmpty ? tr("Tab tersemat", "Pinned tab") : tab.title)
              + tr(" · Disematkan (klik kanan → Lepas Sematan untuk menutup)", " · Pinned (right-click → Unpin to close)"))
        .accessibilityLabel(tr("Tab tersemat: ", "Pinned tab: ") + tab.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var regularBody: some View {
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
                        Image(systemName: tab.isPDF ? "doc.richtext" : "globe")
                            .foregroundStyle(isSelected ? accent : .secondary)
                    }
                    Text(tab.title)
                        .fontWeight(isSelected ? .semibold : .regular)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .foregroundStyle(tab.isSuspended ? .secondary : .primary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .focusable(false)   // tab dipilih dengan klik/⌃Tab; tanpa garis fokus

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .frame(width: 16, height: 16)
            }
            .buttonStyle(.borderless)
            .focusable(false)
            .opacity(isHovering || isSelected ? 1 : 0)
            .help(tr("Tutup Tab (⌘W)", "Close Tab (⌘W)"))
            .accessibilityLabel(tr("Tutup tab ", "Close tab ") + tab.title)
        }
        .padding(.horizontal, 10)
        .frame(width: 200, height: 30)
        .background { background }
        .overlay(alignment: .bottom) {
            if isSelected {
                Capsule()
                    .fill(accent)
                    .frame(height: 3)
                    .padding(.horizontal, 8)
            }
        }
        .onHover { isHovering = $0 }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder
    private var background: some View {
        let shape = RoundedRectangle(cornerRadius: 8)
        if isSelected {
            shape.fill(Color(nsColor: .windowBackgroundColor))
                .overlay(shape.fill(accent.opacity(0.18)))
                .overlay(shape.strokeBorder(accent.opacity(0.9), lineWidth: 1.5))
                .shadow(color: .black.opacity(0.12), radius: 2, y: 1)
        } else if onTheme {
            shape.fill(isHovering ? AnyShapeStyle(.thickMaterial) : AnyShapeStyle(.regularMaterial))
                .opacity(isHovering ? 1 : 0.85)
        } else {
            shape.fill(isHovering ? Color.primary.opacity(0.07) : .clear)
        }
    }
}
