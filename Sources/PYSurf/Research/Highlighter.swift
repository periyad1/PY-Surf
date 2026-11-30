//
//  Highlighter.swift
//  PY-Surf
//
//  Highlight teks di halaman web. Skrip berjalan di "dunia" terpisah dari skrip
//  halaman (WKContentWorld.defaultClient), jadi situs tidak bisa membaca atau
//  mengubahnya. Highlight disimpan sebagai kutipan teks + sedikit konteks sebelumnya,
//  sehingga tetap ditemukan walau melintasi beberapa elemen (tebal, tautan, dll.).
//

import Foundation
import WebKit

enum HighlightColor: String, Codable, CaseIterable, Identifiable, Sendable {
    case yellow, green, blue, pink

    var id: String { rawValue }

    var css: String {
        switch self {
        case .yellow: return "#fff176"
        case .green: return "#b9f6ca"
        case .blue: return "#b3e5fc"
        case .pink: return "#f8bbd0"
        }
    }

    @MainActor var title: String {
        switch self {
        case .yellow: return tr("Kuning", "Yellow")
        case .green: return tr("Hijau", "Green")
        case .blue: return tr("Biru", "Blue")
        case .pink: return tr("Merah Muda", "Pink")
        }
    }
}

enum Highlighter {
    /// Memasang fungsi window.__pysurfHL (sekali per halaman).
    static let installScript = """
    if (window.__pysurfHL) { return true; }
    function textNodes() {
      if (!document.body) { return []; }
      var walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT, {
        acceptNode: function (n) {
          var p = n.parentNode;
          if (!p) { return NodeFilter.FILTER_REJECT; }
          var t = p.nodeName;
          if (t === 'SCRIPT' || t === 'STYLE' || t === 'NOSCRIPT' || t === 'TEXTAREA') { return NodeFilter.FILTER_REJECT; }
          return NodeFilter.FILTER_ACCEPT;
        }
      });
      var nodes = [], n;
      while ((n = walker.nextNode())) { nodes.push(n); }
      return nodes;
    }
    function build() {
      var text = '', map = [];
      textNodes().forEach(function (n) { map.push({ node: n, start: text.length }); text += n.nodeValue; });
      return { text: text, map: map };
    }
    function normalize(raw) {
      var out = '', idx = [], ws = false;
      for (var i = 0; i < raw.length; i++) {
        var c = raw[i];
        if (/\\s/.test(c)) {
          if (!ws && out.length) { out += ' '; idx.push(i); }
          ws = true;
        } else { out += c; idx.push(i); ws = false; }
      }
      return { text: out, idx: idx };
    }
    function locate(quote, prefix) {
      var b = build(), n = normalize(b.text);
      var q = normalize(quote).text.trim();
      if (!q) { return null; }
      var p = normalize(prefix || '').text.trim();
      var best = -1, pos = -1, from = 0;
      while ((pos = n.text.indexOf(q, from)) !== -1) {
        if (best === -1) { best = pos; }
        if (!p) { break; }
        var before = n.text.slice(Math.max(0, pos - p.length - 2), pos).trim();
        if (before.slice(-p.length) === p) { best = pos; break; }
        from = pos + 1;
      }
      if (best === -1) { return null; }
      return { map: b.map, start: n.idx[best], end: n.idx[best + q.length - 1] + 1 };
    }
    function wrap(map, start, end, id, color) {
      map.forEach(function (m) {
        var len = m.node.nodeValue.length;
        var s = Math.max(start, m.start), e = Math.min(end, m.start + len);
        if (s >= e) { return; }
        var a = s - m.start, bEnd = e - m.start;
        var target = m.node;
        if (a > 0) { target = target.splitText(a); }
        if (bEnd - a < target.nodeValue.length) { target.splitText(bEnd - a); }
        if (!target.nodeValue.trim()) { return; }
        var mark = document.createElement('mark');
        mark.className = 'pysurf-hl';
        mark.setAttribute('data-pysurf-id', id);
        mark.style.backgroundColor = color;
        mark.style.color = '#111';
        mark.style.borderRadius = '2px';
        target.parentNode.insertBefore(mark, target);
        mark.appendChild(target);
      });
    }
    window.__pysurfHL = {
      apply: function (id, quote, prefix, color) {
        if (document.querySelector('mark[data-pysurf-id="' + id + '"]')) { return true; }
        var r = locate(quote, prefix);
        if (!r) { return false; }
        wrap(r.map, r.start, r.end, id, color);
        return true;
      },
      remove: function (id) {
        document.querySelectorAll('mark[data-pysurf-id="' + id + '"]').forEach(function (m) {
          var parent = m.parentNode;
          while (m.firstChild) { parent.insertBefore(m.firstChild, m); }
          parent.removeChild(m);
          parent.normalize();
        });
        return true;
      },
      scrollTo: function (id) {
        var m = document.querySelector('mark[data-pysurf-id="' + id + '"]');
        if (!m) { return false; }
        m.scrollIntoView({ behavior: 'smooth', block: 'center' });
        return true;
      },
      selection: function () {
        var s = window.getSelection();
        if (!s || s.isCollapsed || !s.rangeCount || !document.body) { return null; }
        var r = s.getRangeAt(0);
        var quote = r.toString();
        if (!quote.trim()) { return null; }
        var pre = document.createRange();
        pre.setStart(document.body, 0);
        pre.setEnd(r.startContainer, r.startOffset);
        var before = pre.toString();
        s.removeAllRanges();
        return { quote: quote, prefix: before.slice(-40) };
      }
    };
    return true;
    """
}

