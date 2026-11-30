//
//  ArticleDetector.swift
//  PY-Surf
//
//  Membaca metadata artikel ilmiah di halaman (tag meta citation_*, Dublin Core,
//  PRISM, dan DOI di alamat), lalu mengambil data lengkap dari DOI.
//  Didukung oleh IEEE Xplore, ScienceDirect, SpringerLink, MDPI, Wiley, Taylor &
//  Francis, ACM, Garuda, jurnal OJS (termasuk banyak jurnal SINTA), serta halaman
//  yang menuliskan DOI-nya (Scopus, Semantic Scholar, ResearchGate, dll.).
//

import Foundation
import WebKit

/// Yang terbaca dari halaman.
struct ArticleInfo: Sendable, Equatable {
    var doi: String
    var title: String
    var authors: [String]
    var journal: String
    var date: String
    var volume: String
    var issue: String
    var firstPage: String
    var lastPage: String
    var publisher: String
    var isConference: Bool
    /// Alamat PDF dari tag citation_pdf_url (jika ada).
    var pdfURL: URL?
    var pageURL: String
    var pageTitle: String
    var host: String

    /// True jika halaman ini memang artikel/makalah (bukan sekadar halaman web).
    var isArticle: Bool { !doi.isEmpty || (!title.isEmpty && (!authors.isEmpty || !journal.isEmpty)) }

    init?(json: Any?, pageURL: URL?, pageTitle: String) {
        guard let dict = json as? [String: Any] else { return nil }
        func s(_ key: String) -> String { (dict[key] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines) }
        doi = ArticleDetector.normalizeDOI(s("doi"))
        title = s("title")
        authors = (dict["authors"] as? [String] ?? []).filter { !$0.isEmpty }
        journal = s("journal")
        date = s("date")
        volume = s("volume")
        issue = s("issue")
        firstPage = s("firstPage")
        lastPage = s("lastPage")
        publisher = s("publisher")
        isConference = (dict["conference"] as? Bool) ?? false
        let pdf = s("pdf")
        pdfURL = pdf.isEmpty ? nil : URL(string: pdf, relativeTo: pageURL)?.absoluteURL
        self.pageURL = pageURL?.absoluteString ?? ""
        self.pageTitle = pageTitle
        host = pageURL?.host() ?? ""
    }

    /// Referensi dari metadata halaman saja (tanpa DOI, atau saat doi.org tidak bisa dihubungi).
    func makeReference() -> Reference {
        let dateParts = date.split(whereSeparator: { "-/ ".contains($0) }).compactMap { Int($0) }
        let year = dateParts.first { $0 > 999 }
        let kind: Reference.Kind = isArticle ? (isConference ? .conference : .article) : .webpage
        let pages = [firstPage, lastPage].filter { !$0.isEmpty }.joined(separator: "-")
        return Reference(
            kind: kind,
            title: Reference.clean(title.isEmpty ? pageTitle : title),
            authors: authors.map { PersonName(parsing: $0) },
            container: kind == .webpage ? (publisher.isEmpty ? host : publisher) : journal,
            year: year,
            month: dateParts.count > 1 && dateParts[0] > 999 ? dateParts[1] : nil,
            day: dateParts.count > 2 && dateParts[0] > 999 ? dateParts[2] : nil,
            volume: volume,
            issue: issue,
            pages: pages,
            publisher: publisher,
            doi: doi,
            url: pageURL,
            accessed: Date()
        )
    }
}

