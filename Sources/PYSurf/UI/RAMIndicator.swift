//
//  RAMIndicator.swift
//  PY-Surf
//
//  Indikator RAM di toolbar (1.3): total RAM PY-Surf (aplikasi + proses tab),
//  hijau / kuning / merah. Klik untuk rincian per tab dan tombol menidurkan tab.
//

import SwiftUI

struct RAMIndicator: View {
    let manager: TabManager
    private let meter = MemoryMeter.shared
    @State private var showDetail = false

    private var color: Color {
        let gb = Double(meter.totalBytes) / 1_073_741_824
        if gb >= 3 { return .red }
        if gb >= 1.5 { return .orange }
        return .green
    }

    var body: some View {
        Button {
            meter.refresh()
            showDetail.toggle()
        } label: {
            HStack(spacing: 4) {
                Circle().fill(color).frame(width: 7, height: 7)
                Text("RAM \(MemoryMeter.format(meter.totalBytes))\(meter.isPartial ? "+" : "")")
                    .font(.caption.monospacedDigit())
            }
            .padding(.horizontal, 6)
        }
        .help(tr("RAM yang dipakai PY-Surf (aplikasi + semua tab). Klik untuk rincian.",
                 "RAM used by PY-Surf (app + all tabs). Click for details."))
        .accessibilityLabel(tr("RAM PY-Surf \(MemoryMeter.format(meter.totalBytes))", "PY-Surf RAM \(MemoryMeter.format(meter.totalBytes))"))
        .onAppear { meter.start() }
        .popover(isPresented: $showDetail, arrowEdge: .bottom) {
            RAMDetail(manager: manager, meter: meter)
                .onAppear { meter.isDetailVisible = true }
                .onDisappear { meter.isDetailVisible = false }
        }
    }
}

private struct RAMDetail: View {
    let manager: TabManager
    let meter: MemoryMeter

    private var allTabs: [BrowserTab] {
        AppServices.shared.memoryGuard.allManagers.flatMap(\.tabs)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(tr("RAM PY-Surf", "PY-Surf RAM")).font(.headline)
                Spacer()
                Text(MemoryMeter.format(meter.totalBytes)).font(.title3.monospacedDigit().bold())
            }

            let sleeping = allTabs.filter(\.isSuspended).count
            Text(tr("\(allTabs.count) tab · \(allTabs.count - sleeping) aktif · \(sleeping) tidur 💤",
                    "\(allTabs.count) tabs · \(allTabs.count - sleeping) active · \(sleeping) asleep 💤"))
                .font(.caption)
                .foregroundStyle(.secondary)

            Divider()

            row(icon: "app", title: tr("Aplikasi PY-Surf", "PY-Surf app"), bytes: meter.appBytes)
            if meter.hasPYSys || !meter.groups.isEmpty {
                row(icon: "square.on.square", title: tr("Tab / halaman", "Tabs / pages"), bytes: meter.tabProcessBytes)
            }
            if meter.hasPYSys {
                row(icon: "cpu", title: "GPU", bytes: meter.gpuBytes)
                row(icon: "network", title: tr("Utilitas & jaringan", "Utility & network"), bytes: meter.utilityBytes)
                if let cpu = meter.pysys?.cpu {
                    HStack {
                        Image(systemName: "gauge.with.dots.needle.33percent").foregroundStyle(.secondary).frame(width: 16)
                        Text("CPU")
                        Spacer()
                        Text(String(format: "%.0f%%", cpu)).monospacedDigit()
                    }
                    .font(.callout)
                }
            }

            if !meter.groups.isEmpty {
                Divider()
                Text(tr("Per tab", "Per tab")).font(.caption).foregroundStyle(.secondary)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(meter.groups) { group in
                        HStack(alignment: .top) {
                            Image(systemName: group.isSleeping ? "moon.zzz" : "globe")
                                .foregroundStyle(.secondary)
                                .frame(width: 16)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(group.tabs.first?.title ?? "—").lineLimit(1)
                                if group.tabs.count > 1 {
                                    Text(tr("+\(group.tabs.count - 1) tab lain di proses yang sama", "+\(group.tabs.count - 1) more tabs in the same process"))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            Text(MemoryMeter.format(group.bytes)).monospacedDigit()
                            if let tab = group.tabs.first, group.tabs.count == 1, !tab.isSuspended,
                               tab.manager?.selectedID != tab.id {
                                Button {
                                    Task {
                                        await tab.suspendIfIdle()
                                        try? await Task.sleep(for: .seconds(1.5))
                                        meter.refresh()
                                    }
                                } label: {
                                    Image(systemName: "moon.zzz")
                                }
                                .buttonStyle(.borderless)
                                .help(tr("Tidurkan tab ini", "Put this tab to sleep"))
                            }
                        }
                        .font(.callout)
                    }
                }
            }
            .frame(maxHeight: 260)

            if meter.hasPYSys {
                Text(tr("RAM proses tab, GPU, dan jaringan diukur oleh PY-Sys.", "Tab, GPU, and network process RAM is measured by PY-Sys."))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else if meter.isPartial {
                VStack(alignment: .leading, spacing: 4) {
                    Text(tr("RAM \(meter.unreadableTabs) tab belum terhitung (tanda +). macOS tidak mengizinkan PY-Surf mengukur proses tabnya sendiri. Jalankan PY-Sys 1.7.7 atau lebih baru untuk angka lengkap.",
                            "RAM for \(meter.unreadableTabs) tabs isn't counted yet (the + sign). macOS doesn't let PY-Surf measure its own tab processes. Run PY-Sys 1.7.7 or later for the full figure."))
                        .font(.caption)
                        .foregroundStyle(.orange)
                        .fixedSize(horizontal: false, vertical: true)
                    Button(tr("Unduh PY-Sys", "Get PY-Sys")) {
                        if let url = URL(string: "https://github.com/periyad1/PY-Sys/releases/latest") {
                            manager.newTab(url: url)
                        }
                    }
                    .buttonStyle(.link)
                    .font(.caption)
                }
            }

            Divider()

            HStack {
                Button(tr("Tidurkan tab latar", "Sleep background tabs")) { meter.sleepBackgroundTabs() }
                    .buttonStyle(.borderedProminent)
                Spacer()
                Button(tr("Perbarui", "Refresh")) { meter.refresh() }
                    .buttonStyle(.borderless)
            }
            .controlSize(.small)

            Text(tr("Tab yang tidur tetap ada di baris tab dan dimuat lagi saat diklik.",
                    "Sleeping tabs stay in the tab bar and reload when clicked."))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(width: 340)
    }

    private func row(icon: String, title: String, bytes: UInt64) -> some View {
        HStack {
            Image(systemName: icon).foregroundStyle(.secondary).frame(width: 16)
            Text(title)
            Spacer()
            Text(MemoryMeter.format(bytes)).monospacedDigit()
        }
        .font(.callout)
    }
}
