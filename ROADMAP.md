# 🏄 PY-Surf — Roadmap

> Browser web native untuk macOS yang ringan, privat, dan cepat.
> Saudara dari [PY-Sys](https://github.com/periyad1/PY-Sys).

**Status:** ✅ v1.6 — berikutnya 1.7 · **Pembaruan terakhir:** 9 Desember 2026

---

## 🎯 Visi

PY-Surf adalah **browser untuk peneliti** yang **terasa benar-benar Mac**: setiap proyek riset punya ruang kerjanya sendiri (tab, PDF jurnal, sitasi, dan catatan), hemat baterai dan RAM, serta menghormati privasi pengguna secara default.

**Fitur pembeda (diputuskan 30 November 2026):** mode riset/akademik di atas fondasi workspace per proyek.

## 🧱 Keputusan Teknis Dasar

| Aspek | Keputusan |
|---|---|
| Engine | WebKit (`WKWebView`) |
| Bahasa & UI | Swift, SwiftUI + AppKit |
| macOS minimum | macOS 14 Sonoma (ekstensi butuh macOS 15.4+) |
| Arsitektur CPU | Apple Silicon & Intel (Universal) |
| Build | Swift Package + `build.sh` (tanpa Xcode, seperti PY-Sys) |
| Distribusi | GitHub Releases, gratis tanpa notarisasi Apple (panduan membuka pertama kali di [PANDUAN.md](PANDUAN.md#32-membuka-pertama-kali-penting)) |
| Auto-update | Dari GitHub Releases (seperti PY-Sys) |
| Bundle ID | `id.pysurf.app` |
| Bahasa aplikasi | Bahasa Indonesia & English (bisa dipilih di menu) |

## ❓ Keputusan yang Masih Terbuka

- [x] **Fitur pembeda utama**: mode riset/akademik + workspace per proyek
- [x] Mesin pencari default: DuckDuckGo; bisa diganti ke Google, Bing, atau Google Scholar
- [ ] Penyedia proteksi phishing/malware (mis. Google Safe Browsing) dan implikasi privasinya
- [ ] Lisensi proyek (MIT, GPL, atau closed source)

---

## 🚀 Fase 0 — Fondasi (Minggu 1–2)

Tujuan: proyek siap dikembangkan dengan arsitektur yang rapi.

- [x] Swift Package `PYSurf` + `build.sh` (tanpa Xcode)
- [x] Struktur modul terpisah: `UI`, `TabManager`, `WebEngine`, `Storage`
- [x] Aktifkan App Sandbox dan entitlement jaringan
- [x] Signing dengan sertifikat lokal "PY-Sys Local" (Developer ID + notarisasi saat rilis)
- [x] CI GitHub Actions: build otomatis
- [x] README
- [ ] LICENSE, CONTRIBUTING

## 🌱 Fase 1 — MVP (Minggu 3–8)

Tujuan: browser yang bisa dipakai sehari-hari untuk kebutuhan dasar.

**Navigasi inti**
- [x] Jendela dengan `WKWebView` dan multi-tab
- [x] Address bar: URL + pencarian, back/forward/reload
- [x] Shortcut standar: ⌘T, ⌘W, ⌘L, ⌘⇧T, ⌘[ / ⌘], ⌘F, ⌘R, ⌘D
- [x] Gestur trackpad (swipe back/forward, pinch zoom)
- [x] Jendela utama + jendela private
- [ ] Banyak jendela utama

**Data dasar**
- [x] Riwayat (penyimpanan lokal JSON; SwiftData/SQLite di v1.0)
- [x] Bookmark sederhana (⌘D, menu Bookmark)
- [x] Restore sesi setelah aplikasi ditutup atau crash

**Stabilitas & keamanan**
- [x] Reload otomatis tab yang crash (`webViewWebContentProcessDidTerminate`)
- [x] Download manager + atribut `com.apple.quarantine`
- [x] Indikator HTTPS dan halaman peringatan sertifikat
- [x] Izin situs: kamera, mikrofon
- [ ] Izin situs: lokasi, notifikasi

**Privasi**
- [x] Content blocker iklan/tracker via `WKContentRuleList` (daftar bawaan)
- [x] Jendela private (`WKWebsiteDataStore.nonPersistent()`)

**Rilis**
- [x] Bisa diset sebagai browser default
- [x] Cari di halaman, upload file, dialog `alert`/`confirm`, halaman error
- [x] Pemberitahuan & unduhan pembaruan dari GitHub Releases
- [x] Menu klik kanan: unduh gambar / file dari link
- [x] Dua bahasa: Indonesia & English
- [x] Riwayat Unduhan (⌥⌘L)
- [ ] 🏁 **Rilis v0.2 (beta publik pertama)**

## 🌊 Fase 2 — v1.0 (Bulan 3–5)

Tujuan: siap menggantikan browser utama pengguna.

- [x] Impor bookmark dari Safari, Chrome, Edge, dan Firefox (file HTML)
- [ ] Impor riwayat dan password
- [x] Integrasi Keychain dan autofill kata sandi (1.2); passkey belum (perlu entitlement Apple)
- [x] Saran address bar dari riwayat, bookmark, dan tab terbuka
- [x] Riwayat penjelajahan (⌘Y)
- [x] **Fitur pembeda: PY-Surf Riset** (lihat bagian di bawah)
- [ ] Profil terpisah (mis. Kerja / Pribadi)
- [x] Zoom per situs
- [ ] Reader mode, Picture-in-Picture
- [x] Penampil PDF (bawaan WebKit) dan print
- [x] Tab suspension: tab tidak aktif ditidurkan, restore sesi hanya memuat tab aktif
- [x] Tanggap tekanan memori macOS + integrasi "Bebaskan RAM" PY-Sys
- [ ] Throttling tab background (hemat baterai)
- [ ] Proteksi phishing/malware
- [ ] Daftar blokir besar (EasyList) untuk content blocker
- [x] Sambutan pertama kali, jendela Pengaturan (⌘,), cadangkan & pulihkan data, menu Bantuan + panduan lengkap
- [ ] Aksesibilitas: VoiceOver dan navigasi penuh dengan keyboard
- [ ] Tes otomatis untuk alur inti (swift test di CI)
- [x] 🏁 **Rilis v1.0**

## 🔬 PY-Surf Riset — fitur pembeda (0.4 → 1.0)

Tujuan: semua kebutuhan menjelajah literatur untuk satu proyek riset ada di satu tempat.

**0.4 — Workspace per proyek**
- [x] Workspace (mis. "Disertasi", "Manuskrip Jurnal", "Mengajar", "Pribadi"), masing-masing dengan tab dan sesinya sendiri
- [x] Pindah workspace cepat (⌃1…⌃9) dan pemilih di toolbar, dengan warna/ikon per workspace
- [x] Pindahkan tab ke workspace lain
- [ ] Bookmark per workspace

**0.5 — Sitasi satu klik**
- [x] Deteksi DOI & metadata artikel otomatis (meta tag `citation_*`, DOI di halaman/URL)
- [x] Buat sitasi **APA 7** dan **IEEE** (serta BibTeX) lewat DOI → Crossref; salin dengan satu klik
- [x] Daftar referensi per workspace, ekspor ke **BibTeX** dan **RIS** (untuk Zotero/Mendeley/LaTeX)

**0.6 — Pustaka PDF per proyek**
- [x] "Simpan PDF ke proyek": PDF jurnal disimpan ke folder workspace dengan nama rapi (Penulis Tahun - Judul.pdf)
- [x] PDF tersimpan otomatis terhubung ke referensinya (DOI), juga DOI dibaca dari isi PDF
- [x] Buka cepat PDF proyek dari PY-Surf (jendela Referensi, folder PDF per workspace)

**0.7 — Catatan & highlight**
- [x] Highlight teks di halaman web dan catatan per halaman (juga untuk PDF), tersimpan per workspace
- [ ] Highlight di dalam PDF
- [x] Ekspor catatan + referensi ke Markdown (untuk Obsidian/Word)
- [x] Tema tampilan (terang/gelap, latar bawaan, gambar sendiri), halaman Tab Baru, tab aktif berwarna

**0.8 — Pencarian & clipboard**
- [x] Pencarian di seluruh workspace (tab, referensi, catatan, highlight, bookmark, riwayat)
- [x] Tombol Salin & Tempel di address bar; DOI bisa langsung diketik/ditempel

**0.9 — Integritas & akses**
- [x] Lencana versi gratis (Open Access) dari OpenAlex
- [x] Peringatan retraksi/koreksi (Crossref + Retraction Watch, OpenAlex), di halaman dan di daftar referensi
- [x] Salin kutipan dengan sitasi dalam teks APA (+ entri daftar pustaka)

**1.0 — Siap dibagikan**
- [x] Buka lewat proxy perpustakaan kampus (EZproxy)
- [x] Impor referensi dari Zotero/Mendeley/EndNote/Scopus (BibTeX, RIS) dan bookmark Safari/Chrome/Firefox
- [x] Pengaturan, sambutan, cadangan/pemulihan, panduan lengkap (ID & EN)

**1.1 — Kenyamanan & membaca**
- [x] ⌘1–⌘9, seret tab untuk mengurutkan, Cari Tab (⇧⌘A)
- [x] Gaya sitasi Harvard, Chicago, Vancouver, MLA 9
- [x] Saran pencarian online (bisa dimatikan)
- [x] Mode Baca
- [x] Simpan halaman sebagai PDF / arsip web; alat pengembang

**1.2 — Selesai**
- [x] Kata sandi tersimpan di Keychain Mac: tawaran simpan, isi dengan Touch ID (🔑 / ⌥⌘A), impor/ekspor CSV

**1.3 — Rencana**
- [x] Indikator RAM di toolbar dengan rincian per tab
- [x] Kualitas jurnal: kuartil SJR, discontinued Scopus, DOAJ, cek SINTA (1.6)
- [x] Anotasi PDF dengan PDFKit, salin sorotan (1.6)
- [x] Antrean baca + ringkasan per referensi (1.6)
- [x] Peringatan paper baru (OpenAlex) dengan notifikasi (1.6)
- [x] Cadangan otomatis harian ke folder pilihan (1.6)
- [x] Kirim masukan ke GitHub Issues (1.6)
- [x] Jejak Sitasi: dikutip oleh & daftar pustaka dari OpenAlex (1.5)
- [x] Split view dua tab (1.5)
- [x] Simpan PDF dari Mode Baca (1.5)
- [x] Ambil tab yang terbuka di Chrome (1.5)
- [x] Sinkron satu arah dari Chrome di Mac yang sama: riwayat, pencarian, bookmark (1.4)
- [x] Panel AI di samping (Gemini, ChatGPT, Claude, Perplexity, Copilot, NotebookLM) dengan "Kirim ke AI" (1.4)
- [ ] Izin kamera/mikrofon per situs
- [ ] Profil terpisah per workspace (login & cookie berbeda)
- [ ] Impor riwayat dan tab terbuka dari Chrome/Edge/Brave/Firefox
- [ ] Jejak sitasi (cited by, artikel terkait) dari OpenAlex
- [ ] Split view
- [ ] Jeda/lanjutkan unduhan

**1.x — Berikutnya (tetap hemat RAM: data diambil hanya saat dibutuhkan)**
- [ ] Highlight di dalam PDF dan nomor halaman otomatis saat menyalin kutipan dari PDF
- [ ] Sinkronisasi antar-Mac lewat iCloud Drive
- [ ] Uji dan perbaiki deteksi di situs jurnal utama berdasarkan laporan pengguna: IEEE Xplore, ScienceDirect, SpringerLink, MDPI, Scopus, Google Scholar, Garuda, SINTA

**Prinsip privasi riset:** semua data riset disimpan di Mac pengguna. Yang dikirim ke luar hanya DOI: ke Crossref saat membuat sitasi, dan ke OpenAlex & Crossref untuk memeriksa versi gratis dan retraksi (bisa dimatikan).

## 🌴 Fase 3 — v2.0 (Bulan 6+)

Tujuan: ekosistem dan fitur lanjutan.

- [ ] Dukungan ekstensi via `WKWebExtension` (macOS 15.4+)
- [ ] Sinkronisasi antar-Mac (iCloud/CloudKit)
- [ ] Grup tab / workspace
- [ ] Integrasi dengan PY-Sys (mis. pemantauan memori per tab)
- [ ] Kustomisasi tema dan tata letak
- [ ] Laporan crash anonim (opt-in)

---

## ✅ Daftar Uji Situs Nyata

Setiap rilis diuji minimal pada:

- Google (Search, Docs, Drive, Gmail), YouTube
- Login OAuth/SSO (Google, Microsoft, SSO kampus)
- Internet banking dan halaman pembayaran
- GitHub, Overleaf, situs jurnal ilmiah (Scopus, IEEE Xplore)
- Situs dengan popup, upload, dan download file

## 📏 Prinsip Pengembangan

1. **Native dulu**: ikuti pedoman antarmuka macOS (Human Interface Guidelines).
2. **Privasi secara default**: tidak ada telemetri tanpa persetujuan.
3. **Ringan**: setiap fitur baru diukur dampaknya terhadap RAM dan baterai (Instruments).
4. **Stabil di atas segalanya**: satu tab yang crash tidak boleh menjatuhkan aplikasi.
5. **Fokus**: satu fitur pembeda yang tajam lebih baik daripada fitur Chrome yang lengkap.

---

**Penulis:** Periyadi · Bagian dari keluarga aplikasi **PY**
