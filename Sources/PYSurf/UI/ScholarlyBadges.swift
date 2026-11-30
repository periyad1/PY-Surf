//
//  ScholarlyBadges.swift
//  PY-Surf
//
//  Lencana di address bar untuk artikel yang sedang dibuka:
//  🔴 "Ditarik"/"Diragukan" (retraksi, expression of concern), 🟠 koreksi,
//  🟢 "Versi Gratis" (Open Access legal).
//

import SwiftUI

struct ScholarlyBadges: View {
    var tab: BrowserTab
    var manager: TabManager

    @State private var showNotices = false
    @State private var showPaywall = false

    private var status: ScholarlyStatus? {
        guard let doi = tab.article?.doi, !doi.isEmpty else { return nil }
        return manager.services.scholarly.status(for: doi)
    }

    var body: some View {
        if let status {
            HStack(spacing: 4) {
                if status.isProblematic || status.hasCorrection {
                    noticeBadge(status)
                }
                if let oa = status.oaURL, let url = URL(string: oa), !isShowing(url) {
                    freeVersionBadge(status, url: url)
                } else if status.isClosedAccess {
                    paywallBadge
                }
            }
        }
    }

    // MARK: - Retraksi / koreksi

    private func noticeBadge(_ status: ScholarlyStatus) -> some View {
        let serious = status.isProblematic
        let label: String = {
            if status.isRetracted || status.notices.contains(where: { $0.kind == .retraction || $0.kind == .withdrawal }) {
                return tr("Ditarik", "Retracted")
            }
            if status.hasConcern { return tr("Diragukan", "Concern") }
            return tr("Dikoreksi", "Corrected")
        }()
        return Button {
            showNotices.toggle()
        } label: {
            Label(label, systemImage: serious ? "exclamationmark.triangle.fill" : "exclamationmark.circle")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Capsule().fill(serious ? Color.red : Color.orange))
        }
        .buttonStyle(.plain)
        .focusable(false)
        .help(serious
              ? tr("Artikel ini ditarik atau diragukan. Klik untuk rinciannya sebelum mengutip.",
                   "This article was retracted or flagged. Click for details before citing it.")
              : tr("Artikel ini punya koreksi/erratum. Klik untuk rinciannya.",
                   "This article has a correction/erratum. Click for details."))
        .popover(isPresented: $showNotices, arrowEdge: .bottom) {
            noticeDetails(status)
        }
    }

    private func noticeDetails(_ status: ScholarlyStatus) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(status.isProblematic ? tr("Perhatian sebelum mengutip", "Check before citing")
                                       : tr("Ada pembaruan untuk artikel ini", "This article has updates"),
                  systemImage: status.isProblematic ? "exclamationmark.triangle.fill" : "exclamationmark.circle")
                .font(.headline)
                .foregroundStyle(status.isProblematic ? Color.red : Color.orange)

            if status.notices.isEmpty, status.isRetracted {
                Text(tr("OpenAlex menandai artikel ini sebagai ditarik (retracted).",
                        "OpenAlex marks this article as retracted."))
                    .font(.callout)
            }
            ForEach(status.notices, id: \.self) { notice in
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(notice.title).font(.callout.weight(.semibold))
                        if !notice.date.isEmpty {
                            Text(notice.date).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    if let url = notice.url {
                        Button(tr("Buka Pemberitahuan", "Open Notice")) {
                            showNotices = false
                            manager.newTab(url: url)
                        }
                        .controlSize(.small)
                    }
                }
            }
            Text(tr("Sumber: Crossref & Retraction Watch, OpenAlex. Diperiksa ",
                    "Source: Crossref & Retraction Watch, OpenAlex. Checked ")
                 + status.checkedAt.formatted(date: .abbreviated, time: .shortened) + ".")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(width: 340)
    }

    // MARK: - Berbayar

    private var paywallBadge: some View {
        Button {
            showPaywall.toggle()
        } label: {
            Label(tr("Berbayar", "Paywalled"), systemImage: "lock.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Capsule().fill(Color.gray))
        }
        .buttonStyle(.plain)
        .focusable(false)
        .help(tr("Artikel tertutup: perlu langganan atau login institusi, dan versi gratisnya tidak ditemukan. Klik untuk pilihan.",
                 "Closed article: needs a subscription or institutional login, and no free version was found. Click for options."))
        .popover(isPresented: $showPaywall, arrowEdge: .bottom) {
            paywallDetails
        }
    }

    private var paywallDetails: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(tr("Artikel berbayar", "Paywalled article"), systemImage: "lock.fill")
                .font(.headline)
            Text(tr("Tidak ditemukan versi gratis yang legal. Jika kampus Anda berlangganan, login lewat institusi di situs penerbit (atau buka dari jaringan kampus/VPN). Jika teks lengkap sudah tampil, berarti Anda sudah punya akses.",
                    "No legal free version was found. If your university subscribes, sign in through your institution on the publisher's site (or use the campus network/VPN). If the full text already shows, you already have access."))
                .font(.callout)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                if manager.services.settings.hasLibraryProxy {
                    Button(tr("Buka lewat Perpustakaan", "Open via Library")) {
                        showPaywall = false
                        manager.openSelectedViaLibrary()
                    }
                    .buttonStyle(.borderedProminent)
                    .help(tr("Membuka artikel ini lewat proxy perpustakaan kampus Anda (login kampus)",
                             "Opens this article through your university library proxy (campus login)"))
                } else {
                    Button(tr("Atur Proxy Perpustakaan…", "Set Up Library Proxy…")) {
                        showPaywall = false
                        SettingsWindow.open()
                    }
                    .help(tr("Isi alamat proxy perpustakaan kampus (EZproxy) di Pengaturan → Riset",
                             "Enter your university library proxy (EZproxy) in Settings → Research"))
                }
                if let scholar = scholarSearchURL {
                    Button(tr("Cari di Google Scholar", "Search Google Scholar")) {
                        showPaywall = false
                        manager.newTab(url: scholar)
                    }
                    .help(tr("Kadang ada salinan dari penulis (mis. di ResearchGate atau situs kampus)",
                             "Sometimes the authors share a copy (e.g. on ResearchGate or a university site)"))
                }
            }
            Text(tr("Sumber: OpenAlex.", "Source: OpenAlex."))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(width: 340)
    }

    private var scholarSearchURL: URL? {
        let title = tab.article?.title.isEmpty == false ? tab.article!.title : tab.title
        guard !title.isEmpty else { return nil }
        var components = URLComponents(string: "https://scholar.google.com/scholar")
        components?.queryItems = [URLQueryItem(name: "q", value: "\"\(title)\"")]
        return components?.url
    }

    // MARK: - Versi gratis

    private func freeVersionBadge(_ status: ScholarlyStatus, url: URL) -> some View {
        Button {
            manager.newTab(url: url)
        } label: {
            Label(status.oaIsPDF ? tr("PDF Gratis", "Free PDF") : tr("Versi Gratis", "Free Version"),
                  systemImage: "lock.open.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Capsule().fill(Color.green))
        }
        .buttonStyle(.plain)
        .focusable(false)
        .help(freeHelp(status))
        .accessibilityLabel(tr("Buka versi gratis artikel", "Open free version of the article"))
    }

    private func freeHelp(_ status: ScholarlyStatus) -> String {
        var parts = [tr("Versi Open Access legal tersedia", "A legal Open Access version is available")]
        if let host = status.oaHost, !host.isEmpty { parts.append(tr("di \(host)", "at \(host)")) }
        if let version = status.versionTitle { parts.append("(\(version))") }
        return parts.joined(separator: " ") + tr(". Klik untuk membuka di tab baru.", ". Click to open in a new tab.")
    }

    /// Jangan tampilkan lencana jika halaman ini sudah versi gratisnya.
    private func isShowing(_ url: URL) -> Bool {
        guard let current = tab.displayURL else { return false }
        func key(_ u: URL) -> String {
            (u.host() ?? "").lowercased().replacingOccurrences(of: "www.", with: "") + u.path().lowercased()
        }
        return key(current) == key(url)
    }
}
