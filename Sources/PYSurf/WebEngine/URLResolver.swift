//
//  URLResolver.swift
//  PY-Surf
//
//  Mengubah teks dari address bar menjadi URL:
//  alamat lengkap, domain tanpa skema, atau kata kunci pencarian.
//

import Foundation

enum URLResolver {
    /// Halaman awal. Mesin pencari default masih keputusan terbuka (lihat ROADMAP).
    static let homeURL = URL(string: "https://duckduckgo.com")!

    /// Template pencarian; `q` diisi kata kunci pengguna.
    static let searchBase = "https://duckduckgo.com/"

    static func url(from input: String) -> URL? {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }

        // 1. Sudah berupa URL dengan skema yang dikenal.
        if let url = URL(string: text),
           let scheme = url.scheme?.lowercased(),
           ["http", "https", "file", "about"].contains(scheme) {
            return url
        }

        // 2. localhost (pengembangan lokal) memakai http.
        if text.hasPrefix("localhost") || text.hasPrefix("127.0.0.1") {
            return URL(string: "http://" + text)
        }

        // 3. Terlihat seperti domain: tanpa spasi dan ada titik.
        if !text.contains(" "), text.contains("."),
           let url = URL(string: "https://" + text), url.host() != nil {
            return url
        }

        // 4. Selain itu: pencarian.
        return searchURL(for: text)
    }

    /// Alamat pencarian untuk teks apa pun.
    static func searchURL(for query: String) -> URL? {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        var components = URLComponents(string: searchBase)
        components?.queryItems = [URLQueryItem(name: "q", value: text)]
        return components?.url
    }
}
