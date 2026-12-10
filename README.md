<p align="center"><img src="Support/logo.png" width="128" alt="Logo PY-Surf"></p>

<p align="center"><a href="https://github.com/periyad1/PY-Surf/actions/workflows/build.yml"><img src="https://github.com/periyad1/PY-Surf/actions/workflows/build.yml/badge.svg" alt="Build check"></a></p>

<h1 align="center">PY-Surf</h1>

<p align="center">Browser web native untuk macOS — ringan, privat, dan cepat.<br>
Saudara dari <a href="https://github.com/periyad1/PY-Sys">PY-Sys</a>.</p>

<p align="center"><a href="#bahasa-indonesia">Bahasa Indonesia</a> · <a href="#english">English</a></p>

---

## Bahasa Indonesia

> **Status:** ✅ Versi 1.0 — siap dipakai. 📖 **[Panduan lengkap](PANDUAN.md)**

PY-Surf adalah **browser untuk peneliti** di macOS, dibangun di atas **WebKit** dengan **Swift** dan **SwiftUI**. Fokusnya: terasa benar-benar Mac, hemat baterai dan RAM, serta menghormati privasi pengguna secara default.

### Fitur

**Riset & workspace**
- **Workspace per proyek** (mis. Disertasi, Manuskrip Jurnal, Mengajar, Pribadi): tab dan sesi terpisah, pindah cepat ⌃1…⌃9, tab bisa dipindah antar-workspace
- **Sitasi satu klik** (❝ di address bar atau ⇧⌘C): APA 7, IEEE, BibTeX, RIS dari DOI; huruf miring ikut saat ditempel ke Word
- **Referensi per workspace** (⇧⌘R): salin daftar pustaka, ekspor BibTeX/RIS untuk Zotero, Mendeley, LaTeX
- **Pustaka PDF per proyek**: simpan PDF jurnal ke folder workspace dengan nama "Penulis Tahun - Judul.pdf", terhubung ke referensinya (login institusi tetap berlaku)
- **Highlight & catatan**: highlight teks (4 warna, ⇧⌘H), panel Catatan per halaman (⌥⌘N), ekspor ke Markdown lengkap dengan sitasi
- **Versi gratis & peringatan retraksi**: lencana hijau bila ada versi Open Access legal, lencana merah bila artikel ditarik atau diragukan (data OpenAlex, Crossref, Retraction Watch)
- **Salin dengan Sitasi** (⌥⇧⌘C): “kutipan” (Penulis et al., 2023) siap tempel, bisa dengan entri daftar pustaka
- **Proxy perpustakaan kampus** (EZproxy): artikel berbayar dibuka lewat login kampus (⌥⌘P)
- **Impor** bookmark Safari/Chrome/Firefox dan referensi Zotero/Mendeley (BibTeX/RIS); **cadangkan & pulihkan** semua data
- **Mode Baca** (⌥⌘R): teks artikel bersih tanpa iklan, ukuran huruf & tema bisa diatur
- **8 gaya sitasi**: APA 7, IEEE, Harvard, Chicago, Vancouver, MLA 9, BibTeX, RIS
- **Cari di Workspace** (⇧⌘F): tab, referensi, catatan, highlight, bookmark, dan riwayat dalam satu kotak, di satu atau semua workspace

