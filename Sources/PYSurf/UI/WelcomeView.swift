//
//  WelcomeView.swift
//  PY-Surf
//
//  Sambutan saat PY-Surf pertama kali dibuka: lima layar singkat yang
//  memperkenalkan fitur utama, lalu pengaturan awal (bahasa, mesin pencari,
//  folder PDF, proxy perpustakaan). Bisa dibuka lagi dari menu Bantuan.
//

import AppKit
import Observation
import SwiftUI

@MainActor
@Observable
final class WelcomeGuide {
    static let shared = WelcomeGuide()
    private static let shownKey = "welcomeShown.v1"

    var isPresented: Bool

    private init() {
        isPresented = !UserDefaults.standard.bool(forKey: Self.shownKey)
    }

    func show() { isPresented = true }

    func finish() {
        UserDefaults.standard.set(true, forKey: Self.shownKey)
        isPresented = false
    }

    /// Panduan lengkap di GitHub, sesuai bahasa.
    static var guideURL: URL {
        Language.shared.isIndonesian
            ? URL(string: "https://github.com/periyad1/PY-Surf/blob/main/PANDUAN.md")!
            : URL(string: "https://github.com/periyad1/PY-Surf/blob/main/GUIDE.md")!
    }

    static let issuesURL = URL(string: "https://github.com/periyad1/PY-Surf/issues/new")!
    static let projectURL = URL(string: "https://github.com/periyad1/PY-Surf")!
}

