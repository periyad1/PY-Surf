//
//  AboutView.swift
//  PY-Surf
//
//  Jendela "Tentang PY-Surf": versi, tautan, dan QR kontribusi (QRIS)
//  untuk mendukung pengembangan.
//

import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct AboutView: View {
    private var version: String {
        let short = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
        return build.isEmpty ? short : "\(short) (\(build))"
    }

    private var qrImage: NSImage? {
        Bundle.main.url(forResource: "donasi-qr", withExtension: "png").flatMap { NSImage(contentsOf: $0) }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 28) {
            info
            Divider()
            support
        }
        .padding(28)
        .focusEffectDisabled()
        .frame(width: 680)
        .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: - Info aplikasi

    private var info: some View {
        VStack(alignment: .leading, spacing: 14) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 88, height: 88)
            VStack(alignment: .leading, spacing: 4) {
                Text("PY-Surf").font(.largeTitle.weight(.bold))
                Text(tr("Versi \(version)", "Version \(version)"))
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }
            Text(tr("Browser untuk peneliti, dosen, dan mahasiswa: sitasi satu klik, referensi & PDF per proyek, highlight, catatan, dan cek retraksi. Ringan, privat, dan gratis.",
                    "A browser for researchers, lecturers, and students: one-click citations, references & PDFs per project, highlights, notes, and retraction checks. Light, private, and free."))
                .fixedSize(horizontal: false, vertical: true)
            VStack(alignment: .leading, spacing: 6) {
                link(tr("Panduan Lengkap", "Full Guide"), systemImage: "book", url: WelcomeGuide.guideURL)
                link(tr("Kode Sumber di GitHub", "Source Code on GitHub"), systemImage: "chevron.left.forwardslash.chevron.right", url: WelcomeGuide.projectURL)
                link(tr("Laporkan Masalah / Usulan", "Report a Problem / Suggestion"), systemImage: "exclamationmark.bubble", url: WelcomeGuide.issuesURL)
                link(tr("Saudaranya: PY-Sys", "Its sibling: PY-Sys"), systemImage: "gauge.with.dots.needle.33percent", url: URL(string: "https://github.com/periyad1/PY-Sys")!)
            }
            Spacer(minLength: 0)
            Text("© 2026 Periyadi")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(width: 300, alignment: .leading)
    }

    private func link(_ title: String, systemImage: String, url: URL) -> some View {
        Button {
            AppServices.shared.openMainWindow?()
            AppServices.shared.mainManager.openOrSelect(url)
        } label: {
            Label(title, systemImage: systemImage)
        }
        .buttonStyle(.link)
        .focusable(false)   // tanpa garis fokus saat jendela dibuka
    }

    // MARK: - Dukung pengembangan

    private var support: some View {
        VStack(spacing: 12) {
            Label(tr("Dukung Pengembangan", "Support Development"), systemImage: "heart.fill")
                .font(.headline)
                .foregroundStyle(.pink)
            Text(tr("PY-Surf gratis dan tanpa iklan. Kontribusi Anda membantu pengembangan fitur baru dan perawatan aplikasi.",
                    "PY-Surf is free and ad-free. Your contribution helps build new features and keep the app maintained."))
                .font(.callout)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            if let qrImage {
                Image(nsImage: qrImage)
                    .resizable()
                    .interpolation(.none)
                    .frame(width: 220, height: 220)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(.quaternary))
                    .accessibilityLabel(tr("Kode QR QRIS untuk kontribusi", "QRIS QR code for contributions"))
            }

            VStack(spacing: 2) {
                Text("QRIS · PY-Sys, Service")
                    .font(.callout.weight(.semibold))
                Text(tr("Pindai dengan aplikasi bank atau e-wallet yang mendukung QRIS (DANA, GoPay, OVO, ShopeePay, m-banking). Nominal bebas.",
                        "Scan with any bank or e-wallet app that supports QRIS (Indonesia). Any amount."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if qrImage != nil {
                Button(tr("Simpan Gambar QR…", "Save QR Image…")) { saveQR() }
                    .controlSize(.small)
                    .focusable(false)
            }
            Text(tr("Terima kasih! 🙏", "Thank you! 🙏"))
                .font(.callout)
        }
        .frame(width: 280)
    }

    private func saveQR() {
        guard let source = Bundle.main.url(forResource: "donasi-qr", withExtension: "png") else { return }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "PY-Surf QRIS.png"
        panel.allowedContentTypes = [.png]
        guard panel.runModal() == .OK, let destination = panel.url else { return }
        try? FileManager.default.removeItem(at: destination)
        try? FileManager.default.copyItem(at: source, to: destination)
    }
}
