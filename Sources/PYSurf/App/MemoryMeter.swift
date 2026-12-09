//
//  MemoryMeter.swift
//  PY-Surf
//
//  Pengukur RAM (1.3) untuk indikator di toolbar. RAM sebuah browser tersebar:
//  aplikasi PY-Surf sendiri + satu proses "Web Content" per tab (atau per beberapa
//  tab). Yang dijumlahkan: aplikasi + semua proses tab yang bisa dibaca, memakai
//  "memory footprint" yang sama dengan kolom Memori di Activity Monitor.
//  Pengukuran hanya berjalan tiap 5 detik saat PY-Surf aktif (atau rincian terbuka),
//  jadi hampir tidak memakai CPU.
//
//  Sandbox Apple melarang PY-Surf membaca RAM proses tabnya sendiri. Bila PY-Sys
//  (1.7.7+) berjalan, PY-Sys mengirim angka itu lewat notifikasi sistem
//  "id.pysys.app.pysurfMemory"; PY-Surf memintanya lewat "id.pysurf.app.requestMemory"
//  sambil melaporkan jumlah tabnya.
//

import AppKit
import Darwin
import Foundation
import Observation

@MainActor
@Observable
final class MemoryMeter {
    static let shared = MemoryMeter()

    struct ProcessGroup: Identifiable {
        let id: Int32            // pid proses Web Content
        let bytes: UInt64
        let tabs: [BrowserTab]
        var isSleeping: Bool { tabs.allSatisfy(\.isSuspended) }
    }

    /// Laporan dari PY-Sys.
    struct PYSysReport {
        let date: Date
        let cpu: Double
        /// pid → (peran, byte). Peran: main, tab, gpu, util.
        let processes: [Int32: (role: String, bytes: UInt64)]

        func bytes(role: String) -> UInt64 {
            processes.values.filter { $0.role == role }.reduce(0) { $0 + $1.bytes }
        }
    }

    /// RAM aplikasi PY-Surf sendiri.
    private(set) var appBytes: UInt64 = 0
    private(set) var pysys: PYSysReport?

    /// Data PY-Sys masih baru (PY-Sys mengirim tiap 15–30 detik, atau saat diminta).
    var hasPYSys: Bool {
        guard let pysys else { return false }
        return Date().timeIntervalSince(pysys.date) < 75
    }
    var tabProcessBytes: UInt64 {
        if hasPYSys, let pysys { return pysys.bytes(role: "tab") }
        return groups.reduce(0) { $0 + $1.bytes }
    }
    var gpuBytes: UInt64 { hasPYSys ? (pysys?.bytes(role: "gpu") ?? 0) : 0 }
    var utilityBytes: UInt64 { hasPYSys ? (pysys?.bytes(role: "util") ?? 0) : 0 }
    /// Proses tab, urut dari yang paling besar.
    private(set) var groups: [ProcessGroup] = []
    /// Jumlah tab yang proses RAM-nya tidak bisa dibaca (mis. dibatasi sandbox).
    private(set) var unreadableTabs = 0
    private(set) var lastUpdate: Date?

    var totalBytes: UInt64 { appBytes + tabProcessBytes + gpuBytes + utilityBytes }
    /// True bila RAM proses tab tidak terbaca (angka total kurang dari sebenarnya).
    var isPartial: Bool { unreadableTabs > 0 && !hasPYSys }

    /// Rincian sedang dibuka: tetap diperbarui walau PY-Surf tidak aktif.
    @ObservationIgnored var isDetailVisible = false
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var activationObserver: NSObjectProtocol?
    @ObservationIgnored private var pysysObserver: NSObjectProtocol?
    @ObservationIgnored private var lastRequest: Date?

    private init() {}

