//
//  MemoryGuard.swift
//  PY-Surf
//
//  Menjaga PY-Surf tetap ramah RAM:
//  - Saat macOS memberi sinyal tekanan memori (kuning/merah), semua tab latar
//    langsung ditidurkan tanpa menunggu timer, dan cache memori WebKit dibersihkan.
//  - PY-Sys bisa meminta hal yang sama lewat notifikasi sistem
//    "id.pysurf.app.sleepBackgroundTabs" (dikirim tombol "Bebaskan RAM").
//

import Foundation
import WebKit

extension Notification.Name {
    /// Dikirim PY-Sys (atau aplikasi lain) untuk meminta PY-Surf menidurkan tab latar.
    static let pySurfSleepBackgroundTabs = Notification.Name("id.pysurf.app.sleepBackgroundTabs")
}

@MainActor
final class MemoryGuard {
    private var pressureSource: DispatchSourceMemoryPressure?
    private var distributedObserver: NSObjectProtocol?

    /// Semua tab manager yang hidup (jendela utama + jendela private).
    private let managers = NSHashTable<AnyObject>.weakObjects()

    func register(_ manager: TabManager) {
        managers.add(manager)
    }

    var allManagers: [TabManager] {
        managers.allObjects.compactMap { $0 as? TabManager }
    }

    func start() {
        guard pressureSource == nil else { return }

        let source = DispatchSource.makeMemoryPressureSource(eventMask: [.warning, .critical], queue: .main)
        source.setEventHandler { [weak self, weak source] in
            let event = source?.data ?? []
            MainActor.assumeIsolated {
                self?.handleMemoryPressure(critical: event.contains(.critical))
            }
        }
        source.resume()
        pressureSource = source

        distributedObserver = DistributedNotificationCenter.default().addObserver(
            forName: .pySurfSleepBackgroundTabs, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                Log.navigation.info("permintaan dari PY-Sys: tidurkan tab latar")
                self?.sleepAllBackgroundTabs()
            }
        }
    }

    /// Tidurkan semua tab yang tidak sedang ditampilkan, di semua jendela.
    func sleepAllBackgroundTabs() {
        allManagers.forEach { $0.suspendAllBackgroundTabs() }
    }

    /// Jumlah tab (aktif, tidur) di semua jendela.
    var tabCounts: (awake: Int, asleep: Int) {
        let tabs = allManagers.flatMap(\.tabs)
        let asleep = tabs.filter(\.isSuspended).count
        return (tabs.count - asleep, asleep)
    }

    private func handleMemoryPressure(critical: Bool) {
        Log.navigation.info("tekanan memori \(critical ? "KRITIS" : "peringatan", privacy: .public): tidurkan tab latar")
        sleepAllBackgroundTabs()
        // Buang cache gambar/halaman di memori (bukan cookie atau login).
        WKWebsiteDataStore.default().removeData(
            ofTypes: [WKWebsiteDataTypeMemoryCache],
            modifiedSince: .distantPast
        ) {}
    }
}
