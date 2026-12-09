//
//  CitationStyles.swift
//  PY-Surf
//
//  Gaya sitasi tambahan (1.1): Harvard (Cite Them Right), Chicago author-date (17th),
//  Vancouver (ICMJE/NLM), dan MLA 9. Disusun di Mac ini, tanpa internet, dengan huruf miring.
//

import Foundation

extension CitationFormatter {

    // MARK: - Bantuan bersama

    /// "8 December 2026"
    static func dayMonthYear(_ date: Date) -> String {
        let c = Calendar(identifier: .gregorian).dateComponents([.day, .month, .year], from: date)
        return "\(c.day ?? 1) \(englishMonth(c.month ?? 1)) \(c.year ?? 2000)"
    }

    /// "December 8, 2026"
    static func monthDayYear(_ date: Date) -> String {
        let c = Calendar(identifier: .gregorian).dateComponents([.day, .month, .year], from: date)
        return "\(englishMonth(c.month ?? 1)) \(c.day ?? 1), \(c.year ?? 2000)"
    }

    /// MLA: "8 Dec. 2026"
    static func mlaDate(_ date: Date) -> String {
        let c = Calendar(identifier: .gregorian).dateComponents([.day, .month, .year], from: date)
        return "\(c.day ?? 1) \(mlaMonth(c.month ?? 1)) \(c.year ?? 2000)"
    }

    static func mlaMonth(_ month: Int) -> String {
        ["Jan.", "Feb.", "Mar.", "Apr.", "May", "June", "July", "Aug.", "Sept.", "Oct.", "Nov.", "Dec."][safe: month - 1] ?? ""
    }

    /// "Budi Santoso" (nama depan lalu nama keluarga).
    static func natural(_ name: PersonName) -> String {
        name.given.isEmpty ? name.family : "\(name.given) \(name.family)"
    }

    /// "Santoso, Budi" (nama keluarga dulu).
    static func inverted(_ name: PersonName) -> String {
        name.given.isEmpty ? name.family : "\(name.family), \(name.given)"
    }

    /// Tautan untuk akhir entri: DOI bila ada, selain itu URL.
    static func linkText(_ ref: Reference) -> String {
        ref.doi.isEmpty ? ref.url : ref.doiURL
    }

    static func yearText(_ ref: Reference) -> String {
        ref.year.map(String.init) ?? "n.d."
    }

    // MARK: - Harvard (Cite Them Right)

    static func harvardAuthors(_ authors: [PersonName]) -> String {
        let names = authors.map { $0.initials.isEmpty ? $0.family : "\($0.family), \($0.initials)" }
        switch names.count {
        case 0: return ""
        case 1: return names[0]
        case 2: return "\(names[0]) and \(names[1])"
        case 3: return "\(names[0]), \(names[1]) and \(names[2])"
        default: return "\(names[0]) et al."
        }
    }

    static func harvard(_ ref: Reference) -> CitationText {
        var out = CitationText()
        let authors = harvardAuthors(ref.authors)
        let who = authors.isEmpty ? (ref.kind == .webpage && !ref.container.isEmpty ? ref.container : "") : authors
        let year = yearText(ref)

        if who.isEmpty {
            out.add(ref.title, italic: ref.kind == .book || ref.kind == .webpage)
            out.add(" (\(year)) ")
        } else {
            out.add("\(who) (\(year)) ")
            switch ref.kind {
            case .book, .webpage: out.add(ref.title, italic: true)
            default: out.add("‘\(ref.title)’")
            }
        }

        switch ref.kind {
        case .article:
            if !ref.container.isEmpty {
                out.add(", ")
                out.add(ref.container, italic: true)
            }
            if !ref.volume.isEmpty { out.add(", \(ref.volume)" + (ref.issue.isEmpty ? "" : "(\(ref.issue))")) }
            if !ref.pages.isEmpty { out.add(ref.lastPage.isEmpty ? ", p. \(dashed(ref.pages))" : ", pp. \(dashed(ref.pages))") }
            out.add(".")
        case .conference, .chapter:
            if !ref.container.isEmpty {
                out.add(", in ")
                out.add(ref.container, italic: true)
            }
            out.add(".")
            if !ref.publisher.isEmpty { out.add(" \(endingWithPeriod(ref.publisher))") }
            if !ref.pages.isEmpty { out.add(" pp. \(dashed(ref.pages)).") }
        case .book:
            out.add(".")
            if !ref.publisher.isEmpty { out.add(" \(endingWithPeriod(ref.publisher))") }
        case .webpage:
            out.add(".")
        }

        let link = linkText(ref)
        if !ref.doi.isEmpty {
            out.add(" Available at: \(link)")
            out.add(".")
        } else if !link.isEmpty {
            out.add(" Available at: \(link) (Accessed: \(dayMonthYear(ref.accessed))).")
        }
        return trimmed(out)
    }

