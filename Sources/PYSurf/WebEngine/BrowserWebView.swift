//
//  BrowserWebView.swift
//  PY-Surf
//
//  WKWebView dengan menu klik kanan yang berfungsi penuh.
//
//  Menu bawaan WKWebView menampilkan "Download Linked File" dan "Download Image",
//  tetapi tanpa penanganan dari aplikasi keduanya tidak melakukan apa-apa.
//
//  Cara PY-Surf mencari alamat link/gambar yang diklik kanan:
//  1. Periksa SEMUA elemen yang bertumpuk di titik klik (elementsFromPoint),
//     karena situs seperti Google Images menaruh lapisan transparan di atas gambar.
//  2. Jika tidak ketemu (mis. di dalam iframe), jalankan aksi bawaan WebKit
//     "buka di jendela baru" dan cegat permintaannya (lihat BrowserTab).
//  Gambar yang tertanam (data:image/…;base64) disimpan langsung tanpa WebKit.
//

import AppKit
import SwiftUI
import WebKit

final class BrowserWebView: WKWebView {
    weak var tab: BrowserTab?

    /// Titik klik kanan terakhir, dalam koordinat halaman (CSS px, dari kiri atas).
    private var lastMenuPoint: CGPoint?

    private enum MenuID {
        static let downloadLink = "WKMenuItemIdentifierDownloadLinkedFile"
        static let downloadImage = "WKMenuItemIdentifierDownloadImage"
        static let openLink = "WKMenuItemIdentifierOpenLinkInNewWindow"
        static let openImage = "WKMenuItemIdentifierOpenImageInNewWindow"
        static let openFrame = "WKMenuItemIdentifierOpenFrameInNewWindow"
    }

    private enum Target: String {
        case link
        case image
    }

