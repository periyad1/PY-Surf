//
//  ErrorPage.swift
//  PY-Surf
//
//  Halaman yang ditampilkan saat situs gagal dimuat.
//  Error sertifikat TIDAK bisa dilewati dari halaman ini.
//

import Foundation

enum ErrorPage {
    static func html(for error: NSError, url: URL?) -> String {
        let (heading, detail) = message(for: error)
        let address = escape(url?.absoluteString ?? "")
        let retry = isCertificateError(error) || url == nil
            ? ""
            : #"<a class="button" href="\#(address)">Coba lagi</a>"#

        return """
        <!doctype html>
        <html lang="id">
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
            return ("Koneksi tidak aman",
                    "Sertifikat keamanan situs ini tidak valid, jadi PY-Surf menghentikan pemuatan untuk melindungi data Anda.")
        }
        guard error.domain == NSURLErrorDomain else {
            return ("Halaman tidak dapat dimuat", error.localizedDescription)
        }
        switch error.code {
        case NSURLErrorNotConnectedToInternet, NSURLErrorNetworkConnectionLost:
            return ("Tidak ada koneksi internet", "Periksa Wi-Fi atau kabel jaringan, lalu coba lagi.")
        case NSURLErrorCannotFindHost, NSURLErrorDNSLookupFailed:
            return ("Situs tidak ditemukan", "Periksa kembali penulisan alamatnya.")
        case NSURLErrorTimedOut:
            return ("Waktu habis", "Situs terlalu lama merespons. Coba lagi beberapa saat lagi.")
        case NSURLErrorCannotConnectToHost:
            return ("Tidak dapat terhubung", "Server situs menolak atau tidak menjawab koneksi.")
        default:
            return ("Halaman tidak dapat dimuat", error.localizedDescription)
        }
    }

    private static func escape(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }
}