    // MARK: - Chicago author-date (17th)

    static func chicagoAuthors(_ authors: [PersonName]) -> String {
        guard let first = authors.first else { return "" }
        if authors.count > 10 {
            let shown = [inverted(first)] + authors.dropFirst().prefix(6).map(natural)
            return shown.joined(separator: ", ") + ", et al."
        }
        switch authors.count {
        case 1: return inverted(first)
        case 2: return "\(inverted(first)), and \(natural(authors[1]))"
        default:
            let middle = authors.dropFirst().dropLast().map(natural)
            return ([inverted(first)] + middle).joined(separator: ", ") + ", and " + natural(authors[authors.count - 1])
        }
    }

    static func chicago(_ ref: Reference) -> CitationText {
        var out = CitationText()
        let authors = chicagoAuthors(ref.authors)
        let year = ref.year.map(String.init) ?? "n.d."
        let quotedTitle = "“\(endingWithPeriod(ref.title))”"

        if authors.isEmpty {
            if ref.kind == .book { out.add(endingWithPeriod(ref.title), italic: true) } else { out.add(quotedTitle) }
            out.add(" \(year). ")
        } else {
            out.add("\(endingWithPeriod(authors)) \(year). ")
            if ref.kind == .book { out.add(endingWithPeriod(ref.title), italic: true); out.add(" ") } else { out.add(quotedTitle + " ") }
        }

        switch ref.kind {
        case .article:
            if !ref.container.isEmpty {
                out.add(ref.container, italic: true)
                if !ref.volume.isEmpty { out.add(" \(ref.volume)") }
                if !ref.issue.isEmpty { out.add(" (\(ref.issue))") }
                if !ref.pages.isEmpty { out.add(": \(dashed(ref.pages))") }
                out.add(". ")
            }
        case .conference, .chapter:
            if !ref.container.isEmpty {
                out.add("In ")
                out.add(ref.container, italic: true)
                out.add(ref.pages.isEmpty ? ". " : ", \(dashed(ref.pages)). ")
            }
            if !ref.publisher.isEmpty { out.add(endingWithPeriod(ref.publisher) + " ") }
        case .book:
            if !ref.publisher.isEmpty { out.add(endingWithPeriod(ref.publisher) + " ") }
        case .webpage:
            if !ref.container.isEmpty, ref.container != ref.title { out.add(endingWithPeriod(ref.container) + " ") }
            out.add("Accessed \(monthDayYear(ref.accessed)). ")
        }

        let link = linkText(ref)
        if !link.isEmpty { out.add(endingWithPeriod(link)) }
        return trimmed(out)
    }

    // MARK: - Vancouver (ICMJE / NLM)

    static func vancouverAuthors(_ authors: [PersonName]) -> String {
        let names = authors.map { name -> String in
            let initials = name.given.split(whereSeparator: { $0 == " " || $0 == "-" })
                .compactMap { $0.first.map(String.init) }.joined()
            return initials.isEmpty ? name.family : "\(name.family) \(initials)"
        }
        if names.count > 6 { return names.prefix(6).joined(separator: ", ") + ", et al." }
        return names.joined(separator: ", ")
    }

