# 🏄 PY-Surf — Roadmap

> Browser web native untuk macOS yang ringan, privat, dan cepat.
> Saudara dari [PY-Sys](https://github.com/periyad1/PY-Sys).

**Status:** Fase 2 (menuju v1.0), versi 0.3.1 · **Pembaruan terakhir:** 30 November 2026

---

## 🎯 Visi

PY-Surf adalah browser yang **terasa benar-benar Mac**: hemat baterai dan RAM, menghormati privasi pengguna secara default, dan tidak menjadi tiruan Chrome.

## 🧱 Keputusan Teknis Dasar

| Aspek | Keputusan |
|---|---|
| Engine | WebKit (`WKWebView`) |
| Bahasa & UI | Swift, SwiftUI + AppKit |
| macOS minimum | macOS 14 Sonoma (ekstensi butuh macOS 15.4+) |
| Arsitektur CPU | Apple Silicon & Intel (Universal) |
| Build | Swift Package + `build.sh` (tanpa Xcode, seperti PY-Sys) |
| Distribusi | GitHub Releases, ditandatangani + notarisasi |
| Auto-update | Dari GitHub Releases (seperti PY-Sys) |
| Bundle ID | `id.pysurf.app` |
| Bahasa aplikasi | Bahasa Indonesia & English (bisa dipilih di menu) |

## ❓ Keputusan yang Masih Terbuka

- [ ] **Fitur pembeda utama**: privasi, manajemen tab (vertical tabs/workspace), atau mode riset/akademik?
- [ ] Mesin pencari default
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

- [ ] Import bookmark, riwayat, dan password dari Safari & Chrome
- [ ] Integrasi Keychain, passkey, dan autofill
- [x] Saran address bar dari riwayat, bookmark, dan tab terbuka
- [x] Riwayat penjelajahan (⌘Y)
- [ ] **Fitur pembeda utama** (sesuai keputusan terbuka di atas)
- [ ] Profil terpisah (mis. Kerja / Pribadi)
- [x] Zoom per situs
- [ ] Reader mode, Picture-in-Picture
- [x] Penampil PDF (bawaan WebKit) dan print
- [x] Tab suspension: tab tidak aktif ditidurkan, restore sesi hanya memuat tab aktif
- [x] Tanggap tekanan memori macOS + integrasi "Bebaskan RAM" PY-Sys
- [ ] Throttling tab background (hemat baterai)
- [ ] Proteksi phishing/malware
- [ ] Daftar blokir besar (EasyList) untuk content blocker
- [ ] Onboarding: import data → set browser default → mulai
- [ ] Aksesibilitas: VoiceOver dan navigasi penuh dengan keyboard
- [ ] Tes otomatis untuk alur inti (swift test di CI)
- [ ] 🏁 **Rilis v1.0**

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
