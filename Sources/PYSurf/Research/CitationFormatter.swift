//
//  CitationFormatter.swift
//  PY-Surf
//
//  Menyusun sitasi APA 7, IEEE, Harvard, Chicago, Vancouver, MLA, BibTeX, dan RIS dari Reference.
//  APA & IEEE menghasilkan teks biasa dan HTML (huruf miring untuk nama jurnal dll.),
//  supaya saat ditempel ke Word format miringnya ikut.
//

import Foundation

enum CitationStyle: String, CaseIterable, Identifiable, Codable {
    case apa, ieee, harvard, chicago, vancouver, mla, bibtex, ris

    var id: String { rawValue }

    var title: String {
        switch self {
        case .apa: return "APA 7"
        case .ieee: return "IEEE"
        case .harvard: return "Harvard"
        case .chicago: return "Chicago"
        case .vancouver: return "Vancouver"
        case .mla: return "MLA 9"
        case .bibtex: return "BibTeX"
        case .ris: return "RIS"
        }
    }

    /// Gaya untuk daftar pustaka berformat (bukan berkas ekspor).
    var isFormatted: Bool { self != .bibtex && self != .ris }

    /// Daftar pustaka bernomor [1], [2], … (selain itu diurutkan abjad penulis).
    var isNumbered: Bool { self == .ieee || self == .vancouver }
}

/// Potongan teks; italic = dicetak miring.
struct CitationText: Equatable {
    struct Segment: Equatable {
        var text: String
        var italic: Bool
    }

    var segments: [Segment] = []

    mutating func add(_ text: String, italic: Bool = false) {
        guard !text.isEmpty else { return }
        segments.append(Segment(text: text, italic: italic))
    }

    var plain: String { segments.map(\.text).joined() }

    var html: String {
        segments.map { segment in
            let escaped = segment.text
                .replacingOccurrences(of: "&", with: "&amp;")
                .replacingOccurrences(of: "<", with: "&lt;")
                .replacingOccurrences(of: ">", with: "&gt;")
            return segment.italic ? "<i>\(escaped)</i>" : escaped
        }.joined()
    }

    var attributed: AttributedString {
        var result = AttributedString()
        for segment in segments {
            var part = AttributedString(segment.text)
            if segment.italic { part.inlinePresentationIntent = .emphasized }
            result += part
        }
        return result
    }
}

enum CitationFormatter {
    static func format(_ ref: Reference, style: CitationStyle) -> CitationText {
        switch style {
        case .apa: return apa(ref)
        case .ieee: return ieee(ref)
        case .harvard: return harvard(ref)
        case .chicago: return chicago(ref)
        case .vancouver: return vancouver(ref)
        case .mla: return mla(ref)
        case .bibtex: return CitationText(segments: [.init(text: bibtex(ref), italic: false)])
        case .ris: return CitationText(segments: [.init(text: ris(ref), italic: false)])
        }
    }

    /// Daftar pustaka: IEEE & Vancouver bernomor; APA, Harvard, Chicago, MLA diurutkan abjad penulis.
    static func bibliography(_ refs: [Reference], style: CitationStyle) -> CitationText {
        var result = CitationText()
        switch style {
        case .apa, .harvard, .chicago, .mla:
            let sorted = refs.sorted { sortKey($0) < sortKey($1) }
            for (index, ref) in sorted.enumerated() {
                if index > 0 { result.add("\n\n") }
                result.segments += format(ref, style: style).segments
            }
        case .ieee, .vancouver:
            for (index, ref) in refs.enumerated() {
                if index > 0 { result.add("\n\n") }
                result.add(style == .ieee ? "[\(index + 1)] " : "\(index + 1). ")
                result.segments += format(ref, style: style).segments
            }
        case .bibtex:
            result.add(refs.map(bibtex).joined(separator: "\n\n"))
        case .ris:
            result.add(refs.map(ris).joined(separator: "\n"))
        }
        return result
    }

    private static func sortKey(_ ref: Reference) -> String {
        (ref.authors.first?.family ?? ref.title).lowercased()
    }

    // MARK: - APA 7

    static func apaAuthors(_ authors: [PersonName]) -> String {
        let names = authors.map { $0.initials.isEmpty ? $0.family : "\($0.family), \($0.initials)" }
        switch names.count {
        case 0: return ""
        case 1: return names[0]
        case 2: return "\(names[0]), & \(names[1])"
        case 3...20: return names.dropLast().joined(separator: ", ") + ", & " + names[names.count - 1]
        default: return names.prefix(19).joined(separator: ", ") + ", . . . " + names[names.count - 1]
        }
    }

