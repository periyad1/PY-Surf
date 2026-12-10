//
//  PaperAlerts.swift
//  PY-Surf
//
//  Peringatan paper baru (1.6): simpan topik (kata kunci) atau nama penulis; PY-Surf
//  memeriksa OpenAlex saat dibuka dan tiap 12 jam (paling sering seminggu sekali per
//  peringatan), lalu memberi notifikasi bila ada publikasi baru. Hanya kata kunci /
//  nama penulis yang dikirim ke OpenAlex.
//

import AppKit
import Foundation
import Observation
import SwiftUI
import UserNotifications

struct PaperAlert: Codable, Identifiable, Hashable {
    enum Kind: String, Codable, CaseIterable, Identifiable {
        case topic, author
        var id: String { rawValue }
    }

    var id = UUID()
    var kind: Kind
    var query: String
    var created = Date()
    var lastChecked: Date?
    /// ID OpenAlex paper yang sudah pernah ditampilkan.
    var seen: [String] = []
    /// Paper baru yang belum dibuka pengguna.
    var unread: [String] = []
}

@MainActor
@Observable
final class PaperAlertStore {
    private(set) var alerts: [PaperAlert] = []
    /// Hasil terakhir per peringatan (sesi ini).
    private(set) var results: [UUID: [TrailWork]] = [:]
    private(set) var checking: Set<UUID> = []

    @ObservationIgnored private var timer: Timer?
    private let fileURL = StorageLocation.file("paper-alerts.json")

    var unreadCount: Int { alerts.reduce(0) { $0 + $1.unread.count } }

    init() {
        if let data = try? Data(contentsOf: fileURL),
           let saved = try? JSONDecoder().decode([PaperAlert].self, from: data) {
            alerts = saved
        }
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(20))   // tunggu aplikasi selesai dibuka
            await self?.checkDue()
        }
        timer = Timer.scheduledTimer(withTimeInterval: 12 * 3600, repeats: true) { _ in
            MainActor.assumeIsolated { Task { await AppServices.shared.paperAlerts.checkDue() } }
        }
    }

    func add(kind: PaperAlert.Kind, query: String) {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        let alert = PaperAlert(kind: kind, query: text)
        alerts.append(alert)
        save()
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
        Task { await check(alert.id, notify: false, firstRun: true) }
    }

    func remove(_ alert: PaperAlert) {
        alerts.removeAll { $0.id == alert.id }
        results[alert.id] = nil
        save()
    }

    func markRead(_ alert: PaperAlert) {
        guard let index = alerts.firstIndex(where: { $0.id == alert.id }) else { return }
        alerts[index].unread = []
        save()
    }

    /// Periksa peringatan yang terakhir dicek lebih dari 7 hari lalu.
    func checkDue() async {
        let due = alerts.filter { ($0.lastChecked ?? .distantPast) < Date().addingTimeInterval(-7 * 86_400) }
        for alert in due { await check(alert.id, notify: true, firstRun: false) }
    }

    /// Periksa sekarang. Pertama kali: paper 30 hari terakhir dicatat tanpa notifikasi.
    func check(_ id: UUID, notify: Bool, firstRun: Bool) async {
        guard let alert = alerts.first(where: { $0.id == id }), !checking.contains(id) else { return }
        checking.insert(id)
        defer { checking.remove(id) }
        let since = Calendar.current.date(byAdding: .day, value: firstRun ? -30 : -45, to: Date()) ?? Date()
        guard let works = await Self.fetch(alert, since: since) else { return }
        results[id] = works
        guard let index = alerts.firstIndex(where: { $0.id == id }) else { return }
        let known = Set(alerts[index].seen)
        let fresh = works.filter { !known.contains($0.id) }
        alerts[index].seen = Array((alerts[index].seen + fresh.map(\.id)).suffix(2_000))
        alerts[index].lastChecked = Date()
        if !firstRun { alerts[index].unread = Array(Set(alerts[index].unread + fresh.map(\.id))) }
        save()
        if notify, !fresh.isEmpty, !firstRun {
            let content = UNMutableNotificationContent()
            content.title = tr("Paper baru: \(alert.query)", "New papers: \(alert.query)")
            content.body = fresh.prefix(3).map(\.title).joined(separator: "\n")
            if fresh.count > 3 { content.body += tr("\n…dan \(fresh.count - 3) lainnya", "\n…and \(fresh.count - 3) more") }
            let request = UNNotificationRequest(identifier: "alert-\(id)-\(Date().timeIntervalSince1970)", content: content, trigger: nil)
            try? await UNUserNotificationCenter.current().add(request)
        }
    }

    nonisolated private static func fetch(_ alert: PaperAlert, since: Date) async -> [TrailWork]? {
        let date = since.formatted(.iso8601.year().month().day())
        let text = alert.query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed)?
            .replacingOccurrences(of: ",", with: "%2C") ?? ""
        let filter: String
        switch alert.kind {
        case .topic: filter = "title_and_abstract.search:\(text),from_publication_date:\(date)"
        case .author: filter = "raw_author_name.search:\(text),from_publication_date:\(date)"
        }
        guard let url = URL(string: "https://api.openalex.org/works?filter=\(filter)&sort=publication_date:desc&per-page=30&select=id,doi,display_name,publication_year,authorships,primary_location,cited_by_count") else { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        request.setValue("PY-Surf (https://github.com/periyad1/PY-Surf)", forHTTPHeaderField: "User-Agent")
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let items = json["results"] as? [[String: Any]] else { return nil }
        return items.compactMap(CitationTrailModel.parse)
    }

    private func save() {
        if let data = try? JSONEncoder().encode(alerts) { try? data.write(to: fileURL, options: .atomic) }
    }
}

