//
//  WebView.swift
//  PY-Surf
//
//  Menampilkan WKWebView milik sebuah tab di dalam SwiftUI.
//  Gunakan `.id(tab.id)` saat memakainya agar view dibuat ulang
//  setiap kali tab yang aktif berganti.
//

import SwiftUI
import WebKit

struct WebView: NSViewRepresentable {
    let tab: BrowserTab

    func makeNSView(context: Context) -> WKWebView {
        tab.webView
    }

    func updateNSView(_ nsView: WKWebView, context: Context) {
        // Status web view dikelola oleh BrowserTab; tidak ada yang perlu diperbarui di sini.
    }
}