// MARK: - Highlight di tab

extension BrowserTab {
    @discardableResult
    private func callHighlighter(_ body: String, arguments: [String: Any] = [:]) async -> Any? {
        guard !isSuspended, !isPDF else { return nil }
        _ = try? await webView.callAsyncJavaScript(Highlighter.installScript, arguments: [:], in: nil, contentWorld: .defaultClient)
        return try? await webView.callAsyncJavaScript(body, arguments: arguments, in: nil, contentWorld: .defaultClient)
    }

    /// Highlight teks yang sedang dipilih dan simpan ke catatan halaman.
    func highlightSelection(color: HighlightColor) async {
        guard let manager, !manager.isPrivate, let workspaceID = manager.workspaceID,
              let page = displayURL else { return }
        guard let selection = await callHighlighter("return window.__pysurfHL.selection();") as? [String: Any],
              let quote = selection["quote"] as? String else {
            NSSound.beep()
            return
        }
        let highlight = PageHighlight(quote: quote, prefix: selection["prefix"] as? String ?? "", color: color)
        await callHighlighter(
            "return window.__pysurfHL.apply(id, quote, prefix, color);",
            arguments: ["id": highlight.id.uuidString, "quote": highlight.quote, "prefix": highlight.prefix, "color": color.css]
        )
        manager.services.notes.addHighlight(highlight, page: page, title: title, doi: article?.doi ?? "", workspace: workspaceID)
    }

    /// Tampilkan kembali highlight yang tersimpan untuk halaman ini.
    func restoreHighlights() async {
        guard let manager, !manager.isPrivate, let workspaceID = manager.workspaceID, let page = displayURL,
              let note = manager.services.notes.note(for: page, workspace: workspaceID), !note.highlights.isEmpty else { return }
        for highlight in note.highlights {
            await callHighlighter(
                "return window.__pysurfHL.apply(id, quote, prefix, color);",
                arguments: ["id": highlight.id.uuidString, "quote": highlight.quote, "prefix": highlight.prefix, "color": highlight.color.css]
            )
        }
    }

    func removeHighlight(_ highlight: PageHighlight) async {
        await callHighlighter("return window.__pysurfHL.remove(id);", arguments: ["id": highlight.id.uuidString])
    }

    func scrollToHighlight(_ highlight: PageHighlight) async {
        let found = await callHighlighter("return window.__pysurfHL.scrollTo(id);", arguments: ["id": highlight.id.uuidString]) as? Bool
        if found != true {
            // Mungkin halaman baru selesai dimuat: pasang lagi, lalu coba sekali lagi.
            await restoreHighlights()
            await callHighlighter("return window.__pysurfHL.scrollTo(id);", arguments: ["id": highlight.id.uuidString])
        }
    }
}