    static func vancouver(_ ref: Reference) -> CitationText {
        var out = CitationText()
        let authors = vancouverAuthors(ref.authors)
        if !authors.isEmpty { out.add(endingWithPeriod(authors) + " ") }
        let year = ref.year.map(String.init) ?? ""

        switch ref.kind {
        case .article:
            out.add(endingWithPeriod(ref.title) + " ")
            if !ref.container.isEmpty { out.add(endingWithPeriod(ref.container) + " ") }
            var tail = year
            if !ref.volume.isEmpty { tail += ";\(ref.volume)" }
            if !ref.issue.isEmpty { tail += "(\(ref.issue))" }
            if !ref.pages.isEmpty { tail += ":\(ref.pages.replacingOccurrences(of: "--", with: "-"))" }
            if !tail.isEmpty { out.add(tail + ". ") }
            if !ref.doi.isEmpty { out.add("doi:\(ref.doi)") }
            else if !ref.url.isEmpty { out.add("Available from: \(ref.url)") }
        case .book:
            out.add(endingWithPeriod(ref.title) + " ")
            let pub = [ref.publisher, year].filter { !$0.isEmpty }.joined(separator: "; ")
            if !pub.isEmpty { out.add(pub + ". ") }
            if !ref.doi.isEmpty { out.add("doi:\(ref.doi)") }
        case .conference, .chapter:
            out.add(endingWithPeriod(ref.title) + " ")
            if !ref.container.isEmpty { out.add("In: \(endingWithPeriod(ref.container)) ") }
            let pub = [ref.publisher, year].filter { !$0.isEmpty }.joined(separator: "; ")
            if !pub.isEmpty { out.add(pub + ". ") }
            if !ref.pages.isEmpty { out.add("p. \(ref.pages.replacingOccurrences(of: "--", with: "-")). ") }
            if !ref.doi.isEmpty { out.add("doi:\(ref.doi)") }
        case .webpage:
            out.add("\(ref.title) [Internet]. ")
            if !ref.container.isEmpty, ref.container != ref.title { out.add(ref.container + "; ") }
            let cited = vancouverDate(ref.accessed)
            out.add(year.isEmpty ? "[cited \(cited)]. " : "\(year) [cited \(cited)]. ")
            out.add("Available from: \(ref.url)")
        }
        return trimmed(out)
    }

    /// "2026 Dec 8"
    static func vancouverDate(_ date: Date) -> String {
        let c = Calendar(identifier: .gregorian).dateComponents([.day, .month, .year], from: date)
        let month = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][safe: (c.month ?? 1) - 1] ?? ""
        return "\(c.year ?? 2000) \(month) \(c.day ?? 1)"
    }

    // MARK: - MLA 9

    static func mlaAuthors(_ authors: [PersonName]) -> String {
        guard let first = authors.first else { return "" }
        switch authors.count {
        case 1: return inverted(first)
        case 2: return "\(inverted(first)), and \(natural(authors[1]))"
        default: return "\(inverted(first)), et al"
        }
    }

    static func mla(_ ref: Reference) -> CitationText {
        var out = CitationText()
        let authors = mlaAuthors(ref.authors)
        if !authors.isEmpty { out.add(endingWithPeriod(authors) + " ") }

        if ref.kind == .book {
            out.add(endingWithPeriod(ref.title), italic: true)
            out.add(" ")
        } else {
            out.add("“\(endingWithPeriod(ref.title))” ")
        }

        // Elemen wadah dipisah koma: Wadah, vol., no., Penerbit, Tahun, pp.
        var parts: [CitationText.Segment] = []
        if ref.kind != .book, !ref.container.isEmpty, ref.container != ref.title {
            parts.append(.init(text: ref.container, italic: true))
        }
        if !ref.volume.isEmpty { parts.append(.init(text: "vol. \(ref.volume)", italic: false)) }
        if !ref.issue.isEmpty { parts.append(.init(text: "no. \(ref.issue)", italic: false)) }
        if ref.kind != .article, !ref.publisher.isEmpty { parts.append(.init(text: ref.publisher, italic: false)) }
        if let year = ref.year {
            if ref.kind == .webpage, let month = ref.month {
                parts.append(.init(text: (ref.day.map { "\($0) " } ?? "") + "\(mlaMonth(month)) \(year)", italic: false))
            } else {
                parts.append(.init(text: String(year), italic: false))
            }
        }
        if !ref.pages.isEmpty {
            parts.append(.init(text: (ref.lastPage.isEmpty ? "p. " : "pp. ") + dashed(ref.pages), italic: false))
        }
        let link = linkText(ref)
        if !link.isEmpty { parts.append(.init(text: link, italic: false)) }

        for (index, part) in parts.enumerated() {
            if index > 0 { out.add(", ") }
            out.add(part.text, italic: part.italic)
        }
        if !parts.isEmpty { out.add(".") }
        if ref.kind == .webpage { out.add(" Accessed \(mlaDate(ref.accessed)).") }
        return trimmed(out)
    }
}
