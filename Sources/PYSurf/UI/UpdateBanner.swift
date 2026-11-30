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
                    Text(tr("PY-Surf \(version) tersedia", "PY-Surf \(version) is available"))
                        .font(.callout.bold())
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if updater.isDownloading {
                    ProgressView().controlSize(.small)
                    Text(tr("Mengunduh…", "Downloading…")).font(.caption)
                } else if updater.downloadedDMG != nil {
                    Button(tr("Buka DMG", "Open DMG")) { updater.openDownloadedDMG() }
                    Button(tr("Selesai", "Done")) { updater.dismiss() }
                        .buttonStyle(.borderless)
                } else {
                    if let page = updater.pageURL {
                        Button(tr("Lihat perubahan", "What's new")) { AppServices.shared.mainManager.newTab(url: page) }
                            .buttonStyle(.borderless)
                    }
                    Button(tr("Nanti", "Later")) { updater.dismiss() }
                    Button(tr("Unduh pembaruan", "Download update")) {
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
            return tr("Di jendela DMG, seret PY-Surf ke Applications (ganti yang lama), lalu buka lagi.",
                      "In the DMG window, drag PY-Surf to Applications (replace the old one), then open it again.")
        }
        return tr("Anda memakai ", "You have ") + Updater.currentVersion
    }
}
