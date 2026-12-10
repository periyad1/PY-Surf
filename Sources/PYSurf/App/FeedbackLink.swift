//
//  FeedbackLink.swift
//  PY-Surf
//
//  Kirim Masukan (1.6): membuka formulir GitHub Issues yang sudah berisi versi PY-Surf
//  dan macOS, supaya laporan bug & usulan dari pengguna masuk dengan rapi.
//  Tidak ada data yang dikirim otomatis; pengguna yang menulis dan menekan Submit.
//

import Foundation

@MainActor
enum FeedbackLink {
    static func url() -> URL? {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        let os = ProcessInfo.processInfo.operatingSystemVersionString
        #if arch(arm64)
        let chip = "Apple Silicon"
        #else
        let chip = "Intel"
        #endif
        let body = tr("""
        **Jenis:** (bug / usulan fitur / pertanyaan)

        **Apa yang terjadi / apa yang diusulkan:**


        **Langkah untuk mengulanginya (untuk bug):**
        1.
        2.

        **Yang diharapkan:**


        ---
        PY-Surf \(version) (\(build)) · macOS \(os) · \(chip)
        """, """
        **Type:** (bug / feature request / question)

        **What happened / what you suggest:**


        **Steps to reproduce (for bugs):**
        1.
        2.

        **What you expected:**


        ---
        PY-Surf \(version) (\(build)) · macOS \(os) · \(chip)
        """)
        var components = URLComponents(string: "https://github.com/periyad1/PY-Surf/issues/new")
        components?.queryItems = [URLQueryItem(name: "body", value: body)]
        return components?.url
    }
}
