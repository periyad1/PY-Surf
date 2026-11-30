//
//  ReferenceImporter.swift
//  PY-Surf
//
//  Membaca file BibTeX (.bib) dan RIS (.ris) dari Zotero, Mendeley, EndNote,
//  Google Scholar, Scopus, dll., lalu mengubahnya menjadi Reference.
//  Juga membaca file bookmark HTML (format Netscape) dari Safari/Chrome/Firefox/Edge.
//

import Foundation

enum ReferenceImporter {
    // MARK: - Deteksi format

    static func parse(_ text: String) -> [Reference] {
        // Buang BOM (karakter tak terlihat di awal file dari Windows/EndNote).
        let trimmed = text.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: "\u{FEFF}")))
        if trimmed.range(of: #"(?m)^TY  - "#, options: .regularExpression) != nil {
            return parseRIS(trimmed)
        }
        return parseBibTeX(trimmed)
    }

    // MARK: - BibTeX

    static func parseBibTeX(_ text: String) -> [Reference] {
        let chars = Array(text)
        var refs: [Reference] = []
        var i = 0

        while i < chars.count {
            guard chars[i] == "@" else { i += 1; continue }
            // Jenis entri
            var j = i + 1
            var type = ""
            while j < chars.count, chars[j].isLetter { type.append(chars[j]); j += 1 }
            while j < chars.count, chars[j].isWhitespace { j += 1 }
            guard j < chars.count, chars[j] == "{" else { i = j; continue }
            // Cari akhir entri: kurung kurawal seimbang.
            var depth = 0
            var k = j
            while k < chars.count {
                if chars[k] == "{" { depth += 1 } else if chars[k] == "}" { depth -= 1 }
                if depth == 0 { break }
                k += 1
            }
            let body = String(chars[(j + 1)..<min(k, chars.count)])
            i = k + 1

            let lowered = type.lowercased()
            guard !["comment", "string", "preamble"].contains(lowered) else { continue }
            if let ref = bibEntry(type: lowered, body: body) { refs.append(ref) }
        }
        return refs
    }

    private static func bibEntry(type: String, body: String) -> Reference? {
        // Lewati kunci sitasi (sampai koma pertama).
        guard let comma = body.firstIndex(of: ",") else { return nil }
        let fields = bibFields(String(body[body.index(after: comma)...]))
        func f(_ name: String) -> String { cleanLaTeX(fields[name] ?? "") }

        let title = f("title")
        guard !title.isEmpty || !(fields["doi"] ?? "").isEmpty else { return nil }

        let kind: Reference.Kind
        switch type {
        case "inproceedings", "conference", "proceedings": kind = .conference
        case "book": kind = .book
        case "incollection", "inbook": kind = .chapter
        case "online", "webpage", "electronic", "www": kind = .webpage
        case "misc": kind = fields["journal"] == nil && fields["url"] != nil ? .webpage : .article
        default: kind = .article
        }

        let authorField = fields["author"] ?? fields["editor"] ?? ""
        let authors = splitAuthors(authorField).map { raw -> PersonName in
            // {World Health Organization} = nama lembaga, jangan dipecah.
            if raw.hasPrefix("{"), raw.hasSuffix("}"), !raw.dropFirst().dropLast().contains("{") {
                return PersonName(family: cleanLaTeX(raw), given: "")
            }
            return PersonName(parsing: cleanLaTeX(raw))
        }
        .filter { !$0.family.isEmpty }

        let container: String = {
            switch kind {
            case .conference, .chapter: return f("booktitle").isEmpty ? f("journal") : f("booktitle")
            case .webpage: return f("howpublished").isEmpty ? f("organization") : f("howpublished")
            default: return f("journal").isEmpty ? f("journaltitle") : f("journal")
            }
        }()

        let year = firstYear(in: f("year").isEmpty ? f("date") : f("year"))
        // URL & DOI dibaca mentah (tanda ~ di alamat jangan diubah jadi spasi).
        let urlField = (fields["url"] ?? "").replacingOccurrences(of: "\\_", with: "_")
        let rawDOI = (fields["doi"] ?? "").replacingOccurrences(of: "\\_", with: "_")
        return Reference(
            kind: kind,
            title: title,
            authors: authors,
            container: container,
            year: year,
            month: month(from: f("month")),
            day: nil,
            volume: f("volume"),
            issue: f("number").isEmpty ? f("issue") : f("number"),
            pages: f("pages").replacingOccurrences(of: "--", with: "-").replacingOccurrences(of: "–", with: "-"),
            publisher: f("publisher"),
            doi: cleanDOI(rawDOI),
            url: urlField.replacingOccurrences(of: " ", with: ""),
            accessed: Date()
        )
    }

    /// name = {nilai} | "nilai" | angka, dipisah koma.
    static func bibFields(_ body: String) -> [String: String] {
        let chars = Array(body)
        var result: [String: String] = [:]
        var i = 0
        while i < chars.count {
            while i < chars.count, chars[i].isWhitespace || chars[i] == "," { i += 1 }
            var name = ""
            while i < chars.count, chars[i] != "=", chars[i] != "," { name.append(chars[i]); i += 1 }
            guard i < chars.count, chars[i] == "=" else { break }
            i += 1
            var value = ""
            // Nilai bisa disambung dengan #.
            while i < chars.count {
                while i < chars.count, chars[i].isWhitespace { i += 1 }
                guard i < chars.count else { break }
                if chars[i] == "{" {
                    var depth = 0
                    var j = i
                    while j < chars.count {
                        if chars[j] == "{" { depth += 1 } else if chars[j] == "}" { depth -= 1 }
                        if depth == 0 { break }
                        j += 1
                    }
                    value += String(chars[(i + 1)..<min(j, chars.count)])
                    i = j + 1
                } else if chars[i] == "\"" {
                    var j = i + 1
                    var depth = 0
                    while j < chars.count {
                        if chars[j] == "{" { depth += 1 } else if chars[j] == "}" { depth -= 1 }
                        if chars[j] == "\"", depth == 0, chars[j - 1] != "\\" { break }
                        j += 1
                    }
                    value += String(chars[(i + 1)..<min(j, chars.count)])
                    i = j + 1
                } else {
                    var word = ""
                    while i < chars.count, chars[i] != ",", chars[i] != "#", !chars[i].isNewline { word.append(chars[i]); i += 1 }
                    value += word.trimmingCharacters(in: .whitespaces)
                }
                while i < chars.count, chars[i].isWhitespace { i += 1 }
                if i < chars.count, chars[i] == "#" { i += 1; continue }
                break
            }
            let key = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if !key.isEmpty { result[key] = value }
        }
        return result
    }

    /// Pisah "A and B and {C and D Ltd}" di luar kurung kurawal.
    static func splitAuthors(_ field: String) -> [String] {
        var parts: [String] = []
        var current = ""
        var depth = 0
        let chars = Array(field)
        var i = 0
        while i < chars.count {
            let c = chars[i]
            if c == "{" { depth += 1 } else if c == "}" { depth -= 1 }
            if depth == 0, c.isWhitespace, i + 4 < chars.count,
               String(chars[(i + 1)...(i + 3)]).lowercased() == "and", chars[i + 4].isWhitespace {
                parts.append(current)
                current = ""
                i += 5
                continue
            }
            current.append(c)
            i += 1
        }
        parts.append(current)
        return parts.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty && $0.lowercased() != "others" }
    }

    private static let accents: [String: String] = [
        "\\\"a": "ä", "\\\"o": "ö", "\\\"u": "ü", "\\\"A": "Ä", "\\\"O": "Ö", "\\\"U": "Ü", "\\\"e": "ë", "\\\"i": "ï",
        "\\'a": "á", "\\'e": "é", "\\'i": "í", "\\'o": "ó", "\\'u": "ú", "\\'E": "É", "\\'c": "ć", "\\'n": "ń", "\\'s": "ś", "\\'z": "ź",
        "\\`a": "à", "\\`e": "è", "\\`i": "ì", "\\`o": "ò", "\\`u": "ù",
        "\\^a": "â", "\\^e": "ê", "\\^i": "î", "\\^o": "ô", "\\^u": "û",
        "\\~n": "ñ", "\\~a": "ã", "\\~o": "õ", "\\~N": "Ñ",
        "\\c{c}": "ç", "\\c c": "ç", "\\c{C}": "Ç", "\\ss": "ß", "\\o": "ø", "\\O": "Ø", "\\aa": "å", "\\AA": "Å",
        "\\v{s}": "š", "\\v{c}": "č", "\\v{z}": "ž", "\\v{r}": "ř", "\\v{S}": "Š", "\\v{C}": "Č", "\\l": "ł", "\\L": "Ł",
    ]

    /// Ubah teks LaTeX sederhana menjadi teks biasa.
    static func cleanLaTeX(_ raw: String) -> String {
        var text = raw
        // {\"o} dan \"{o} → \"o
        text = text.replacingOccurrences(of: #"\{\\([\"'`^~=.])\{?([A-Za-z])\}?\}"#, with: "\\\\$1$2", options: .regularExpression)
        text = text.replacingOccurrences(of: #"\\([\"'`^~=.])\{([A-Za-z])\}"#, with: "\\\\$1$2", options: .regularExpression)
        for (latex, plain) in accents.sorted(by: { $0.key.count > $1.key.count }) {
            text = text.replacingOccurrences(of: latex, with: plain)
        }
        let simple = ["\\&": "&", "\\%": "%", "\\$": "$", "\\_": "_", "\\#": "#", "~": " ", "---": "—", "\\textendash": "–", "\\textemdash": "—"]
        for (latex, plain) in simple { text = text.replacingOccurrences(of: latex, with: plain) }
        // \textit{x}, \emph{x} → x
        text = text.replacingOccurrences(of: #"\\(textit|emph|textbf|mathrm|textrm|text)\s*"#, with: "", options: .regularExpression)
        text = text.replacingOccurrences(of: "{", with: "").replacingOccurrences(of: "}", with: "")
        return text.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - RIS

    static func parseRIS(_ text: String) -> [Reference] {
        var refs: [Reference] = []
        var tags: [String: [String]] = [:]

        func finish() {
            defer { tags = [:] }
            guard !tags.isEmpty else { return }
            func first(_ keys: String...) -> String {
                for key in keys { if let v = tags[key]?.first(where: { !$0.isEmpty }) { return v } }
                return ""
            }
            let title = first("TI", "T1", "CT", "BT")
            let doiSource = ["DO", "M3", "N1", "UR", "L2"].compactMap { tags[$0] }.joined().first { $0.contains("10.") } ?? ""
            let doi = cleanDOI(doiSource)
            guard !title.isEmpty || !doi.isEmpty else { return }

            let kind: Reference.Kind
            switch first("TY").uppercased() {
            case "CONF", "CPAPER", "PROC": kind = .conference
            case "BOOK", "EBOOK": kind = .book
            case "CHAP", "ECHAP": kind = .chapter
            case "ELEC", "WEB", "BLOG": kind = .webpage
            default: kind = .article
            }
            let authorKeys = ["AU", "A1", "A2"]
            var authors: [PersonName] = []
            for key in authorKeys where authors.isEmpty {
                authors = (tags[key] ?? []).map { PersonName(parsing: $0) }.filter { !$0.family.isEmpty }
            }
            let dateText = first("PY", "Y1", "DA")
            let dateParts = dateText.split(whereSeparator: { "/-. ".contains($0) }).compactMap { Int($0) }
            let sp = first("SP"), ep = first("EP")
            let pages = sp.contains("-") || ep.isEmpty ? sp : "\(sp)-\(ep)"

            refs.append(Reference(
                kind: kind,
                title: title,
                authors: authors,
                container: kind == .book ? "" : first("T2", "JF", "JO", "JA", "J2", "BT", "T3"),
                year: firstYear(in: dateText),
                month: dateParts.count > 1 && dateParts[0] > 999 && (1...12).contains(dateParts[1]) ? dateParts[1] : nil,
                day: nil,
                volume: first("VL"),
                issue: first("IS"),
                pages: pages,
                publisher: first("PB"),
                doi: doi,
                url: first("UR", "L2"),
                accessed: Date()
            ))
        }

        for rawLine in text.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: CharacterSet(charactersIn: "\u{FEFF}\r"))
            guard line.count >= 5 else { continue }
            let tag = String(line.prefix(2))
            let rest = line.dropFirst(2)
            guard rest.hasPrefix("  -") else { continue }
            let value = rest.dropFirst(3).trimmingCharacters(in: .whitespaces)
            if tag == "TY" { finish() }
            if tag == "ER" { finish(); continue }
            tags[tag, default: []].append(value)
        }
        finish()
        return refs
    }

    // MARK: - Bookmark HTML (Netscape)

    /// Nama folder bawaan browser yang tidak dijadikan kategori.
    private static let genericFolders: Set<String> = [
        "bookmarks bar", "bookmarksbar", "bookmarks toolbar", "bookmarks menu", "other bookmarks", "mobile bookmarks",
        "favorites", "favorites bar", "favourites", "bookmarks", "bilah bookmark", "bookmark lainnya", "favorit",
        "reading list", "daftar bacaan",
    ]

    /// Bookmark dari file HTML (format Netscape). Folder terdalam yang bukan folder bawaan menjadi kategori.
    static func parseBookmarksHTML(_ html: String) -> [(url: URL, title: String, folder: String?)] {
        let pattern = #"<h3[^>]*>(.*?)</h3>|<dl[\s>]|</dl\s*>|<a\s[^>]*?href\s*=\s*"([^"]+)"[^>]*>(.*?)</a>"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive, .dotMatchesLineSeparators]) else { return [] }
        let range = NSRange(html.startIndex..., in: html)
        var result: [(url: URL, title: String, folder: String?)] = []
        var seen = Set<String>()
        var stack: [String?] = []
        var pendingFolder: String?

        func text(_ match: NSTextCheckingResult, _ group: Int) -> String? {
            guard let r = Range(match.range(at: group), in: html) else { return nil }
            return decodeEntities(String(html[r]).replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression))
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }

        for match in regex.matches(in: html, range: range) {
            guard let whole = Range(match.range, in: html) else { continue }
            let token = html[whole].lowercased()
            if token.hasPrefix("<h3") {
                let name = text(match, 1) ?? ""
                pendingFolder = genericFolders.contains(name.lowercased()) ? nil : name
            } else if token.hasPrefix("</dl") {
                if !stack.isEmpty { stack.removeLast() }
            } else if token.hasPrefix("<dl") {
                stack.append(pendingFolder)
                pendingFolder = nil
            } else if let href = text(match, 2) {
                guard let url = URL(string: href), let scheme = url.scheme?.lowercased(),
                      scheme == "http" || scheme == "https", seen.insert(url.absoluteString).inserted else { continue }
                let folder = stack.last(where: { $0 != nil }) ?? nil
                result.append((url: url, title: text(match, 3) ?? "", folder: folder))
            }
        }
        return result
    }

    static func decodeEntities(_ text: String) -> String {
        var out = text
        for (entity, char) in [("&amp;", "&"), ("&lt;", "<"), ("&gt;", ">"), ("&quot;", "\""), ("&#39;", "'"), ("&apos;", "'"), ("&nbsp;", " ")] {
            out = out.replacingOccurrences(of: entity, with: char)
        }
        return out
    }

    // MARK: - Bantuan

    static func firstYear(in text: String) -> Int? {
        guard let range = text.range(of: #"(1[5-9]|20)\d{2}"#, options: .regularExpression) else { return nil }
        return Int(text[range])
    }

    static func month(from text: String) -> Int? {
        let lower = text.lowercased().trimmingCharacters(in: .whitespaces)
        if let number = Int(lower), (1...12).contains(number) { return number }
        let names = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"]
        let indo = ["jan", "feb", "mar", "apr", "mei", "jun", "jul", "agu", "sep", "okt", "nov", "des"]
        let prefix = String(lower.prefix(3))
        if let index = names.firstIndex(of: prefix) ?? indo.firstIndex(of: prefix) { return index + 1 }
        return nil
    }

    static func cleanDOI(_ raw: String) -> String {
        guard let range = raw.range(of: #"10\.\d{4,9}/\S+"#, options: .regularExpression) else { return "" }
        var doi = String(raw[range])
        while let last = doi.last, ".,;)]}\"'".contains(last) { doi.removeLast() }
        return doi
    }
}