**Menjelajah**
- Multi-tab, restore sesi otomatis (juga setelah crash), buka kembali tab yang ditutup
- Address bar untuk URL dan pencarian, indikator HTTPS, progres loading; tombol **Salin** dan **Tempel & Buka**, DOI bisa langsung ditempel
- **Bookmark berkategori** (☆ atau ⌘D, kelola di ⌥⌘B), cari di halaman (⌘F), swipe trackpad, pinch zoom
- **Kualitas jurnal**: lencana Q1–Q4 (SJR), peringatan jurnal discontinued Scopus, DOAJ, dan tombol cek SINTA
- **Anotasi PDF** (⇧⌘E): sorot, garis bawah, catatan di PDF; salin sorotan sebagai Markdown
- **Antrean baca**: status Akan dibaca → Dikutip + ringkasan per referensi
- **Peringatan paper baru** (⇧⌘K) untuk topik/penulis, dengan notifikasi
- **Cadangan otomatis** harian ke iCloud Drive/folder pilihan
- **Jejak Sitasi** (⇧⌘J): "dikutip oleh" dan daftar pustaka sebuah artikel dari OpenAlex, tambah ke Referensi satu klik, telusuri berantai
- **Split View** (⇧⌘D): dua tab berdampingan dalam satu jendela
- **Panel AI** (⌥⌘I): Gemini, ChatGPT, Claude, Perplexity, Copilot, NotebookLM di samping halaman dengan akun Anda sendiri; **Kirim ke AI** dengan perintah siap pakai (ringkas, metode, kelemahan, tinjauan pustaka)
- **Sinkron dari Chrome** (Mac yang sama, otomatis): riwayat, kata kunci pencarian, dan bookmark baru Chrome ikut muncul di PY-Surf
- **Indikator RAM** di toolbar: total RAM aplikasi + semua tab, rincian per tab, tidurkan tab dengan satu klik
- **Kata sandi tersimpan** di Keychain Mac: tawaran simpan setelah login, isi dengan 🔑 / ⌥⌘A dan Touch ID, impor & ekspor CSV (Google, Chrome, Passwords)
- Link `target="_blank"` dibuka di tab baru; upload file dan dialog halaman web
- Menu klik kanan: unduh gambar, unduh file dari link, buka di tab baru
- **Riwayat** (⌘Y) dan **Riwayat Unduhan** (⌥⌘L): cari, buka, hapus
- **Saran di address bar** dari tab terbuka, bookmark, dan riwayat (↑/↓ lalu Enter)
- **Zoom per situs** (⌘+ / ⌘− / ⌘0) yang diingat, dan cetak halaman (⌘P)
- **Tab hemat RAM**: tab yang lama tidak dibuka "ditidurkan" dan dimuat lagi saat dibuka; saat RAM Mac menipis semua tab latar langsung ditidurkan; tombol **Bebaskan RAM** di [PY-Sys](https://github.com/periyad1/PY-Sys) ikut menidurkan tab latar PY-Surf
- Dua bahasa: **Indonesia & English** (menu PY-Surf → Bahasa / Language)
- **Tema**: Terang/Gelap, latar bawaan, atau gambar sendiri; halaman Tab Baru dengan bookmark & situs terakhir; tab aktif berwarna workspace
- Bisa dijadikan browser default macOS
- Pemberitahuan versi baru dari GitHub Releases

**Privasi & keamanan**
- Pemblokir pelacak & iklan bawaan (bisa dimatikan di Pengaturan)
- Jendela private (⇧⌘N): riwayat, cookie, data situs, dan riwayat unduhan tidak disimpan
- Unduhan ditandai karantina agar diperiksa Gatekeeper sebelum dibuka
- Halaman peringatan untuk sertifikat tidak valid, tanpa opsi melewati
- Berjalan di App Sandbox; tab yang crash dimuat ulang tanpa menutup aplikasi
- Data riset tersimpan di Mac; yang dikirim hanya nomor DOI: ke doi.org untuk sitasi, ke OpenAlex & Crossref untuk cek versi gratis/retraksi (bisa dimatikan)

### Dukung Pengembangan

PY-Surf gratis dan tanpa iklan. Jika bermanfaat, Anda bisa berkontribusi lewat **QRIS** (DANA, GoPay, OVO, ShopeePay, m-banking), nominal bebas. QR yang sama ada di menu **PY-Surf → Tentang PY-Surf**.

<p align="center"><img src="assets/donasi-qr.png" width="220" alt="QRIS kontribusi PY-Surf"></p>

Rencana lengkap ada di [ROADMAP.md](ROADMAP.md), perubahan tiap versi di [CATATAN-RILIS.md](CATATAN-RILIS.md).

### Kebutuhan Sistem

- macOS 14 Sonoma atau lebih baru
- Apple Silicon atau Intel

### Pasang

1. Unduh **`PY-Surf-x.y.z.dmg`** terbaru di [Releases](../../releases/latest), buka, lalu seret PY-Surf ke **Applications**.
2. **Saat pertama dibuka**, macOS menampilkan peringatan karena PY-Surf gratis dan tidak didaftarkan ke Apple. Lakukan sekali saja:
   - **macOS 15 Sequoia atau lebih baru:** buka PY-Surf → klik **Selesai** → **Pengaturan Sistem → Privasi & Keamanan** → gulir ke bawah → **Tetap Buka** → masukkan kata sandi Mac.
   - **macOS 14 Sonoma:** klik kanan PY-Surf di Applications → **Buka** → **Buka**.
   - **Alternatif (Terminal):** `xattr -dr com.apple.quarantine /Applications/PY-Surf.app`
3. Ikuti layar sambutan (pilih mesin pencari, folder PDF, dan proxy perpustakaan bila ada).

Langkah bergambar, cara memakai setiap fitur, contoh alur kerja, dan daftar pintasan ada di **[PANDUAN.md](PANDUAN.md)**.

### Build dari Kode

Tidak perlu Xcode, cukup **macOS Command Line Tools**:

```bash
xcode-select --install              # sekali saja
./build.sh --install                # build universal + pasang di /Applications + jalankan
./build.sh --install --arm64-only   # build cepat khusus Apple Silicon
./build.sh --dmg                    # buat installer build/PY-Surf-<versi>.dmg
./release.sh --simpan "catatan"     # simpan perubahan ke GitHub tanpa rilis
./release.sh                        # rilis: DMG + GitHub Release (butuh gh)
```

Jika sertifikat lokal **"PY-Sys Local"** (dari `./make-cert.sh` di repo PY-Sys) sudah ada, PY-Surf otomatis ditandatangani dengannya.

### Struktur

```
Package.swift            Swift Package (tanpa Xcode)
build.sh                 Build, pasang, dan buat DMG
release.sh               Simpan ke GitHub / rilis ke GitHub Releases
CATATAN-RILIS.md         Catatan perubahan tiap versi
PANDUAN.md / GUIDE.md    Panduan pengguna lengkap (Indonesia / English)
Sources/PYSurf/
  App/                   Titik masuk, menu, bahasa, pembaruan
  UI/                    Jendela, address bar, tab, unduhan, riwayat unduhan
  TabManager/            Pengelolaan tab
  WebEngine/             WKWebView, unduhan, pemblokir pelacak
  Research/              Sitasi, referensi, PDF, highlight, catatan, cek Open Access/retraksi, impor
  Storage/               Riwayat, bookmark, sesi, workspace, cadangan
Support/                 Info.plist, entitlements, ikon
```

---

## English

> **Status:** ✅ Version 1.0, ready to use. 📖 **[Full guide](GUIDE.md)**

PY-Surf is a **browser for researchers** on macOS, built on **WebKit** with **Swift** and **SwiftUI**. It aims to feel truly Mac-native, go easy on battery and RAM, and respect your privacy by default.

### Features

**Research & workspaces**
- **Per-project workspaces** (e.g. Dissertation, Journal Manuscript, Teaching, Personal): separate tabs and sessions, quick switching with ⌃1…⌃9, move tabs between workspaces
- **One-click citations** (❝ in the address bar or ⇧⌘C): APA 7, IEEE, BibTeX, RIS from DOIs; italics carry over when pasted into Word
- **References per workspace** (⇧⌘R): copy a bibliography, export BibTeX/RIS for Zotero, Mendeley, LaTeX
- **PDF library per project**: save journal PDFs to the workspace folder as "Author Year - Title.pdf", linked to their references (institutional logins still apply)
- **Highlights & notes**: highlight text (4 colors, ⇧⌘H), a per-page Notes panel (⌥⌘N), export to Markdown with citations
- **Free versions & retraction warnings**: a green badge when a legal Open Access version exists, a red badge when an article was retracted or flagged (data from OpenAlex, Crossref, Retraction Watch)
- **Copy with Citation** (⌥⇧⌘C): “quote” (Author et al., 2023) ready to paste, optionally with the reference entry
- **University library proxy** (EZproxy): open paywalled articles with your campus login (⌥⌘P)
- **Import** Safari/Chrome/Firefox bookmarks and Zotero/Mendeley references (BibTeX/RIS); **back up & restore** all data
- **Reader** (⌥⌘R): clean article text without ads, adjustable text size & theme
- **8 citation styles**: APA 7, IEEE, Harvard, Chicago, Vancouver, MLA 9, BibTeX, RIS
- **Search Workspace** (⇧⌘F): tabs, references, notes, highlights, bookmarks, and history in one box, in one or all workspaces

**Browsing**
- Tabs, automatic session restore (also after a crash), reopen closed tabs
- Address bar for URLs and search, HTTPS indicator, loading progress; **Copy** and **Paste & Go** buttons, paste a DOI directly
- **Journal quality**: Q1–Q4 badges (SJR), Scopus discontinued warnings, DOAJ, and a SINTA check button
- **PDF annotation** (⇧⌘E): highlight, underline, notes in the PDF; copy highlights as Markdown
- **Reading queue**: To read → Cited status + a summary per reference
- **New paper alerts** (⇧⌘K) for topics/authors, with notifications
- **Automatic daily backup** to iCloud Drive or a folder you choose
- **Citation Trail** (⇧⌘J): an article's "cited by" and references from OpenAlex, add to References in one click, follow the chain
- **Split View** (⇧⌘D): two tabs side by side in one window
- **AI panel** (⌥⌘I): Gemini, ChatGPT, Claude, Perplexity, Copilot, NotebookLM beside the page with your own account; **Send to AI** with ready-made prompts (summarize, method, weaknesses, literature review)
- **Sync from Chrome** (same Mac, automatic): Chrome history, search terms, and new bookmarks show up in PY-Surf
- **RAM indicator** in the toolbar: total RAM of the app + all tabs, per-tab breakdown, put tabs to sleep in one click
- **Saved passwords** in the Mac Keychain: offer to save after signing in, fill in with 🔑 / ⌥⌘A and Touch ID, CSV import & export (Google, Chrome, Passwords)
- **Bookmarks with categories** (☆ or ⌘D, manage with ⌥⌘B), find on page (⌘F), trackpad swipe, pinch to zoom
- `target="_blank"` links open in a new tab; file uploads and web page dialogs
- Context menu: download image, download linked file, open in new tab
- **History** (⌘Y) and **Download History** (⌥⌘L): search, open, remove
- **Address bar suggestions** from open tabs, bookmarks, and history (↑/↓ then Enter)
- **Per-site zoom** (⌘+ / ⌘− / ⌘0) that's remembered, and printing (⌘P)
- **RAM-saving tabs**: tabs you haven't opened in a while go to sleep and reload when you open them; when your Mac runs low on memory, all background tabs sleep right away; **Free up RAM** in [PY-Sys](https://github.com/periyad1/PY-Sys) also puts PY-Surf's background tabs to sleep
- Two languages: **Indonesian & English** (PY-Surf menu → Bahasa / Language)
- **Themes**: Light/Dark, built-in backgrounds, or your own image; a New Tab page with bookmarks & recent sites; the active tab uses the workspace color
- Can be set as the default macOS browser
- New version notices from GitHub Releases

**Privacy & security**
- Built-in tracker & ad blocker (can be turned off in Settings)
- Private windows (⇧⌘N): history, cookies, site data, and download history aren't saved
- Downloads are quarantined so Gatekeeper checks them before they open
- Warning page for invalid certificates, with no way to bypass it
- Runs in the App Sandbox; a crashed tab reloads without closing the app
- Research data stays on your Mac; only DOIs are sent: to doi.org for citations, to OpenAlex & Crossref for free-version/retraction checks (can be turned off)

### Support development

PY-Surf is free and ad-free. If it helps you, you can contribute via **QRIS** (Indonesian bank and e-wallet apps), any amount. The same QR is in **PY-Surf → About PY-Surf**.

<p align="center"><img src="assets/donasi-qr.png" width="220" alt="PY-Surf contribution QRIS"></p>

See [ROADMAP.md](ROADMAP.md) for the plan and [CATATAN-RILIS.md](CATATAN-RILIS.md) for release notes (in Indonesian).

### Requirements

- macOS 14 Sonoma or later
- Apple Silicon or Intel

### Install

1. Download the latest **`PY-Surf-x.y.z.dmg`** from [Releases](../../releases/latest), open it, and drag PY-Surf to **Applications**.
2. **The first time you open it**, macOS shows a warning because PY-Surf is free and not registered with Apple. Do this once:
   - **macOS 15 Sequoia or later:** open PY-Surf → click **Done** → **System Settings → Privacy & Security** → scroll down → **Open Anyway** → enter your Mac password.
   - **macOS 14 Sonoma:** right-click PY-Surf in Applications → **Open** → **Open**.
   - **Alternative (Terminal):** `xattr -dr com.apple.quarantine /Applications/PY-Surf.app`
3. Follow the welcome screen (choose a search engine, PDF folder, and library proxy if you have one).

How to use every feature, an example workflow, and all shortcuts are in **[GUIDE.md](GUIDE.md)**.

### Build from source

No Xcode needed, just the **macOS Command Line Tools**:

```bash
xcode-select --install              # once
./build.sh --install                # universal build + install to /Applications + launch
./build.sh --install --arm64-only   # quick Apple Silicon-only build
./build.sh --dmg                    # create build/PY-Surf-<version>.dmg
```

---

**Periyadi** — part of the **PY** app family.

---

### Komponen pihak ketiga · Third-party components

- **Readability.js** 0.6.0 (Mozilla), untuk Mode Baca / for Reader — Apache License 2.0. Lihat / see `Support/Readability-LICENSE.md` dan / and `Support/Readability-NOTICE`.
