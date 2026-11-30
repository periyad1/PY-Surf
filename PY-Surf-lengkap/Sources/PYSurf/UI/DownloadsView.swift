//
//  DownloadsView.swift
//  PY-Surf
//
//  Daftar unduhan di popover toolbar.
//

import SwiftUI

struct DownloadsView: View {
    var downloads: DownloadManager

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Unduhan").font(.headline)
                Spacer()
                if downloads.items.contains(where: { $0.state != .downloading }) {
                    Button("Bersihkan") { downloads.clearFinished() }
                        .buttonStyle(.borderless)
                }
            }
            .padding(12)

            Divider()

            if downloads.items.isEmpty {
                Text("Belum ada unduhan.")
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
                    Text("Selesai").font(.caption).foregroundStyle(.secondary)
                case .cancelled:
                    Text("Dibatalkan").font(.caption).foregroundStyle(.secondary)
                case .failed(let message):
                    Text("Gagal: \(message)").font(.caption).foregroundStyle(.red).lineLimit(2)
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
                .help("Batalkan")
                .accessibilityLabel("Batalkan unduhan \(item.filename)")
            } else if item.state == .finished {
                Button {
                    downloads.showInFinder(item)
                } label: {
                    Image(systemName: "magnifyingglass.circle.fill")
                }
                .buttonStyle(.borderless)
                .help("Tampilkan di Finder")
                .accessibilityLabel("Tampilkan \(item.filename) di Finder")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { downloads.open(item) }
    }
}
