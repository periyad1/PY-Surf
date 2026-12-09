//
//  BrowserSettings.swift
//  PY-Surf
//
//  Pengaturan kecil yang diingat antar-sesi:
//  - menidurkan tab tidak aktif (hemat RAM)
//  - zoom per situs
//

import Foundation
import Observation

@MainActor
@Observable
final class BrowserSettings {
    private enum Keys {
        static let suspendMinutes = "suspendInactiveTabsMinutes"
        static let siteZoom = "siteZoom"
        static let scholarlyChecks = "scholarlyChecks"
        static let libraryProxy = "libraryProxy"
        static let searchSuggestions = "searchSuggestions"
        static let developerTools = "developerTools"
        static let showRAM = "showRAMIndicator"
    }

    /// Pilihan menu "Tidurkan Tab Tidak Aktif". 0 = mati.
    static let suspendChoices = [0, 15, 30, 60]

    /// Tab yang tidak dibuka selama sekian menit "ditidurkan" (0 = mati).
    var suspendAfterMinutes: Int {
        didSet { UserDefaults.standard.set(suspendAfterMinutes, forKey: Keys.suspendMinutes) }
    }

    /// Periksa Open Access & retraksi artikel secara otomatis (mengirim DOI saja ke OpenAlex & Crossref).
    var scholarlyChecks: Bool {
        didSet { UserDefaults.standard.set(scholarlyChecks, forKey: Keys.scholarlyChecks) }
    }

    /// Mesin pencari address bar.
    var searchEngine: SearchEngine {
        didSet { UserDefaults.standard.set(searchEngine.rawValue, forKey: SearchEngine.defaultsKey) }
    }

    /// Alat pengembang (Web Inspector) di menu klik kanan.
    var developerTools: Bool {
        didSet {
            UserDefaults.standard.set(developerTools, forKey: Keys.developerTools)
            NotificationCenter.default.post(name: .pySurfDeveloperToolsChanged, object: nil)
        }
    }

    /// Indikator RAM di toolbar.
    var showRAMIndicator: Bool {
        didSet { UserDefaults.standard.set(showRAMIndicator, forKey: Keys.showRAM) }
    }

    /// Saran pencarian online dari mesin pencari saat mengetik (bukan di jendela private).
    var searchSuggestions: Bool {
        didSet { UserDefaults.standard.set(searchSuggestions, forKey: Keys.searchSuggestions) }
    }

    /// Alamat proxy perpustakaan kampus (EZproxy), mis. "https://ezproxy.kampus.ac.id/login?url=".
    var libraryProxy: String {
        didSet { UserDefaults.standard.set(libraryProxy, forKey: Keys.libraryProxy) }
    }

    /// Zoom per domain, mis. ["kompas.com": 1.25]. Hanya nilai selain 100% yang disimpan.
    @ObservationIgnored private var siteZoom: [String: Double]

    static let zoomSteps: [Double] = [0.5, 0.67, 0.75, 0.8, 0.9, 1.0, 1.1, 1.25, 1.5, 1.75, 2.0, 2.5, 3.0]

    init() {
        let defaults = UserDefaults.standard
        suspendAfterMinutes = defaults.object(forKey: Keys.suspendMinutes) as? Int ?? 30
        scholarlyChecks = defaults.object(forKey: Keys.scholarlyChecks) as? Bool ?? true
        searchEngine = SearchEngine.current
        libraryProxy = defaults.string(forKey: Keys.libraryProxy) ?? ""
        searchSuggestions = defaults.object(forKey: Keys.searchSuggestions) as? Bool ?? true
        developerTools = defaults.bool(forKey: Keys.developerTools)
        showRAMIndicator = defaults.object(forKey: Keys.showRAM) as? Bool ?? true
        siteZoom = defaults.dictionary(forKey: Keys.siteZoom) as? [String: Double] ?? [:]
    }

    static func suspendTitle(_ minutes: Int) -> String {
        minutes == 0 ? tr("Mati", "Off") : tr("Setelah \(minutes) menit", "After \(minutes) minutes")
    }

    // MARK: - Zoom per situs

    static func zoomKey(for url: URL?) -> String? {
        guard let host = url?.host()?.lowercased(), !host.isEmpty else { return nil }
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }

    func zoom(for url: URL?) -> Double {
        guard let key = Self.zoomKey(for: url) else { return 1.0 }
        return siteZoom[key] ?? 1.0
    }

    func setZoom(_ zoom: Double, for url: URL?) {
        guard let key = Self.zoomKey(for: url) else { return }
        if abs(zoom - 1.0) < 0.001 {
            siteZoom[key] = nil
        } else {
            siteZoom[key] = zoom
        }
        UserDefaults.standard.set(siteZoom, forKey: Keys.siteZoom)
    }

    static func nextZoom(after current: Double, larger: Bool) -> Double {
        if larger {
            return zoomSteps.first { $0 > current + 0.001 } ?? zoomSteps.last ?? current
        } else {
            return zoomSteps.last { $0 < current - 0.001 } ?? zoomSteps.first ?? current
        }
    }

    // MARK: - Proxy perpustakaan

    var hasLibraryProxy: Bool { Self.proxyPrefix(libraryProxy) != nil }

    /// Alamat untuk membuka `url` lewat proxy perpustakaan.
    /// Mendukung bentuk "…/login?url=" (alamat ditempel di belakang) dan "…{url}…".
    func libraryURL(for url: URL) -> URL? {
        guard let prefix = Self.proxyPrefix(libraryProxy) else { return nil }
        let target = url.absoluteString
        if prefix.contains("{url}") {
            let encoded = target.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? target
            return URL(string: prefix.replacingOccurrences(of: "{url}", with: encoded))
        }
        return URL(string: prefix + target)
    }

    /// Rapikan isian proxy; nil jika kosong atau bukan alamat web.
    static func proxyPrefix(_ raw: String) -> String? {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        if !text.lowercased().hasPrefix("http") { text = "https://" + text }
        guard let host = URL(string: text.replacingOccurrences(of: "{url}", with: "x"))?.host(), host.contains(".") else { return nil }
        // Hanya nama server ("ezproxy.kampus.ac.id"): pakai bentuk EZproxy standar.
        if !text.contains("{url}"), !text.contains("?"), (URL(string: text)?.path().count ?? 0) <= 1 {
            text = (text.hasSuffix("/") ? text : text + "/") + "login?url="
        }
        return text
    }
}

extension Notification.Name {
    /// Pengaturan alat pengembang berubah: setiap jendela menerapkannya ke tab-tabnya.
    static let pySurfDeveloperToolsChanged = Notification.Name("id.pysurf.app.developerToolsChanged")
}
