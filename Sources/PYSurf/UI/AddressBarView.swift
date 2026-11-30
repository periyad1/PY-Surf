//
//  AddressBarView.swift
//  PY-Surf
//
//  Address bar: menampilkan URL tab aktif, menerima URL atau kata kunci,
//  saran saat mengetik (↑/↓ untuk memilih, Enter untuk membuka),
//  indikator HTTPS, progres loading, zoom, dan tombol bookmark.
//

import SwiftUI

struct AddressBarView: View {
    var manager: TabManager

    @State private var text = ""
    @State private var showCitation = false
    @FocusState private var isFocused: Bool

    private var tab: BrowserTab? { manager.selectedTab }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: tab?.isSecure == true ? "lock.fill" : "globe")
                .foregroundStyle(.secondary)
                .accessibilityLabel(tab?.isSecure == true ? tr("Koneksi aman", "Secure connection") : tr("Situs", "Site"))

            TextField(manager.isPrivate ? tr("Cari atau ketik alamat (private)", "Search or enter address (private)") : tr("Cari atau ketik alamat", "Search or enter address"), text: $text)
                .textFieldStyle(.plain)
                .focused($isFocused)
                .onSubmit(submit)
                .onExitCommand {   // Esc: tutup saran, lalu batalkan pengetikan
                    if manager.suggestions.isEmpty {
                        syncText()
                        isFocused = false
                    } else {
                        manager.clearSuggestions()
                    }
                }
                .onKeyPress(.downArrow) {
                    guard !manager.suggestions.isEmpty else { return .ignored }
                    manager.moveSuggestionSelection(by: 1)
                    return .handled
                }
                .onKeyPress(.upArrow) {
                    guard !manager.suggestions.isEmpty else { return .ignored }
                    manager.moveSuggestionSelection(by: -1)
                    return .handled
                }

            if let tab, abs(tab.zoom - 1.0) > 0.001 {
                Button {
                    manager.resetZoom()
                } label: {
                    Text("\(Int((tab.zoom * 100).rounded()))%")
                        .font(.caption.monospacedDigit())
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(.quaternary))
                }
                .buttonStyle(.borderless)
                .help(tr("Zoom situs ini. Klik untuk kembali ke 100% (⌘0)", "Zoom for this site. Click to reset to 100% (⌘0)"))
            }

            if let tab, tab.article != nil || tab.isPDF || showCitation {
                Button {
                    showCitation.toggle()
                } label: {
                    Image(systemName: "quote.opening")
                        .foregroundStyle(Color.accentColor)
                }
                .buttonStyle(.borderless)
                .help(tab.isPDF
                    ? tr("PDF: simpan ke proyek & buat sitasi (⇧⌘C)", "PDF: save to project & cite (⇧⌘C)")
                    : tr("Artikel ilmiah terdeteksi: buat sitasi (⇧⌘C)", "Scholarly article detected: create a citation (⇧⌘C)"))
                .accessibilityLabel(tr("Buat sitasi", "Create citation"))
                .popover(isPresented: $showCitation, arrowEdge: .bottom) {
                    CitationPopover(tab: tab, manager: manager)
                }
            }

            if tab?.displayURL != nil {
                Button {
                    manager.toggleBookmark()
                } label: {
                    Image(systemName: manager.isSelectedBookmarked ? "star.fill" : "star")
                        .foregroundStyle(manager.isSelectedBookmarked ? Color.yellow : Color.secondary)
                }
                .buttonStyle(.borderless)
                .help(manager.isSelectedBookmarked ? tr("Hapus bookmark (⌘D)", "Remove bookmark (⌘D)") : tr("Tambah bookmark (⌘D)", "Add bookmark (⌘D)"))
                .accessibilityLabel(manager.isSelectedBookmarked ? tr("Hapus bookmark", "Remove bookmark") : tr("Tambah bookmark", "Add bookmark"))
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
        .onChange(of: manager.selectedID) {
            manager.clearSuggestions()
            syncText()
        }
        .onChange(of: tab?.displayURL) {
            if !isFocused { syncText() }
        }
        .onChange(of: text) {
            // Saran hanya saat pengguna sedang mengetik di address bar.
            if isFocused, text != tab?.displayURL?.absoluteString {
                manager.updateSuggestions(for: text)
            }
        }
        .onChange(of: isFocused) {
            if !isFocused {
                // Beri waktu agar klik pada saran sempat diproses.
                Task {
                    try? await Task.sleep(for: .milliseconds(300))
                    if !isFocused { manager.clearSuggestions() }
                }
            }
        }
        .onChange(of: manager.addressBarFocusRequest) {
            isFocused = true
        }
        .onChange(of: manager.citationRequest) {
            if tab?.displayURL != nil { showCitation = true }
        }
    }

    private func submit() {
        if let index = manager.selectedSuggestionIndex, manager.suggestions.indices.contains(index) {
            manager.choose(manager.suggestions[index])
        } else {
            manager.clearSuggestions()
            manager.open(input: text)
        }
        isFocused = false
    }

    private func syncText() {
        text = tab?.displayURL?.absoluteString ?? ""
    }
}
