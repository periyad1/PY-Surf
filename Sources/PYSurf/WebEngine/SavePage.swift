//
//  SavePage.swift
//  PY-Surf
//
//  Simpan halaman (1.1): sebagai PDF satu halaman panjang (seluruh isi halaman,
//  tanpa terpotong per kertas) atau sebagai arsip web (.webarchive) yang bisa dibuka
//  lagi tanpa internet. Serta alat pengembang (Web Inspector) yang bisa dinyalakan.
//

import AppKit
import UniformTypeIdentifiers
import WebKit

extension BrowserTab {
    enum SaveFormat {
        case pdf, webArchive
    }

    /// Nama file aman dari judul halaman.
    private var suggestedFileStem: String {
        let base = title.isEmpty ? (displayURL?.host() ?? "Halaman") : title
        let cleaned = base.replacingOccurrences(of: "[/:\\\\?%*|\"<>]", with: "-", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return String(cleaned.prefix(120))
    }

    func savePage(as format: SaveFormat) async {
        guard displayURL != nil else {
            Self.showSaveProblem(tr("Tidak ada halaman untuk disimpan di tab ini.",
                                    "There is no page to save in this tab."))
            return
        }
        // Tab yang sedang tidur dibangunkan dulu, lalu ditunggu sampai selesai dimuat.
        if isSuspended {
            resumeIfSuspended()
            for _ in 0..<100 where isLoading || webView.url == nil {
                try? await Task.sleep(for: .milliseconds(100))
            }
        }
        // Halaman yang masih memuat (iklan, pelacak) tetap boleh disimpan apa adanya.
        let data: Data?
        switch format {
        case .pdf:
            data = try? await webView.pdf(configuration: WKPDFConfiguration())
        case .webArchive:
            data = await withCheckedContinuation { continuation in
                webView.createWebArchiveData { result in
                    continuation.resume(returning: try? result.get())
                }
            }
        }
        guard let data, !data.isEmpty else {
            Self.showSaveProblem(format == .pdf
                ? tr("Halaman ini tidak bisa diubah menjadi PDF. Coba File → Cetak… (⌘P) lalu pilih \"Simpan sebagai PDF\".",
                     "This page could not be turned into a PDF. Try File → Print… (⌘P) and choose \"Save as PDF\".")
                : tr("Halaman ini tidak bisa disimpan sebagai arsip web.",
                     "This page could not be saved as a web archive."))
            return
        }

        let panel = NSSavePanel()
        panel.title = format == .pdf ? tr("Simpan Halaman sebagai PDF", "Save Page as PDF")
                                     : tr("Simpan Halaman sebagai Arsip Web", "Save Page as Web Archive")
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        switch format {
        case .pdf:
            panel.nameFieldStringValue = suggestedFileStem + ".pdf"
            panel.allowedContentTypes = [.pdf]
        case .webArchive:
            panel.nameFieldStringValue = suggestedFileStem + ".webarchive"
            panel.allowedContentTypes = [UTType(filenameExtension: "webarchive") ?? .data]
        }
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try data.write(to: url, options: .atomic)
        } catch {
            let alert = NSAlert(error: error)
            alert.runModal()
        }
    }

    static func showSaveProblem(_ message: String) {
        let alert = NSAlert()
        alert.messageText = tr("Halaman tidak tersimpan", "Page not saved")
        alert.informativeText = message
        alert.runModal()
    }
}

extension TabManager {
    func saveSelectedPage(as format: BrowserTab.SaveFormat) {
        guard let tab = selectedTab else { return }
        Task { await tab.savePage(as: format) }
    }

    /// Nyalakan/matikan alat pengembang untuk semua tab di jendela ini.
    func applyDeveloperTools(_ enabled: Bool) {
        for tab in tabs { DeveloperTools.apply(enabled, to: tab.webView) }
    }
}

@MainActor
enum DeveloperTools {
    /// Web Inspector: klik kanan → "Periksa Elemen" (Inspect Element), dan dari menu Develop di Safari.
    static func apply(_ enabled: Bool, to webView: WKWebView) {
        webView.isInspectable = enabled
        webView.configuration.preferences.setValue(enabled, forKey: "developerExtrasEnabled")
    }
}