struct WelcomeView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var page = 0
    @State private var proxyDraft = ""
    @Bindable private var language = Language.shared

    private var services: AppServices { AppServices.shared }
    private var manager: TabManager { services.mainManager }
    private let pageCount = 5

    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch page {
                case 0: intro
                case 1: workspacesPage
                case 2: citationsPage
                case 3: readingPage
                default: setupPage
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(28)

            Divider()
            footer
        }
        .frame(width: 600, height: 520)
        .onAppear { proxyDraft = services.settings.libraryProxy }
        .onDisappear {
            // Ditutup dengan tombol merah: anggap sudah dilihat.
            if WelcomeGuide.shared.isPresented { WelcomeGuide.shared.finish() }
        }
    }

    // MARK: - Halaman

    private var intro: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 64, height: 64)
                VStack(alignment: .leading, spacing: 4) {
                    Text(tr("Selamat datang di PY-Surf", "Welcome to PY-Surf"))
                        .font(.largeTitle.weight(.bold))
                    Text(tr("Browser untuk peneliti, dosen, dan mahasiswa", "A browser for researchers, lecturers, and students"))
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
            }
            point("graduationcap", tr("Dibuat untuk riset", "Built for research"),
                  tr("Sitasi satu klik, daftar referensi, pustaka PDF, highlight, dan catatan, semuanya di dalam browser.",
                     "One-click citations, reference lists, a PDF library, highlights, and notes, all inside the browser."))
            point("memorychip", tr("Hemat RAM & baterai", "Easy on RAM & battery"),
                  tr("Dibangun di atas WebKit (mesin Safari). Tab yang lama tidak dibuka otomatis ditidurkan.",
                     "Built on WebKit (Safari's engine). Tabs you haven't opened in a while go to sleep automatically."))
            point("lock.shield", tr("Privasi bawaan", "Private by default"),
                  tr("Pelacak & iklan diblokir. Data riset Anda tersimpan di Mac ini, tidak di server mana pun.",
                     "Trackers & ads are blocked. Your research data stays on this Mac, not on any server."))
            Picker("Bahasa / Language", selection: $language.choice) {
                ForEach(Language.Choice.allCases) { choice in
                    Text(choice.title).tag(choice)
                }
            }
            .frame(maxWidth: 360)
        }
    }

    private var workspacesPage: some View {
        VStack(alignment: .leading, spacing: 16) {
            title(tr("Satu workspace untuk tiap proyek", "One workspace per project"))
            point("square.stack", tr("Workspace", "Workspaces"),
                  tr("Pisahkan tab, referensi, dan catatan per proyek: Disertasi, Manuskrip Jurnal, Mengajar, Pribadi. Pilih lewat tombol di kiri atas, atau ⌃1…⌃9.",
                     "Keep tabs, references, and notes separate per project: Dissertation, Journal Manuscript, Teaching, Personal. Switch with the button at the top left, or ⌃1…⌃9."))
            point("moon.zzz", tr("Pindah tanpa boros RAM", "Switch without wasting RAM"),
                  tr("Workspace yang ditinggalkan mengingat tabnya, tetapi tabnya ditidurkan.",
                     "A workspace you leave remembers its tabs, but they go to sleep."))
            point("text.magnifyingglass", tr("Cari di Workspace (⇧⌘F)", "Search Workspace (⇧⌘F)"),
                  tr("Satu kotak untuk mencari tab, referensi, isi catatan, teks highlight, bookmark, dan riwayat.",
                     "One box to search tabs, references, notes, highlighted text, bookmarks, and history."))
            point("doc.on.clipboard", tr("Tempel & buka", "Paste & go"),
                  tr("Tombol Tempel di address bar langsung membuka alamat, kata kunci, atau DOI dari clipboard.",
                     "The Paste button in the address bar opens an address, keywords, or a DOI from the clipboard right away."))
        }
    }

    private var citationsPage: some View {
        VStack(alignment: .leading, spacing: 16) {
            title(tr("Sitasi & referensi", "Citations & references"))
            point("quote.opening", tr("Sitasi satu klik (⇧⌘C)", "One-click citations (⇧⌘C)"),
                  tr("Di halaman artikel jurnal muncul tombol ❝ di address bar: APA 7, IEEE, BibTeX, atau RIS dari DOI, siap tempel ke Word.",
                     "On a journal article page, a ❝ button appears in the address bar: APA 7, IEEE, BibTeX, or RIS from the DOI, ready to paste into Word."))
            point("books.vertical", tr("Referensi & PDF per workspace (⇧⌘R)", "References & PDFs per workspace (⇧⌘R)"),
                  tr("Simpan referensi dan PDF-nya ke folder proyek, lalu ekspor ke Zotero, Mendeley, atau LaTeX.",
                     "Save references and their PDFs to the project folder, then export to Zotero, Mendeley, or LaTeX."))
            VStack(alignment: .leading, spacing: 8) {
                Text(tr("Lencana di address bar:", "Badges in the address bar:"))
                    .font(.headline)
                badge(tr("PDF Gratis", "Free PDF"), .green, tr("ada versi legal yang gratis", "a legal free version exists"))
                badge(tr("Berbayar", "Paywalled"), .gray, tr("perlu langganan/login kampus", "needs a subscription/campus login"))
                badge(tr("Ditarik", "Retracted"), .red, tr("artikel ditarik/diragukan: jangan dikutip begitu saja", "retracted/flagged: don't cite it blindly"))
                badge(tr("Dikoreksi", "Corrected"), .orange, tr("ada erratum/koreksi", "has an erratum/correction"))
            }
            .padding(.leading, 38)
        }
    }

    private var readingPage: some View {
        VStack(alignment: .leading, spacing: 16) {
            title(tr("Membaca & mencatat", "Reading & note-taking"))
            point("highlighter", tr("Highlight (⇧⌘H)", "Highlight (⇧⌘H)"),
                  tr("Pilih teks → klik kanan → Highlight. Highlight muncul lagi setiap kali halaman dibuka.",
                     "Select text → right-click → Highlight. Highlights come back every time you open the page."))
            point("note.text", tr("Panel Catatan (⌥⌘N)", "Notes panel (⌥⌘N)"),
                  tr("Catatan per halaman dan daftar highlight; ekspor semua catatan workspace ke Markdown (Obsidian/Word).",
                     "Per-page notes and a list of highlights; export all workspace notes to Markdown (Obsidian/Word)."))
            point("text.quote", tr("Salin dengan Sitasi (⌥⇧⌘C)", "Copy with Citation (⌥⇧⌘C)"),
                  tr("Pilih teks → klik kanan → Salin dengan Sitasi: “kutipan” (Penulis et al., 2023), siap tempel ke naskah.",
                     "Select text → right-click → Copy with Citation: “quote” (Author et al., 2023), ready to paste into your manuscript."))
        }
    }

    private var setupPage: some View {
        @Bindable var settings = services.settings
        return VStack(alignment: .leading, spacing: 16) {
            title(tr("Siapkan dalam 1 menit", "Set up in a minute"))
            Form {
                Picker(tr("Mesin pencari", "Search engine"), selection: $settings.searchEngine) {
                    ForEach(SearchEngine.allCases) { engine in
                        Text(engine.name).tag(engine)
                    }
                }
                LabeledContent(tr("Folder pustaka PDF", "PDF library folder")) {
                    HStack {
                        Text(services.pdfLibrary.rootURL?.lastPathComponent ?? tr("Belum dipilih", "Not chosen"))
                            .foregroundStyle(.secondary)
                        Button(tr("Pilih…", "Choose…")) { _ = services.pdfLibrary.chooseRoot() }
                    }
                }
                TextField(tr("Proxy perpustakaan (opsional)", "Library proxy (optional)"), text: $proxyDraft,
                          prompt: Text(verbatim: "https://ezproxy.kampus.ac.id/login?url="))
                    .onSubmit(saveProxy)
            }
            .formStyle(.grouped)
            Text(tr("Semua ini bisa diubah kapan saja di PY-Surf → Pengaturan (⌘,). Panduan lengkap ada di menu Bantuan.",
                    "You can change all of this anytime in PY-Surf → Settings (⌘,). The full guide is in the Help menu."))
                .font(.callout)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Komponen

    private func title(_ text: String) -> some View {
        Text(text).font(.title.weight(.bold))
    }

    private func point(_ symbol: String, _ heading: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(Color.accentColor)
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 3) {
                Text(heading).font(.headline)
                Text(text)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func badge(_ label: String, _ color: Color, _ meaning: String) -> some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Capsule().fill(color))
            Text(meaning).font(.callout).foregroundStyle(.secondary)
        }
    }

    private var footer: some View {
        HStack {
            HStack(spacing: 6) {
                ForEach(0..<pageCount, id: \.self) { index in
                    Circle()
                        .fill(index == page ? Color.accentColor : Color.secondary.opacity(0.3))
                        .frame(width: 7, height: 7)
                }
            }
            Spacer()
            if page == pageCount - 1 {
                Button(tr("Buka Panduan Lengkap", "Open Full Guide")) {
                    services.openMainWindow?()
                    manager.newTab(url: WelcomeGuide.guideURL)
                    finish()
                }
            } else {
                Button(tr("Lewati", "Skip")) { finish() }
            }
            if page > 0 {
                Button(tr("Kembali", "Back")) { page -= 1 }
            }
            Button(page == pageCount - 1 ? tr("Mulai Menjelajah", "Start Browsing") : tr("Lanjut", "Next")) {
                if page == pageCount - 1 { finish() } else { page += 1 }
            }
            .keyboardShortcut(.defaultAction)
        }
        .padding(16)
    }

    private func saveProxy() {
        let text = proxyDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        services.settings.libraryProxy = BrowserSettings.proxyPrefix(text) ?? text
    }

    private func finish() {
        if proxyDraft != services.settings.libraryProxy { saveProxy() }
        WelcomeGuide.shared.finish()
        dismiss()
    }
}