    func start() {
        guard timer == nil else { return }
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { _ in
            MainActor.assumeIsolated {
                let meter = MemoryMeter.shared
                if NSApp.isActive || meter.isDetailVisible { meter.refresh() }
            }
        }
        activationObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main
        ) { _ in
            MainActor.assumeIsolated { MemoryMeter.shared.refresh() }
        }
        pysysObserver = DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name("id.pysys.app.pysurfMemory"), object: nil, queue: .main
        ) { note in
            let text = note.object as? String
            MainActor.assumeIsolated {
                guard let text, let report = MemoryMeter.parse(text) else { return }
                MemoryMeter.shared.pysys = report
                MemoryMeter.shared.refresh(requestPYSys: false)
            }
        }
    }

    /// "v1;cpu=12.3;tab:123=456;gpu:124=789;util:125=1;main:100=2"
    static func parse(_ text: String) -> PYSysReport? {
        let parts = text.split(separator: ";")
        guard parts.first == "v1" else { return nil }
        var cpu = 0.0
        var processes: [Int32: (role: String, bytes: UInt64)] = [:]
        for part in parts.dropFirst() {
            if part.hasPrefix("cpu=") {
                cpu = Double(part.dropFirst(4)) ?? 0
                continue
            }
            let roleAndRest = part.split(separator: ":", maxSplits: 1)
            guard roleAndRest.count == 2 else { continue }
            let pidAndBytes = roleAndRest[1].split(separator: "=", maxSplits: 1)
            guard pidAndBytes.count == 2, let pid = Int32(pidAndBytes[0]), let bytes = UInt64(pidAndBytes[1]) else { continue }
            processes[pid] = (String(roleAndRest[0]), bytes)
        }
        return PYSysReport(date: Date(), cpu: cpu, processes: processes)
    }

    /// Minta angka terbaru ke PY-Sys (paling sering tiap 10 detik) sambil melaporkan jumlah tab.
    private func requestFromPYSys(tabCount: Int) {
        if let last = lastRequest, Date().timeIntervalSince(last) < 10 { return }
        lastRequest = Date()
        DistributedNotificationCenter.default().postNotificationName(
            Notification.Name("id.pysurf.app.requestMemory"), object: "tabs=\(tabCount)", userInfo: nil, deliverImmediately: true)
    }

    func refresh(requestPYSys: Bool = true) {
        appBytes = Self.footprint(of: getpid()) ?? 0
        let reportProcesses = hasPYSys ? (pysys?.processes ?? [:]) : [:]

        var byPID: [Int32: [BrowserTab]] = [:]
        var unreadable = 0
        for manager in AppServices.shared.memoryGuard.allManagers {
            for tab in manager.tabs {
                guard let pid = Self.webProcessID(of: tab), pid > 0 else {
                    // Tab tidur yang prosesnya sudah dilepas: tidak memakai RAM, bukan "tidak terbaca".
                    if !tab.isSuspended, tab.displayURL != nil { unreadable += 1 }
                    continue
                }
                byPID[pid, default: []].append(tab)
            }
        }

        var result: [ProcessGroup] = []
        for (pid, tabs) in byPID {
            if let bytes = Self.footprint(of: pid) ?? reportProcesses[pid]?.bytes {
                result.append(ProcessGroup(id: pid, bytes: bytes, tabs: tabs))
            } else {
                unreadable += tabs.filter { !$0.isSuspended }.count
            }
        }
        groups = result.sorted { $0.bytes > $1.bytes }
        unreadableTabs = unreadable
        lastUpdate = Date()
        if requestPYSys {
            requestFromPYSys(tabCount: AppServices.shared.memoryGuard.allManagers.reduce(0) { $0 + $1.tabs.count })
        }
    }

    /// Tidurkan semua tab latar lalu ukur lagi setelah WebKit melepas memorinya.
    func sleepBackgroundTabs() {
        AppServices.shared.memoryGuard.sleepAllBackgroundTabs()
        Task {
            try? await Task.sleep(for: .seconds(2))
            refresh()
        }
    }

    // MARK: - Pengukuran

    /// "Memory footprint" sebuah proses (sama dengan kolom Memori di Activity Monitor).
    static func footprint(of pid: Int32) -> UInt64? {
        var info = rusage_info_v4()
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(pid, RUSAGE_INFO_V4, $0) }
        }
        return result == 0 ? info.ri_phys_footprint : nil
    }

    /// pid proses Web Content milik tab. WebKit tidak punya API publik untuk ini,
    /// jadi dicek dulu agar tidak crash bila suatu saat tidak tersedia.
    static func webProcessID(of tab: BrowserTab) -> Int32? {
        let selector = NSSelectorFromString("_webProcessIdentifier")
        guard tab.webView.responds(to: selector) else { return nil }
        return (tab.webView.value(forKey: "_webProcessIdentifier") as? NSNumber)?.int32Value
    }

    static func format(_ bytes: UInt64) -> String {
        let gb = Double(bytes) / 1_073_741_824
        if gb >= 1 {
            return String(format: "%.1f GB", gb).replacingOccurrences(of: ".", with: Language.shared.isIndonesian ? "," : ".")
        }
        return "\(Int((Double(bytes) / 1_048_576).rounded())) MB"
    }
}
