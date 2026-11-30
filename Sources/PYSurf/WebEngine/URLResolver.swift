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

        // 0. DOI saja ("10.1109/xyz" atau "doi:10.1109/xyz") dibuka lewat doi.org.
        if let doi = bareDOI(in: text) {
            return URL(string: "https://doi.org/" + doi)
        }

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

    /// DOI tanpa alamat, mis. "10.1016/j.cell.2020.01.001" atau "doi: 10.1016/...".
    static func bareDOI(in text: String) -> String? {
        let pattern = #"^(?:doi:\s*)?(10\.\d{4,9}/\S+)$"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range(at: 1), in: text) else { return nil }
        var doi = String(text[range])
        while let last = doi.last, ".,;)".contains(last) { doi.removeLast() }
        guard let encoded = doi.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) else { return nil }
        return encoded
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
