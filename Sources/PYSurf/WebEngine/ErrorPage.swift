//
//  ErrorPage.swift
//  PY-Surf
//
//  Halaman yang ditampilkan saat situs gagal dimuat.
//  Error sertifikat TIDAK bisa dilewati dari halaman ini.
//

import Foundation

@MainActor
enum ErrorPage {
    static func html(for error: NSError, url: URL?) -> String {
        let (heading, detail) = message(for: error)
        let address = escape(url?.absoluteString ?? "")
        let retry = isCertificateError(error) || url == nil
            ? ""
            : #"<a class="button" href="\#(address)">"# + tr("Coba lagi", "Try again") + "</a>"

        return """
        <!doctype html>
        <html lang="\(Language.shared.code)">
        <head>
        <meta charset="utf-8">
        <meta name="color-scheme" content="light dark">
        <title>\(escape(heading))</title>
        <style>
        body { font: 15px -apple-system, system-ui, sans-serif; margin: 0; min-height: 100vh;
               display: flex; align-items: center; justify-content: center; color: #1d2b3a; background: #f4f8fb; }
        @media (prefers-color-scheme: dark) { body { color: #e6edf3; background: #0a2540; } .url { color: #a9bed0; } }
        main { max-width: 520px; padding: 32px; }
        h1 { font-size: 24px; margin: 0 0 12px; }
        p { line-height: 1.5; margin: 0 0 12px; }
        .url { color: #4a6378; word-break: break-all; font-size: 13px; }
        .button { display: inline-block; margin-top: 12px; padding: 10px 18px; border-radius: 8px;
                  background: #0b4f9c; color: #fff; text-decoration: none; font-weight: 600; }
        </style>
        </head>
        <body>
        <main>
        <h1>\(escape(heading))</h1>
        <p>\(escape(detail))</p>
        <p class="url">\(address)</p>
        \(retry)
        </main>
        </body>
        </html>
        """
    }

    private static func isCertificateError(_ error: NSError) -> Bool {
        guard error.domain == NSURLErrorDomain else { return false }
        return [
            NSURLErrorSecureConnectionFailed,
            NSURLErrorServerCertificateHasBadDate,
            NSURLErrorServerCertificateUntrusted,
            NSURLErrorServerCertificateHasUnknownRoot,
            NSURLErrorServerCertificateNotYetValid,
            NSURLErrorClientCertificateRejected,
            NSURLErrorClientCertificateRequired,
        ].contains(error.code)
    }

    private static func message(for error: NSError) -> (String, String) {
        if isCertificateError(error) {
            return (tr("Koneksi tidak aman", "This connection isn't secure"),
                    tr("Sertifikat keamanan situs ini tidak valid, jadi PY-Surf menghentikan pemuatan untuk melindungi data Anda.",
                       "This site's security certificate isn't valid, so PY-Surf stopped loading it to protect your data."))
        }
        guard error.domain == NSURLErrorDomain else {
            return (tr("Halaman tidak dapat dimuat", "This page can't be loaded"), error.localizedDescription)
        }
        switch error.code {
        case NSURLErrorNotConnectedToInternet, NSURLErrorNetworkConnectionLost:
            return (tr("Tidak ada koneksi internet", "You're not connected to the internet"),
                    tr("Periksa Wi-Fi atau kabel jaringan, lalu coba lagi.", "Check your Wi-Fi or network cable, then try again."))
        case NSURLErrorCannotFindHost, NSURLErrorDNSLookupFailed:
            return (tr("Situs tidak ditemukan", "Site not found"),
                    tr("Periksa kembali penulisan alamatnya.", "Check that the address is spelled correctly."))
        case NSURLErrorTimedOut:
            return (tr("Waktu habis", "The request timed out"),
                    tr("Situs terlalu lama merespons. Coba lagi beberapa saat lagi.", "The site took too long to respond. Try again in a moment."))
        case NSURLErrorCannotConnectToHost:
            return (tr("Tidak dapat terhubung", "Can't connect"),
                    tr("Server situs menolak atau tidak menjawab koneksi.", "The site's server refused or didn't answer the connection."))
        default:
            return (tr("Halaman tidak dapat dimuat", "This page can't be loaded"), error.localizedDescription)
        }
    }

    private static func escape(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }
}
