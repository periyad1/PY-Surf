//
//  FindBarView.swift
//  PY-Surf
//
//  Bar "Cari di Halaman" (⌘F). Enter = berikutnya, ⇧Enter/⇧⌘G = sebelumnya,
//  Esc = tutup.
//

import AppKit
import SwiftUI

struct FindBarView: View {
    @Bindable var manager: TabManager
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)

            TextField("Cari di halaman", text: $manager.findQuery)
                .textFieldStyle(.roundedBorder)
                .frame(maxWidth: 320)
                .focused($isFocused)
                .onSubmit { manager.find(backwards: NSEvent.modifierFlags.contains(.shift)) }
                .onExitCommand { manager.hideFindBar() }

            if manager.lastFindMatched == false {
                Text("Tidak ditemukan")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Button {
                manager.find(backwards: true)
            } label: {
                Image(systemName: "chevron.up")
            }
            .buttonStyle(.borderless)
            .help("Sebelumnya (⇧⌘G)")
            .accessibilityLabel("Hasil sebelumnya")

            Button {
                manager.find(backwards: false)
            } label: {
                Image(systemName: "chevron.down")
            }
            .buttonStyle(.borderless)
            .help("Berikutnya (⌘G)")
            .accessibilityLabel("Hasil berikutnya")

            Spacer()

            Button("Selesai") { manager.hideFindBar() }
                .buttonStyle(.borderless)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(.bar)
        .onAppear { isFocused = true }
        .onChange(of: manager.findFocusRequest) { isFocused = true }
    }
}
