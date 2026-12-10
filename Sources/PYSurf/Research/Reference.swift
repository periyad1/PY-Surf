//
//  Reference.swift
//  PY-Surf
//
//  Data satu referensi (artikel, makalah konferensi, buku, atau halaman web).
//  Diisi dari DOI (CSL-JSON lewat doi.org) atau dari metadata halaman.
//

import Foundation

struct PersonName: Codable, Hashable, Sendable {
    var family: String
    var given: String

    /// "Budi Santoso" → given "Budi", family "Santoso"; "Santoso, Budi" → sama.
    init(parsing text: String) {
        let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if let comma = clean.firstIndex(of: ",") {
            family = clean[..<comma].trimmingCharacters(in: .whitespaces)
            given = clean[clean.index(after: comma)...].trimmingCharacters(in: .whitespaces)
        } else {
            var parts = clean.split(separator: " ").map(String.init)
            family = parts.popLast() ?? clean
            given = parts.joined(separator: " ")
        }
    }

    init(family: String, given: String) {
        self.family = family
        self.given = given
    }

    /// "Budi Andi" → "B. A."; "Jean-Paul" → "J.-P."
    var initials: String {
        given.split(separator: " ").map { word -> String in
            word.split(separator: "-").compactMap { part in part.first.map { "\($0)." } }.joined(separator: "-")
        }.joined(separator: " ")
    }
}

struct Reference: Codable, Identifiable, Hashable, Sendable {
    enum Kind: String, Codable, Sendable {
        case article        // artikel jurnal
        case conference     // makalah konferensi / prosiding
        case book
        case chapter
        case webpage
    }

    var id = UUID()
    var kind: Kind
    var title: String
    var authors: [PersonName]
    /// Nama jurnal / prosiding / buku induk / nama situs.
    var container: String
    var year: Int?
    var month: Int?
    var day: Int?
    var volume: String
    var issue: String
    var pages: String
    var publisher: String
    var doi: String
    var url: String
    var accessed: Date
    var addedAt = Date()
    /// PDF di pustaka, relatif terhadap folder pustaka (mis. "Disertasi/Periyadi 2024 - ….pdf").
    var pdfFile: String?
    /// Antrean baca (1.6): nil = belum diberi status.
    var readingStatus: ReadingStatus?
    /// Ringkasan singkat dari pengguna (1.6).
    var summary: String?

    var doiURL: String { doi.isEmpty ? "" : "https://doi.org/\(doi)" }

    /// Kunci untuk mencegah referensi ganda.
    var dedupeKey: String {
        doi.isEmpty ? url.lowercased() : doi.lowercased()
    }

    var firstPage: String { pages.split(separator: "-").first.map(String.init) ?? "" }
    var lastPage: String {
        let parts = pages.split(separator: "-")
        return parts.count > 1 ? String(parts[1]) : ""
    }
}

// MARK: - Dari CSL-JSON (doi.org / Crossref / DataCite)

extension Reference {
    init?(cslJSON data: Data, fallbackURL: String) {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }

        func text(_ key: String) -> String {
            switch json[key] {
            case let value as String: return value
            case let values as [String]: return values.first ?? ""
            case let number as NSNumber: return number.stringValue
            default: return ""
            }
        }

        let title = text("title")
        guard !title.isEmpty else { return nil }

        switch text("type") {
        case "paper-conference": kind = .conference
        case "book", "monograph", "edited-book": kind = .book
        case "chapter", "book-chapter": kind = .chapter
        case "webpage", "post", "post-weblog": kind = .webpage
        default: kind = .article
        }

        self.title = Self.clean(title)
        authors = (json["author"] as? [[String: Any]] ?? []).compactMap { person in
            if let literal = person["literal"] as? String { return PersonName(family: literal, given: "") }
            let family = person["family"] as? String ?? ""
            let given = person["given"] as? String ?? ""
            return family.isEmpty && given.isEmpty ? nil : PersonName(family: family, given: given)
        }
        container = Self.clean(text("container-title"))

        let dateKeys = ["issued", "published-print", "published-online", "created"]
        let parts = dateKeys.lazy
            .compactMap { ((json[$0] as? [String: Any])?["date-parts"] as? [[Any]])?.first }
            .first { !$0.isEmpty } ?? []
        func part(_ index: Int) -> Int? {
            guard parts.indices.contains(index) else { return nil }
            return (parts[index] as? NSNumber)?.intValue ?? Int("\(parts[index])")
        }
        year = part(0)
        month = part(1)
        day = part(2)

        volume = text("volume")
        issue = text("issue")
        pages = text("page").replacingOccurrences(of: "–", with: "-")
        publisher = text("publisher")
        doi = text("DOI")
        url = text("URL").isEmpty ? fallbackURL : text("URL")
        accessed = Date()
    }

    /// Hilangkan tag HTML/MathML sederhana dan spasi berlebih dari judul Crossref.
    static func clean(_ text: String) -> String {
        let noTags = text.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        return noTags.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
