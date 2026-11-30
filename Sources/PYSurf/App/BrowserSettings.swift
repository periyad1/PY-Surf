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

    /// Zoom per domain, mis. ["kompas.com": 1.25]. Hanya nilai selain 100% yang disimpan.
    @ObservationIgnored private var siteZoom: [String: Double]

    static let zoomSteps: [Double] = [0.5, 0.67, 0.75, 0.8, 0.9, 1.0, 1.1, 1.25, 1.5, 1.75, 2.0, 2.5, 3.0]

    init() {
        let defaults = UserDefaults.standard
        suspendAfterMinutes = defaults.object(forKey: Keys.suspendMinutes) as? Int ?? 30
        scholarlyChecks = defaults.object(forKey: Keys.scholarlyChecks) as? Bool ?? true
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
}
