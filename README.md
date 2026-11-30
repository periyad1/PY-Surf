<p align="center"><img src="Support/logo.png" width="128" alt="Logo PY-Surf"></p>

<p align="center"><a href="https://github.com/periyad1/PY-Surf/actions/workflows/build.yml"><img src="https://github.com/periyad1/PY-Surf/actions/workflows/build.yml/badge.svg" alt="Build check"></a></p>

<h1 align="center">PY-Surf</h1>

<p align="center">Browser web native untuk macOS — ringan, privat, dan cepat.<br>
Saudara dari <a href="https://github.com/periyad1/PY-Sys">PY-Sys</a>.</p>

---

> **Status:** 🚧 Fase 1 (MVP). Belum ada rilis.

## Tentang

PY-Surf adalah browser untuk macOS yang dibangun di atas **WebKit** dengan **Swift** dan **SwiftUI**. Fokusnya: terasa benar-benar Mac, hemat baterai dan RAM, serta menghormati privasi pengguna secara default.

## Fitur Saat Ini (v0.2, pengembangan)

**Menjelajah**
- Multi-tab, restore sesi otomatis (juga setelah crash), buka kembali tab yang ditutup
- Address bar untuk URL dan pencarian, indikator HTTPS, progres loading
- Bookmark (⌘D), cari di halaman (⌘F), swipe trackpad, pinch zoom
- Link `target="_blank"` dibuka di tab baru; upload file dan dialog halaman web
- Bisa dijadikan browser default macOS
- Menu klik kanan: unduh gambar, unduh file dari link, buka di tab baru
- Pemberitahuan versi baru dari GitHub Releases

**Privasi & keamanan**
- Pemblokir pelacak & iklan bawaan (bisa dimatikan di menu PY-Surf)
- Jendela private (⇧⌘N): riwayat, cookie, dan data situs tidak disimpan
- Unduhan ditandai karantina agar diperiksa Gatekeeper sebelum dibuka
- Halaman peringatan untuk sertifikat tidak valid, tanpa opsi melewati
- Berjalan di App Sandbox; tab yang crash dimuat ulang tanpa menutup aplikasi

Rencana lengkap ada di [ROADMAP.md](ROADMAP.md).

## Kebutuhan Sistem

- macOS 14 Sonoma atau lebih baru
- Apple Silicon atau Intel

## Build dari Kode

Tidak perlu Xcode, cukup **macOS Command Line Tools**:

```bash
xcode-select --install          # sekali saja
./build.sh --install            # build universal + pasang di /Applications + jalankan
./build.sh --install --arm64-only   # build cepat khusus Apple Silicon
./build.sh --dmg                # buat installer build/PY-Surf-<versi>.dmg
./release.sh --simpan "catatan"  # simpan perubahan ke GitHub tanpa rilis
./release.sh                    # rilis: DMG + GitHub Release (butuh gh)
```

Jika sertifikat lokal **"PY-Sys Local"** (dari `./make-cert.sh` di repo PY-Sys) sudah ada, PY-Surf otomatis ditandatangani dengannya.

## Struktur

```
Package.swift            Swift Package (tanpa Xcode)
build.sh                 Build, pasang, dan buat DMG
release.sh               Simpan ke GitHub / rilis ke GitHub Releases
CATATAN-RILIS.md         Catatan perubahan tiap versi
Sources/PYSurf/
  App/                   Titik masuk, menu/shortcut, pembaruan
  UI/                    Jendela, address bar, baris tab
  TabManager/            Pengelolaan tab
  WebEngine/             WKWebView, unduhan, pemblokir pelacak
  Storage/               Riwayat, bookmark, sesi
Support/                 Info.plist, entitlements, ikon
```

## Teknologi

| Komponen | Pilihan |
|---|---|
| Engine | WebKit (`WKWebView`) |
| Bahasa | Swift |
| UI | SwiftUI + AppKit |
| Build | Swift Package Manager + `build.sh` |

## Penulis

**Periyadi** — bagian dari keluarga aplikasi **PY**.
