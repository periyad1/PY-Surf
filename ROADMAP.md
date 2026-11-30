# 🏄 PY-Surf — Roadmap

> Browser web native untuk macOS yang ringan, privat, dan cepat.
> Saudara dari [PY-Sys](https://github.com/periyad1/PY-Sys).

**Status:** Perencanaan · **Pembaruan terakhir:** 30 November 2026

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
| Build | Swift Package + build.sh (tanpa Xcode, seperti PY-Sys) |
| Distribusi | GitHub Releases, ditandatangani + notarisasi |
| Auto-update | Sparkle (feed dari GitHub Releases) |
| Bundle ID | `id.pysurf.app` |
| Bahasa aplikasi | Bahasa Indonesia & Inggris |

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
- [x] Aktifkan App Sandbox dan entitlement jaringan (hardened runtime saat rilis Developer ID)
- [ ] Siapkan signing (Developer ID) dan alur notarisasi
- [x] CI GitHub Actions: build otomatis
- [ ] README, LICENSE, CONTRIBUTING

## 🌱 Fase 1 — MVP (Minggu 3–8)

Tujuan: browser yang bisa dipakai sehari-hari untuk kebutuhan dasar.

**Navigasi inti**
- [ ] Jendela dengan `WKWebView` dan multi-tab
- [ ] Address bar: URL + pencarian, back/forward/reload
- [ ] Shortcut standar: ⌘T, ⌘W, ⌘L, ⌘⇧T, ⌘[ / ⌘], ⌘F, ⌘R
- [ ] Gestur trackpad (swipe back/forward, pinch zoom)
- [ ] Banyak jendela

**Data dasar**
- [ ] Riwayat (penyimpanan lokal, SwiftData/SQLite)
- [ ] Bookmark sederhana
- [ ] Restore sesi setelah aplikasi ditutup atau crash

**Stabilitas & keamanan**
- [ ] Reload otomatis tab yang crash (`webViewWebContentProcessDidTerminate`)
- [ ] Download manager + atribut `com.apple.quarantine`
- [ ] Indikator HTTPS dan peringatan sertifikat
- [ ] Izin situs: kamera, mikrofon, lokasi, notifikasi

**Privasi**
- [ ] Content blocker iklan/tracker via `WKContentRuleList`
- [ ] Jendela private (`WKWebsiteDataStore.nonPersistent()`)

**Rilis**
- [ ] Bisa diset sebagai browser default
- [ ] Auto-update via Sparkle
- [ ] 🏁 **Rilis v0.1 (beta publik)**

## 🌊 Fase 2 — v1.0 (Bulan 3–5)

Tujuan: siap menggantikan browser utama pengguna.

- [ ] Import bookmark, riwayat, dan password dari Safari & Chrome
- [ ] Integrasi Keychain, passkey, dan autofill
- [ ] Saran address bar dari riwayat, bookmark, dan tab terbuka
- [ ] **Fitur pembeda utama** (sesuai keputusan terbuka di atas)
- [ ] Profil terpisah (mis. Kerja / Pribadi)
- [ ] Zoom per situs, Reader mode, Picture-in-Picture
- [ ] Penampil PDF dan print
- [ ] Throttling tab background + tab suspension (hemat RAM & baterai)
- [ ] Proteksi phishing/malware
- [ ] Onboarding: import data → set browser default → mulai
- [ ] Aksesibilitas: VoiceOver dan navigasi penuh dengan keyboard
- [ ] Tes UI otomatis (XCUITest) untuk alur inti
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
