//
//  DownloadsView.swift
//  PY-Surf
//
//  Daftar unduhan sesi ini di popover toolbar, dengan tautan ke Riwayat Unduhan.
//

import SwiftUI

struct DownloadsView: View {
    var downloads: DownloadManager

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(tr("Unduhan", "Downloads")).font(.headline)
                Spacer()
                if downloads.items.contains(where: { $0.state != .downloading }) {
                    Button(tr("Bersihkan", "Clear")) { downloads.clearFinished() }
                        .buttonStyle(.borderless)
                        .help(tr("Bersihkan daftar ini (riwayat tetap tersimpan)", "Clear this list (history is kept)"))
                }
            }
            .padding(12)

            // Lokasi penyimpanan, bisa diganti langsung dari sini.
            HStack(spacing: 6) {
                Image(systemName: "folder")
                    .foregroundStyle(.secondary)
                Text(tr("Simpan ke:", "Save to:"))
                    .foregroundStyle(.secondary)
                Menu(downloads.destinationDescription) {
                    ForEach(DownloadManager.SaveMode.allCases) { mode in
                        Button {
                            if mode == .folder, downloads.customFolder == nil {
                                downloads.chooseCustomFolder()
                            } else {
                                downloads.saveMode = mode
                            }
                        } label: {
                            if downloads.saveMode == mode {
                                Label(mode.title, systemImage: "checkmark")
                            } else {
                                Text(mode.title)
                            }
                        }
                    }
                    Divider()
                    Button(tr("Pilih Folder Lain…", "Choose Another Folder…")) { downloads.chooseCustomFolder() }
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
            }
            .font(.caption)
            .padding(.horizontal, 12)
            .padding(.bottom, 8)

            Divider()

            if downloads.items.isEmpty {
                Text(tr("Belum ada unduhan di sesi ini.", "No downloads in this session yet."))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(24)
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(downloads.items) { item in
                            DownloadRow(item: item, downloads: downloads)
                            Divider()
                        }
                    }
                }
                .frame(maxHeight: 360)
            }

            Divider()

            Button {
                openWindow(id: WindowID.downloads)
            } label: {
                Label(tr("Lihat Semua Riwayat Unduhan", "Show All Download History"), systemImage: "clock.arrow.circlepath")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.borderless)
            .padding(12)
            .help("⌥⌘L")
        }
        .frame(width: 360)
    }
}

private struct DownloadRow: View {
    var item: DownloadItem
    var downloads: DownloadManager

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "doc")
                .font(.title2)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(item.filename)
                    .lineLimit(1)
                    .truncationMode(.middle)

                switch item.state {
                case .downloading:
                    ProgressView(value: item.progress)
                        .progressViewStyle(.linear)
                case .finished:
                    Text(tr("Selesai", "Done")).font(.caption).foregroundStyle(.secondary)
                case .cancelled:
                    Text(tr("Dibatalkan", "Cancelled")).font(.caption).foregroundStyle(.secondary)
                case .failed(let message):
                    Text(tr("Gagal: ", "Failed: ") + message)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .lineLimit(2)
                }
            }

            Spacer(minLength: 0)

            if item.state == .downloading {
                Button {
                    downloads.cancel(item)
                } label: {
                    Image(systemName: "xmark.circle.fill")
                }
                .buttonStyle(.borderless)
                .help(tr("Batalkan", "Cancel"))
                .accessibilityLabel(tr("Batalkan unduhan ", "Cancel download ") + item.filename)
            } else if item.state == .finished {
                Button {
                    downloads.showInFinder(item)
                } label: {
                    Image(systemName: "magnifyingglass.circle.fill")
                }
                .buttonStyle(.borderless)
                .help(tr("Tampilkan di Finder", "Show in Finder"))
                .accessibilityLabel(tr("Tampilkan di Finder: ", "Show in Finder: ") + item.filename)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { downloads.open(item) }
    }
}
