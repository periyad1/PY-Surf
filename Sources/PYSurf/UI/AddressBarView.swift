//
//  AddressBarView.swift
//  PY-Surf
//
//  Address bar: menampilkan URL tab aktif, menerima URL atau kata kunci,
//  indikator HTTPS, progres loading, dan tombol bookmark.
//

import SwiftUI

struct AddressBarView: View {
    var manager: TabManager

    @State private var text = ""
    @FocusState private var isFocused: Bool

    private var tab: BrowserTab? { manager.selectedTab }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: tab?.isSecure == true ? "lock.fill" : "globe")
                .foregroundStyle(.secondary)
                .accessibilityLabel(tab?.isSecure == true ? "Koneksi aman" : "Situs")

            TextField(manager.isPrivate ? "Cari atau ketik alamat (private)" : "Cari atau ketik alamat", text: $text)
                .textFieldStyle(.plain)
                .focused($isFocused)
                .onSubmit {
                    manager.open(input: text)
                    isFocused = false
                }
                .onExitCommand {   // Esc: batalkan pengetikan
                    syncText()
                    isFocused = false
                }

            if tab?.url != nil {
                Button {
                    manager.toggleBookmark()
                } label: {
                    Image(systemName: manager.isSelectedBookmarked ? "star.fill" : "star")
                        .foregroundStyle(manager.isSelectedBookmarked ? Color.yellow : Color.secondary)
                }
                .buttonStyle(.borderless)
                .help(manager.isSelectedBookmarked ? "Hapus bookmark (⌘D)" : "Tambah bookmark (⌘D)")
                .accessibilityLabel(manager.isSelectedBookmarked ? "Hapus bookmark" : "Tambah bookmark")
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(RoundedRectangle(cornerRadius: 8).fill(.quaternary))
        .overlay(alignment: .bottom) {
            if let tab, tab.isLoading {
                GeometryReader { proxy in
                    Capsule()
                        .fill(Color.accentColor)
                        .frame(width: proxy.size.width * tab.progress, height: 2)
                }
                .frame(height: 2)
                .padding(.horizontal, 6)
            }
        }
        .onAppear(perform: syncText)
        .onChange(of: manager.selectedID) { syncText() }
        .onChange(of: tab?.url) {
            if !isFocused { syncText() }
        }
        .onChange(of: manager.addressBarFocusRequest) {
            isFocused = true
        }
    }

    private func syncText() {
        text = tab?.url?.absoluteString ?? ""
    }
}
