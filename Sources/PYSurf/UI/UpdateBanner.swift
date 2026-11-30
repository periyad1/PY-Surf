//
//  UpdateBanner.swift
//  PY-Surf
//
//  Banner versi baru di atas baris tab jendela utama.
//

import SwiftUI

struct UpdateBanner: View {
    private let updater = Updater.shared

    var body: some View {
        if updater.showBanner, let version = updater.latestVersion {
            HStack(spacing: 10) {
                Image(systemName: "arrow.down.circle.fill")
                    .font(.title3)
                    .foregroundStyle(Color.accentColor)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 1) {
                    Text("PY-Surf \(version) tersedia")
                        .font(.callout.bold())
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if updater.isDownloading {
                    ProgressView().controlSize(.small)
                    Text("Mengunduh…").font(.caption)
                } else if updater.downloadedDMG != nil {
                    Button("Buka DMG") { updater.openDownloadedDMG() }
                    Button("Selesai") { updater.dismiss() }
                        .buttonStyle(.borderless)
                } else {
                    if let page = updater.pageURL {
                        Button("Lihat perubahan") { AppServices.shared.mainManager.newTab(url: page) }
                            .buttonStyle(.borderless)
                    }
                    Button("Nanti") { updater.dismiss() }
                    Button("Unduh pembaruan") {
                        Task { await updater.downloadUpdate() }
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .controlSize(.small)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.accentColor.opacity(0.1))
        }
    }

    private var subtitle: String {
        if updater.downloadedDMG != nil {
            return "Di jendela DMG, seret PY-Surf ke Applications (ganti yang lama), lalu buka lagi."
        }
        return "Anda memakai \(Updater.currentVersion)"
    }
}