    override func willOpenMenu(_ menu: NSMenu, with event: NSEvent) {
        super.willOpenMenu(menu, with: event)

        let point = convert(event.locationInWindow, from: nil)
        let scale = max(pageZoom * magnification, 0.01)
        let top = isFlipped ? point.y : bounds.height - point.y
        lastMenuPoint = CGPoint(x: point.x / scale, y: top / scale)

        let openLink = menu.items.first { $0.identifier?.rawValue == MenuID.openLink }
        let openImage = menu.items.first { $0.identifier?.rawValue == MenuID.openImage }

        for item in menu.items {
            switch item.identifier?.rawValue {
            case MenuID.downloadLink:
                item.title = tr("Unduh File dari Link", "Download Linked File")
                item.representedObject = openLink
                item.target = self
                item.action = #selector(downloadLinkedFile(_:))
            case MenuID.downloadImage:
                item.title = tr("Unduh Gambar", "Download Image")
                item.representedObject = openImage
                item.target = self
                item.action = #selector(downloadImage(_:))
            case MenuID.openLink:
                item.title = tr("Buka Link di Tab Baru", "Open Link in New Tab")
            case MenuID.openImage:
                item.title = tr("Buka Gambar di Tab Baru", "Open Image in New Tab")
            case MenuID.openFrame:
                item.title = tr("Buka Frame di Tab Baru", "Open Frame in New Tab")
            default:
                break
            }
        }

        // "… Sebagai…": selalu tanyakan lokasi untuk unduhan ini.
        for (id, title, action) in [
            (MenuID.downloadLink, tr("Unduh File Sebagai…", "Download Linked File As…"), #selector(downloadLinkedFileAs(_:))),
            (MenuID.downloadImage, tr("Unduh Gambar Sebagai…", "Download Image As…"), #selector(downloadImageAs(_:))),
        ] {
            guard let index = menu.items.firstIndex(where: { $0.identifier?.rawValue == id }) else { continue }
            let original = menu.items[index]
            let asItem = NSMenuItem(title: title, action: action, keyEquivalent: "")
            asItem.target = self
            asItem.representedObject = original.representedObject
            menu.insertItem(asItem, at: index + 1)
        }

        addHighlightMenu(to: menu)
    }

    // MARK: - Highlight teks terpilih

    /// Ada teks terpilih (WebKit menampilkan "Copy")? Tambahkan submenu Highlight.
    private func addHighlightMenu(to menu: NSMenu) {
        guard let manager = tab?.manager,
              let copyIndex = menu.items.firstIndex(where: { $0.identifier?.rawValue == "WKMenuItemIdentifierCopy" }) else { return }

        // Salin dengan sitasi (juga di jendela private: hanya menyalin, tidak menyimpan apa pun).
        let citeMenu = NSMenu()
        let inText = NSMenuItem(title: tr("Kutipan + Sitasi dalam Teks", "Quote + In-text Citation"),
                                action: #selector(copyWithCitation(_:)), keyEquivalent: "")
        inText.target = self
        inText.representedObject = false
        citeMenu.addItem(inText)
        let withRef = NSMenuItem(title: tr("Kutipan + Daftar Pustaka", "Quote + Reference Entry"),
                                 action: #selector(copyWithCitation(_:)), keyEquivalent: "")
        withRef.target = self
        withRef.representedObject = true
        citeMenu.addItem(withRef)
        let cite = NSMenuItem(title: tr("Salin dengan Sitasi (APA)", "Copy with Citation (APA)"), action: nil, keyEquivalent: "")
        cite.image = NSImage(systemSymbolName: "quote.opening", accessibilityDescription: nil)
        cite.submenu = citeMenu
        menu.insertItem(cite, at: copyIndex + 1)

        guard !manager.isPrivate else { return }

        let submenu = NSMenu()
        for color in HighlightColor.allCases {
            let item = NSMenuItem(title: color.title, action: #selector(highlightFromMenu(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = color.rawValue
            item.image = NSImage(systemSymbolName: "circle.fill", accessibilityDescription: nil)?
                .withSymbolConfiguration(.init(paletteColors: [NSColor(Color(hex: color.css))]))
            submenu.addItem(item)
        }
        let highlight = NSMenuItem(title: tr("Highlight", "Highlight"), action: nil, keyEquivalent: "")
        highlight.image = NSImage(systemSymbolName: "highlighter", accessibilityDescription: nil)
        highlight.submenu = submenu
        menu.insertItem(highlight, at: copyIndex + 2)
    }

    @objc private func copyWithCitation(_ sender: NSMenuItem) {
        guard let tab else { return }
        let includeReference = sender.representedObject as? Bool ?? false
        Task { await tab.copySelectionWithCitation(includeReference: includeReference) }
    }

    @objc private func highlightFromMenu(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let color = HighlightColor(rawValue: raw), let tab else { return }
        Task { await tab.highlightSelection(color: color) }
    }

    @objc private func downloadLinkedFile(_ sender: NSMenuItem) {
        resolveAndDownload(.link, fallback: sender.representedObject as? NSMenuItem)
    }

    @objc private func downloadImage(_ sender: NSMenuItem) {
        resolveAndDownload(.image, fallback: sender.representedObject as? NSMenuItem)
    }

    @objc private func downloadLinkedFileAs(_ sender: NSMenuItem) {
        tab?.manager?.services.downloads.askForNextDownload()
        resolveAndDownload(.link, fallback: sender.representedObject as? NSMenuItem)
    }

    @objc private func downloadImageAs(_ sender: NSMenuItem) {
        tab?.manager?.services.downloads.askForNextDownload()
        resolveAndDownload(.image, fallback: sender.representedObject as? NSMenuItem)
    }

    // MARK: - Mencari alamat

    private func resolveAndDownload(_ target: Target, fallback: NSMenuItem?) {
        guard let point = lastMenuPoint else {
            useFallback(fallback, target: target)
            return
        }

        let script = """
        (function (x, y, wanted) {
          var stack = document.elementsFromPoint(x, y);
          var i, el;
          if (wanted === 'image') {
            for (i = 0; i < stack.length; i++) {
              el = stack[i];
              if (el.tagName === 'IMG' && (el.currentSrc || el.src)) return el.currentSrc || el.src;
            }
            for (i = 0; i < stack.length; i++) {
              var bg = getComputedStyle(stack[i]).backgroundImage || '';
              var m = bg.match(/url\\(["']?(.*?)["']?\\)/);
              if (m && m[1]) return new URL(m[1], document.baseURI).href;
            }
          } else {
            for (i = 0; i < stack.length; i++) {
              el = stack[i];
              var a = el.closest ? el.closest('a[href]') : null;
              if (a && a.href) return a.href;
            }
          }
          return '';
        })(\(point.x), \(point.y), '\(target.rawValue)')
        """

        Log.download.info("klik kanan \(target.rawValue, privacy: .public) di titik \(Double(point.x)), \(Double(point.y))")
        evaluateJavaScript(script) { [weak self] result, error in
            MainActor.assumeIsolated {
                Log.download.info("hasil cari alamat: \(String(describing: result), privacy: .public) error: \(String(describing: error), privacy: .public)")
                guard let self else { return }
                if let text = result as? String, !text.isEmpty, let url = URL(string: text) {
                    self.download(url)
                } else {
                    self.useFallback(fallback, target: target)
                }
            }
        }
    }

    /// Jalur cadangan: aksi bawaan WebKit "buka di jendela baru", dicegat BrowserTab.
    private func useFallback(_ openItem: NSMenuItem?, target: Target) {
        guard let openItem, let action = openItem.action, let tab else {
            reportFailure(target, target == .image
                ? tr("Alamat gambar di titik ini tidak ditemukan.", "No image address was found at this spot.")
                : tr("Alamat link di titik ini tidak ditemukan.", "No link address was found at this spot."))
            return
        }
        tab.downloadNextNewWindowRequest()
        NSApp.sendAction(action, to: openItem.target, from: openItem)
    }

    // MARK: - Mengunduh

    private func download(_ url: URL) {
        guard let manager = tab?.manager else { return }
        let downloads = manager.services.downloads
        let isPrivate = manager.isPrivate

        switch url.scheme?.lowercased() {
        case "http", "https":
            startDownload(using: URLRequest(url: url)) { download in
                downloads.track(download, isPrivate: isPrivate)
            }
        case "data":
            downloads.save(dataURL: url, isPrivate: isPrivate)
        default:
            let scheme = url.scheme ?? "?"
            reportFailure(.image, tr("Alamat jenis \"\(scheme)\" tidak bisa diunduh.", "\"\(scheme)\" addresses can't be downloaded."))
        }
    }

    private func reportFailure(_ target: Target, _ message: String) {
        tab?.manager?.services.downloads.reportFailure(
            filename: target == .image ? tr("Gambar", "Image") : tr("File dari link", "Linked file"),
            message: message,
            isPrivate: tab?.manager?.isPrivate ?? false
        )
    }
}