    static func apa(_ ref: Reference) -> CitationText {
        var out = CitationText()
        let authors = apaAuthors(ref.authors)
        var date = ref.year.map(String.init) ?? "n.d."
        if ref.kind == .webpage, let year = ref.year, let month = ref.month {
            date = "\(year), \(englishMonth(month))" + (ref.day.map { " \($0)" } ?? "")
        }
        let link = ref.doi.isEmpty ? ref.url : ref.doiURL

        // Tanpa penulis: judul pindah ke posisi penulis.
        if authors.isEmpty {
            out.add(endingWithPeriod(ref.title), italic: ref.kind != .article && ref.kind != .conference && ref.kind != .chapter)
            out.add(" (\(date)). ")
        } else {
            out.add(endingWithPeriod(authors) + " (\(date)). ")
            switch ref.kind {
            case .book, .webpage: out.add(endingWithPeriod(ref.title), italic: true); out.add(" ")
            default: out.add(endingWithPeriod(ref.title) + " ")
            }
        }

        switch ref.kind {
        case .article:
            if !ref.container.isEmpty {
                out.add(ref.container, italic: true)
                if !ref.volume.isEmpty {
                    out.add(", ")
                    out.add(ref.volume, italic: true)
                    if !ref.issue.isEmpty { out.add("(\(ref.issue))") }
                }
                if !ref.pages.isEmpty { out.add(", \(dashed(ref.pages))") }
                out.add(". ")
            }
        case .conference, .chapter:
            if !ref.container.isEmpty {
                out.add("In ")
                out.add(ref.container, italic: true)
                out.add(ref.pages.isEmpty ? ". " : " (pp. \(dashed(ref.pages))). ")
            }
            if !ref.publisher.isEmpty { out.add(endingWithPeriod(ref.publisher) + " ") }
        case .book:
            if !ref.publisher.isEmpty { out.add(endingWithPeriod(ref.publisher) + " ") }
        case .webpage:
            if !ref.container.isEmpty, ref.container != ref.title { out.add(endingWithPeriod(ref.container) + " ") }
        }
        out.add(link)
        return trimmed(out)
    }

    // MARK: - IEEE

    static func ieeeAuthors(_ authors: [PersonName]) -> String {
        let names = authors.map { $0.initials.isEmpty ? $0.family : "\($0.initials) \($0.family)" }
        switch names.count {
        case 0: return ""
        case 1: return names[0]
        case 2: return "\(names[0]) and \(names[1])"
        case 3...6: return names.dropLast().joined(separator: ", ") + ", and " + names[names.count - 1]
        default: return names[0] + " et al."
        }
    }

    static func ieee(_ ref: Reference) -> CitationText {
        var out = CitationText()
        let authors = ieeeAuthors(ref.authors)
        if !authors.isEmpty { out.add(authors + ", ") }

        let dateText = [ref.month.map(ieeeMonth), ref.year.map(String.init)].compactMap { $0 }.joined(separator: " ")

        switch ref.kind {
        case .book:
            out.add(ref.title, italic: true)
            out.add(". ")
            var tail: [String] = []
            if !ref.publisher.isEmpty { tail.append(ref.publisher) }
            if let year = ref.year { tail.append(String(year)) }
            out.add(tail.joined(separator: ", "))
            out.add(ref.doi.isEmpty ? "." : ", doi: \(ref.doi).")
        case .webpage:
            out.add("“\(ref.title).” ")
            if !ref.container.isEmpty, ref.container != ref.title { out.add(ref.container + ". ") }
            out.add("Accessed: \(ieeeAccessed(ref.accessed)). [Online]. Available: \(ref.url)")
        case .article, .conference, .chapter:
            out.add("“\(ref.title),” ")
            if ref.kind != .article, !ref.container.isEmpty { out.add("in ") }
            var parts: [CitationText.Segment] = []
            if !ref.container.isEmpty { parts.append(.init(text: ref.container, italic: true)) }
            if !ref.volume.isEmpty { parts.append(.init(text: "vol. \(ref.volume)", italic: false)) }
            if !ref.issue.isEmpty { parts.append(.init(text: "no. \(ref.issue)", italic: false)) }
            if !ref.pages.isEmpty {
                let pages = dashed(ref.pages)
                parts.append(.init(text: ref.lastPage.isEmpty ? "p. \(pages)" : "pp. \(pages)", italic: false))
            }
            if !dateText.isEmpty { parts.append(.init(text: dateText, italic: false)) }
            if !ref.doi.isEmpty { parts.append(.init(text: "doi: \(ref.doi)", italic: false)) }
            for (index, part) in parts.enumerated() {
                if index > 0 { out.add(", ") }
                out.add(part.text, italic: part.italic)
            }
            out.add(".")
            if ref.doi.isEmpty, !ref.url.isEmpty { out.add(" [Online]. Available: \(ref.url)") }
        }
        return trimmed(out)
    }

    // MARK: - BibTeX

    static func bibtexKey(_ ref: Reference) -> String {
        let family = ref.authors.first?.family ?? "anon"
        let word = ref.title.split(separator: " ").first { $0.count > 3 } ?? "ref"
        let raw = "\(family)\(ref.year.map(String.init) ?? "")\(word)"
        return raw.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
            .lowercased()
            .filter { $0.isLetter || $0.isNumber }
    }

