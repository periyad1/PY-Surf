<p align="center"><img src="Support/logo.png" width="128" alt="Logo PY-Surf"></p>

<p align="center"><a href="https://github.com/periyad1/PY-Surf/actions/workflows/build.yml"><img src="https://github.com/periyad1/PY-Surf/actions/workflows/build.yml/badge.svg" alt="Build check"></a></p>

<h1 align="center">PY-Surf</h1>

<p align="center">Browser web native untuk macOS — ringan, privat, dan cepat.<br>
Saudara dari <a href="https://github.com/periyad1/PY-Sys">PY-Sys</a>.</p>

---

> **Status:** 🚧 Fase 0 (fondasi). Belum ada rilis.

## Tentang

PY-Surf adalah browser untuk macOS yang dibangun di atas **WebKit** dengan **Swift** dan **SwiftUI**. Fokusnya: terasa benar-benar Mac, hemat baterai dan RAM, serta menghormati privasi pengguna secara default.

## Fitur Saat Ini (v0.1, pengembangan)

- Multi-tab dengan shortcut standar macOS (⌘T, ⌘W, ⌘⇧T, ⌘L, ⌘R, ⌘[, ⌘], ⌃Tab)
- Address bar untuk URL dan pencarian, indikator HTTPS, progres loading
- Swipe trackpad untuk kembali/maju, pinch zoom
- Link `target="_blank"` dibuka di tab baru
- Tab yang crash dimuat ulang otomatis
- Riwayat penjelajahan lokal
- Berjalan di App Sandbox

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
```

Jika sertifikat lokal **"PY-Sys Local"** (dari `./make-cert.sh` di repo PY-Sys) sudah ada, PY-Surf otomatis ditandatangani dengannya.

## Struktur

```
Package.swift            Swift Package (tanpa Xcode)
build.sh                 Build, pasang, dan buat DMG
Sources/PYSurf/
  App/                   Titik masuk & menu/shortcut
  UI/                    Jendela, address bar, baris tab
  TabManager/            Pengelolaan tab
  WebEngine/             WKWebView & pengolah URL
  Storage/               Riwayat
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