// MARK: - Tampilan

struct PaperAlertsView: View {
    let manager: TabManager
    @State private var kind: PaperAlert.Kind = .topic
    @State private var query = ""
    @State private var selected: UUID?
    @Environment(\.dismiss) private var dismiss

    private var store: PaperAlertStore { manager.services.paperAlerts }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(tr("Peringatan Paper Baru", "New Paper Alerts")).font(.headline)
                Spacer()
                Button(tr("Selesai", "Done")) { dismiss() }.keyboardShortcut(.cancelAction)
            }
            HStack {
                Picker("", selection: $kind) {
                    Text(tr("Topik", "Topic")).tag(PaperAlert.Kind.topic)
                    Text(tr("Penulis", "Author")).tag(PaperAlert.Kind.author)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                TextField(kind == .topic ? tr("mis. driver fatigue detection EEG", "e.g. driver fatigue detection EEG")
                                         : tr("mis. Periyadi", "e.g. Jane Smith"), text: $query)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(addAlert)
                Button(tr("Tambah", "Add"), action: addAlert)
                    .disabled(query.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            HSplitView {
                List(selection: $selected) {
                    ForEach(store.alerts) { alert in
                        HStack {
                            Image(systemName: alert.kind == .topic ? "text.magnifyingglass" : "person")
                                .foregroundStyle(.secondary)
                            Text(alert.query).lineLimit(1)
                            Spacer()
                            if !alert.unread.isEmpty {
                                Text("\(alert.unread.count)")
                                    .font(.caption.bold())
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 6)
                                    .background(Color.accentColor, in: Capsule())
                            }
                        }
                        .tag(alert.id)
                        .contextMenu {
                            Button(tr("Periksa Sekarang", "Check Now")) { Task { await store.check(alert.id, notify: false, firstRun: false) } }
                            Button(tr("Hapus", "Delete"), role: .destructive) { store.remove(alert) }
                        }
                    }
                }
                .frame(minWidth: 220, maxWidth: 280)

                resultsPane
                    .frame(minWidth: 380)
            }
            Text(tr("Diperiksa saat PY-Surf dibuka dan seminggu sekali; notifikasi muncul bila ada paper baru. Data: OpenAlex.",
                    "Checked when PY-Surf opens and once a week; you get a notification when there are new papers. Data: OpenAlex."))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(width: 780, height: 540)
        .onChange(of: selected) {
            guard let id = selected, let alert = store.alerts.first(where: { $0.id == id }) else { return }
            if store.results[id] == nil { Task { await store.check(id, notify: false, firstRun: false) } }
            store.markRead(alert)
        }
    }

    @ViewBuilder
    private var resultsPane: some View {
        if let id = selected, let alert = store.alerts.first(where: { $0.id == id }) {
            let works = store.results[id] ?? []
            if store.checking.contains(id) && works.isEmpty {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if works.isEmpty {
                Text(tr("Belum ada paper baru untuk \"\(alert.query)\" dalam 45 hari terakhir.", "No new papers for \"\(alert.query)\" in the last 45 days."))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(works) { work in
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(work.title).font(.callout.bold()).lineLimit(2)
                            Text([work.authors, work.year.map(String.init) ?? "", work.venue].filter { !$0.isEmpty }.joined(separator: " · "))
                                .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                        }
                        Spacer()
                        Button(tr("Buka", "Open")) { if let url = work.openURL { manager.newTab(url: url) } }
                            .buttonStyle(.borderless)
                    }
                    .padding(.vertical, 2)
                }
            }
        } else {
            Text(store.alerts.isEmpty
                 ? tr("Tambahkan topik atau nama penulis yang ingin Anda ikuti.", "Add a topic or author name you want to follow.")
                 : tr("Pilih peringatan di kiri.", "Choose an alert on the left."))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func addAlert() {
        store.add(kind: kind, query: query)
        query = ""
        if let last = store.alerts.last { selected = last.id }
    }
}