    static func bibtex(_ ref: Reference) -> String {
        let type: String
        switch ref.kind {
        case .article: type = "article"
        case .conference: type = "inproceedings"
        case .book: type = "book"
        case .chapter: type = "incollection"
        case .webpage: type = "misc"
        }
        var fields: [(String, String)] = []
        if !ref.authors.isEmpty {
            fields.append(("author", ref.authors.map { $0.given.isEmpty ? $0.family : "\($0.family), \($0.given)" }.joined(separator: " and ")))
        }
        fields.append(("title", "{\(ref.title)}"))
        switch ref.kind {
        case .article: if !ref.container.isEmpty { fields.append(("journal", ref.container)) }
        case .conference, .chapter: if !ref.container.isEmpty { fields.append(("booktitle", ref.container)) }
        case .webpage: if !ref.container.isEmpty { fields.append(("howpublished", ref.container)) }
        case .book: break
        }
        if let year = ref.year { fields.append(("year", String(year))) }
        if let month = ref.month { fields.append(("month", ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"][safe: month - 1] ?? "")) }
        if !ref.volume.isEmpty { fields.append(("volume", ref.volume)) }
        if !ref.issue.isEmpty { fields.append(("number", ref.issue)) }
        if !ref.pages.isEmpty { fields.append(("pages", ref.pages.replacingOccurrences(of: "-", with: "--"))) }
        if !ref.publisher.isEmpty { fields.append(("publisher", ref.publisher)) }
        if !ref.doi.isEmpty { fields.append(("doi", ref.doi)) }
        if !ref.url.isEmpty { fields.append(("url", ref.url)) }
        if ref.kind == .webpage { fields.append(("urldate", isoDate(ref.accessed))) }

        let body = fields.filter { !$0.1.isEmpty }
            .map { "  \($0.0) = {\(escapeBibTeX($0.1))}" }
            .joined(separator: ",\n")
        return "@\(type){\(bibtexKey(ref)),\n\(body)\n}"
    }

    private static func escapeBibTeX(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "\\&")
            .replacingOccurrences(of: "%", with: "\\%")
    }

    // MARK: - RIS

    static func ris(_ ref: Reference) -> String {
        let type: String
        switch ref.kind {
        case .article: type = "JOUR"
        case .conference: type = "CONF"
        case .book: type = "BOOK"
        case .chapter: type = "CHAP"
        case .webpage: type = "ELEC"
        }
        var lines = ["TY  - \(type)"]
        for author in ref.authors {
            lines.append("AU  - " + (author.given.isEmpty ? author.family : "\(author.family), \(author.given)"))
        }
        lines.append("TI  - \(ref.title)")
        if !ref.container.isEmpty { lines.append("T2  - \(ref.container)") }
        if let year = ref.year { lines.append("PY  - \(year)") }
        if !ref.volume.isEmpty { lines.append("VL  - \(ref.volume)") }
        if !ref.issue.isEmpty { lines.append("IS  - \(ref.issue)") }
        if !ref.firstPage.isEmpty { lines.append("SP  - \(ref.firstPage)") }
        if !ref.lastPage.isEmpty { lines.append("EP  - \(ref.lastPage)") }
        if !ref.publisher.isEmpty { lines.append("PB  - \(ref.publisher)") }
        if !ref.doi.isEmpty { lines.append("DO  - \(ref.doi)") }
        if !ref.url.isEmpty { lines.append("UR  - \(ref.url)") }
        if ref.kind == .webpage { lines.append("Y2  - \(isoDate(ref.accessed))") }
        lines.append("ER  - ")
        return lines.joined(separator: "\n")
    }

    // MARK: - Bantuan

    static func dashed(_ pages: String) -> String {
        pages.replacingOccurrences(of: "--", with: "–").replacingOccurrences(of: "-", with: "–")
    }

    static func endingWithPeriod(_ text: String) -> String {
        guard let last = text.last else { return text }
        return ".?!".contains(last) ? text : text + "."
    }

    static func trimmed(_ text: CitationText) -> CitationText {
        var copy = text
        while let last = copy.segments.last, last.text.trimmingCharacters(in: .whitespaces).isEmpty {
            copy.segments.removeLast()
        }
        if var last = copy.segments.popLast() {
            while last.text.hasSuffix(" ") { last.text.removeLast() }
            copy.segments.append(last)
        }
        return copy
    }

    static func englishMonth(_ month: Int) -> String {
        ["January", "February", "March", "April", "May", "June", "July",
         "August", "September", "October", "November", "December"][safe: month - 1] ?? ""
    }

    private static func ieeeMonth(_ month: Int) -> String {
        ["Jan.", "Feb.", "Mar.", "Apr.", "May", "Jun.", "Jul.", "Aug.", "Sep.", "Oct.", "Nov.", "Dec."][safe: month - 1] ?? ""
    }

    private static func ieeeAccessed(_ date: Date) -> String {
        let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        return "\(ieeeMonth(parts.month ?? 1)) \(parts.day ?? 1), \(parts.year ?? 2026)"
    }

    private static func isoDate(_ date: Date) -> String {
        let parts = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 2026, parts.month ?? 1, parts.day ?? 1)
    }
}
