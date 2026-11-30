//
//  BrowserWebView.swift
//  PY-Surf
//
//  WKWebView dengan menu klik kanan yang berfungsi penuh.
//
//  Menu bawaan WKWebView menampilkan "Download Linked File" dan "Download Image",
//  tetapi tanpa penanganan dari aplikasi keduanya tidak melakukan apa-apa.
//
//  Cara PY-Surf: item "Unduh …" menjalankan aksi bawaan WebKit "buka di jendela baru"
//  (WebKit sendiri yang tahu persis link/gambar mana yang diklik, termasuk di dalam
//  iframe), lalu BrowserTab mencegat jendela baru itu dan mengunduh alamatnya
//  alih-alih membuka tab.
//

import AppKit
import WebKit

final class BrowserWebView: WKWebView {
    weak var tab: BrowserTab?

    private enum MenuID {
        static let downloadLink = "WKMenuItemIdentifierDownloadLinkedFile"
        static let downloadImage = "WKMenuItemIdentifierDownloadImage"
        static let openLink = "WKMenuItemIdentifierOpenLinkInNewWindow"
        static let openImage = "WKMenuItemIdentifierOpenImageInNewWindow"
        static let openFrame = "WKMenuItemIdentifierOpenFrameInNewWindow"
    }

    override func willOpenMenu(_ menu: NSMenu, with event: NSEvent) {
        super.willOpenMenu(menu, with: event)

        let openLink = menu.items.first { $0.identifier?.rawValue == MenuID.openLink }
        let openImage = menu.items.first { $0.identifier?.rawValue == MenuID.openImage }

        for item in menu.items {
            switch item.identifier?.rawValue {
            case MenuID.downloadLink:
                item.title = "Unduh File dari Link"
                redirect(item, to: openLink)
            case MenuID.downloadImage:
                item.title = "Unduh Gambar"
                redirect(item, to: openImage)
            case MenuID.openLink:
                item.title = "Buka Link di Tab Baru"
            case MenuID.openImage:
                item.title = "Buka Gambar di Tab Baru"
            case MenuID.openFrame:
                item.title = "Buka Frame di Tab Baru"
            default:
                break
            }
        }
    }

    /// Arahkan item "Unduh …" ke aksi "buka di jendela baru" milik WebKit.
    private func redirect(_ downloadItem: NSMenuItem, to openItem: NSMenuItem?) {
        guard let openItem, openItem.action != nil else {
            downloadItem.isHidden = true
            return
        }
        downloadItem.representedObject = openItem
        downloadItem.target = self
        downloadItem.action = #selector(downloadFromContextMenu(_:))
    }

    @objc private func downloadFromContextMenu(_ sender: NSMenuItem) {
        guard let openItem = sender.representedObject as? NSMenuItem,
              let action = openItem.action,
              let tab else {
            NSSound.beep()
            return
        }
        tab.downloadNextNewWindowRequest()
        NSApp.sendAction(action, to: openItem.target, from: openItem)
    }
}