enum ArticleDetector {
    /// Dijalankan di halaman; hanya membaca tag meta, tidak mengubah apa pun.
    static let script = """
    (function () {
      function metas(names) {
        var out = [];
        names.forEach(function (n) {
          document.querySelectorAll('meta[name="' + n + '"], meta[property="' + n + '"]').forEach(function (m) {
            var c = (m.getAttribute('content') || '').trim();
            if (c) out.push(c);
          });
        });
        return out;
      }
      function first(names) { var v = metas(names); return v.length ? v[0] : ''; }
      var doi = first(['citation_doi', 'prism.doi', 'bepress_citation_doi', 'dc.identifier', 'DC.identifier', 'dc.Identifier', 'DC.Identifier']);
      try {
        if (!doi && window.xplGlobal && xplGlobal.document && xplGlobal.document.metadata) {
          doi = xplGlobal.document.metadata.doi || '';
        }
      } catch (e) {}
      if (!/10\\.\\d{4,9}\\//.test(doi)) {
        var m = location.href.match(/10\\.\\d{4,9}\\/[^?#&\\s"<>]+/);
        doi = m ? decodeURIComponent(m[0]) : '';
      }
      // DOI yang tertulis di halaman dengan label "DOI" (mis. Scopus).
      if (!doi && document.body) {
        var text = (document.body.innerText || '').slice(0, 30000);
        var labeled = text.match(/\\bDOI\\b\\s*:?\\s*(?:https?:\\/\\/(?:dx\\.)?doi\\.org\\/)?(10\\.\\d{4,9}\\/[^\\s"<>]+)/i);
        if (labeled) doi = labeled[1];
      }
      // Atau satu-satunya tautan doi.org di halaman.
      if (!doi) {
        var found = {};
        document.querySelectorAll('a[href*="doi.org/10."]').forEach(function (a) {
          var hit = (a.getAttribute('href') || '').match(/10\\.\\d{4,9}\\/[^?#&\\s"<>]+/);
          if (hit) found[decodeURIComponent(hit[0]).toLowerCase()] = decodeURIComponent(hit[0]);
        });
        var keys = Object.keys(found);
        if (keys.length === 1) doi = found[keys[0]];
      }
      var title = first(['citation_title', 'dc.title', 'DC.title', 'prism.title']);
      try {
        if (!title && window.xplGlobal && xplGlobal.document && xplGlobal.document.metadata) {
          title = xplGlobal.document.metadata.title || '';
        }
      } catch (e) {}
      var conference = first(['citation_conference_title']);
      return {
        doi: doi,
        title: title,
        authors: metas(['citation_author', 'dc.creator', 'DC.creator', 'DC.Creator']),
        journal: first(['citation_journal_title', 'citation_conference_title', 'citation_inbook_title', 'prism.publicationName']),
        conference: conference !== '',
        date: first(['citation_publication_date', 'citation_date', 'citation_online_date', 'citation_year', 'prism.publicationDate', 'dc.date', 'DC.date']),
        volume: first(['citation_volume', 'prism.volume']),
        issue: first(['citation_issue', 'prism.number']),
        firstPage: first(['citation_firstpage', 'prism.startingPage']),
        lastPage: first(['citation_lastpage', 'prism.endingPage']),
        publisher: first(['citation_publisher', 'dc.publisher', 'DC.publisher', 'og:site_name']),
        pdf: first(['citation_pdf_url', 'eprints.document_url'])
      };
    })();
    """

    /// "https://doi.org/10.1109/ABC.2020.123." → "10.1109/ABC.2020.123"
    static func normalizeDOI(_ raw: String) -> String {
        guard let range = raw.range(of: #"10\.\d{4,9}/\S+"#, options: .regularExpression) else { return "" }
        var doi = String(raw[range])
        while let last = doi.last, ".,;)]}\"'".contains(last) { doi.removeLast() }
        for suffix in ["/full", "/pdf", "/abstract", "/epdf", "/html"] where doi.lowercased().hasSuffix(suffix) {
            doi.removeLast(suffix.count)
        }
        return doi
    }

    /// Ambil data lengkap dari doi.org (CSL-JSON). Hanya nomor DOI yang dikirim.
    static func fetchReference(doi: String, fallbackURL: String) async -> Reference? {
        guard let encoded = doi.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let url = URL(string: "https://doi.org/\(encoded)") else { return nil }
        var request = URLRequest(url: url)
        request.setValue("application/vnd.citationstyles.csl+json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 15
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return Reference(cslJSON: data, fallbackURL: fallbackURL)
    }
}

extension BrowserTab {
    /// Baca metadata artikel di halaman yang sedang terbuka.
    func detectArticle() async -> ArticleInfo? {
        guard !isSuspended, let pageURL = webView.url,
              let scheme = pageURL.scheme?.lowercased(), scheme == "http" || scheme == "https" else { return nil }
        let pageTitle = title
        return await withCheckedContinuation { continuation in
            webView.evaluateJavaScript(ArticleDetector.script) { result, _ in
                continuation.resume(returning: ArticleInfo(json: result, pageURL: pageURL, pageTitle: pageTitle))
            }
        }
    }
}
