# Catatan Rilis PY-Surf

## Belum dirilis

## 1.6.0 — 2026-12-10

- Kualitas jurnal di halaman artikel: lencana kuartil Scopus/SJR (Q1–Q4), peringatan jurnal discontinued Scopus, status DOAJ, h-index, dan tombol Cek di SINTA (data SJR & daftar discontinued diimpor sekali di Pengaturan → Riset)
- Anotasi PDF (⇧⌘E atau ✎ di tab PDF; dari Referensi lewat klik kanan): sorotan 3 warna, garis bawah, catatan; Salin Sorotan sebagai Markdown dengan nomor halaman; anotasi tersimpan di dalam PDF
- Antrean baca di Referensi: status Akan dibaca → Sedang dibaca → Sudah dibaca → Dikutip, ringkasan per referensi, dan saringan status
- Peringatan paper baru (⇧⌘K): ikuti topik atau penulis, diperiksa seminggu sekali lewat OpenAlex, dengan notifikasi
- Cadangan otomatis harian ke folder pilihan (mis. iCloud Drive), 7 cadangan terbaru disimpan
- Bantuan → Kirim Masukan atau Laporkan Masalah: formulir GitHub berisi versi PY-Surf & macOS

## 1.5.0 — 2026-12-10

- Jejak Sitasi (⇧⌘J atau ⛬ di address bar): paper yang mengutip artikel ini dan daftar pustakanya dari OpenAlex, urut dari yang paling banyak dikutip; tambah ke Referensi satu klik dan telusuri berantai (snowballing)
- Split View (⇧⌘D, atau klik kanan tab → Buka di Sebelah Kanan): dua tab berdampingan, garis tengah bisa diseret, tukar kiri–kanan
- Simpan PDF dari Mode Baca (tombol di bilah Mode Baca, atau ⇧⌘S saat Mode Baca terbuka): teks artikel bersih tanpa iklan
- Ambil Tab dari Chrome (menu Navigasi): semua tab yang terbuka di Chrome masuk ke PY-Surf sebagai tab tidur, tidak langsung memakan RAM

## 1.4.0 — 2026-12-10

- Panel AI (⌥⌘I atau ✨ di toolbar): Gemini, ChatGPT, Claude, Perplexity, Copilot, atau NotebookLM di samping halaman dengan akun Anda sendiri, tanpa kunci API; lebarnya bisa diubah
- Kirim ke AI (⇧⌥⌘I untuk Ringkas): teks artikel atau teks terpilih + judul, alamat, dan DOI ditempel di kotak chat dengan perintah siap pakai (ringkas, metode, kelemahan, tinjauan pustaka, istilah, terjemahan)
- Sinkron dari Google Chrome di Mac yang sama (Pengaturan → Data): riwayat, kata kunci pencarian (jadi saran di address bar), dan bookmark baru Chrome masuk otomatis tiap ±30 detik, satu arah; kata sandi Chrome tidak dibaca
- Hemat RAM: halaman AI baru dimuat saat panel dibuka dan dilepas bila panel tertutup lebih dari 10 menit

## 1.3.0 — 2026-12-09

- Indikator RAM di toolbar: total RAM PY-Surf (aplikasi + semua proses tab) dengan warna hijau/kuning/merah; klik untuk rincian (aplikasi, tab, GPU, jaringan, CPU), RAM per tab, menidurkan satu tab, atau menidurkan semua tab latar. Angka proses tab dikirim PY-Sys 1.7.7+ karena sandbox Apple melarang PY-Surf mengukurnya sendiri. Bisa disembunyikan di Pengaturan → Privasi & RAM

## 1.2.0 — 2026-12-09

- Kata sandi tersimpan: setelah login, PY-Surf menawarkan menyimpan kata sandi (login dua langkah seperti Google juga dikenali); klik kotak email/kata sandi (atau tombol 🔑 / ⌥⌘A) lalu Touch ID untuk mengisi form login; pilihan isi otomatis di Pengaturan → Kata Sandi
- Kata sandi disimpan terenkripsi di Keychain Mac, tidak dikirim ke mana pun, dan tidak ikut file cadangan; situs tidak bisa membacanya
- Pengaturan → Kata Sandi: cari, lihat, salin (clipboard dibersihkan setelah 60 detik), hapus, serta impor/ekspor CSV dari Google Password Manager, Chrome, Edge, Firefox, dan app Passwords Mac

## 1.1.0 — 2026-12-09

- Tab: ⌘1–⌘8 ke tab ke-n, ⌘9 ke tab terakhir; seret tab untuk mengubah urutan; Cari Tab (⇧⌘A)
- Gaya sitasi baru: Harvard, Chicago (author-date), Vancouver, dan MLA 9, lengkap dengan huruf miring dan daftar pustaka (urut abjad atau bernomor)
- Saran pencarian online di address bar dari mesin pencari pilihan (bisa dimatikan; tidak pernah di jendela private, untuk alamat, atau DOI)
- Mode Baca (⌥⌘R atau tombol 📄): teks artikel tanpa iklan dan menu, dengan ukuran huruf, Serif/Sans, dan tema Terang/Sepia/Gelap; memakai Readability.js dari Mozilla
- Simpan halaman sebagai PDF satu halaman panjang (⇧⌘S) atau arsip web
- Alat pengembang (Periksa Elemen) bisa dinyalakan di Pengaturan → Umum

## 1.0.1 — 2026-12-01

- Sematkan tab (klik kanan tab → Sematkan Tab, atau File → Sematkan Tab): tab tampil ringkas di paling kiri, tidak bisa ditutup (✕, ⌘W, atau oleh situsnya) sampai dilepas, dan tetap tersimpan di workspace setelah PY-Surf dibuka lagi

## 1.0.0 — 2026-11-30

**PY-Surf 1.0: siap dipakai dan dibagikan.** Panduan lengkap: [PANDUAN.md](PANDUAN.md) · [GUIDE.md](GUIDE.md)

- Jendela Pengaturan (⌘,): Umum, Riset, Tampilan, Privasi & RAM, Data
- Pilihan mesin pencari: DuckDuckGo, Google, Bing, atau Google Scholar
- Proxy perpustakaan kampus (EZproxy): artikel berbayar dibuka lewat login kampus dari lencana "Berbayar" atau ⌥⌘P
- Impor bookmark dari Safari, Chrome, Edge, dan Firefox (file HTML)
- Impor referensi dari Zotero, Mendeley, EndNote, Scopus, dan Google Scholar (BibTeX/RIS) ke workspace aktif
- Cadangkan & pulihkan semua data (workspace, tab, referensi, catatan, bookmark, riwayat) dalam satu file
- Jendela sambutan saat pertama dibuka, termasuk pengaturan awal
- Halaman Tab Baru: kotak pencarian bisa langsung diketik (alamat, kata kunci, atau DOI); tombol ✕ per situs dan Hapus Semua di Terakhir Dikunjungi (riwayat tetap utuh)
- Kategori bookmark: pilih kategori saat menekan ☆, jendela Kelola Bookmark (⌥⌘B) untuk membuat, mengganti nama, mengurutkan, dan menghapus kategori serta memindahkan bookmark (bisa diseret); menu Bookmark per kategori; filter kategori di halaman Tab Baru; folder dari Safari/Chrome/Firefox ikut menjadi kategori saat impor
- Menu Bantuan: Panduan (⌘?), Tampilkan Sambutan, Laporkan Masalah
- Jendela Tentang PY-Surf: versi, tautan, dan QR kontribusi (QRIS) untuk mendukung pengembangan
- Lokasi unduhan bisa dipilih: langsung ke Downloads, tanyakan setiap kali (Simpan Sebagai…), atau ke folder pilihan; atur di Pengaturan → Umum atau panel Unduhan; klik kanan → Unduh File/Gambar Sebagai… untuk sesekali
- Panduan: langkah ekspor/impor Mendeley Reference Manager diperbarui
- README: cara membuka PY-Surf pertama kali di macOS 14 dan macOS 15+ tanpa Developer ID

- Versi gratis (Open Access): di halaman artikel berbayar muncul lencana hijau "PDF Gratis"/"Versi Gratis" bila ada versi legal di repositori, arXiv, atau situs penerbit; klik untuk membukanya di tab baru
- Lencana abu-abu "Berbayar" untuk artikel tertutup (perlu langganan/login institusi) tanpa versi gratis; klik untuk tips akses dan pencarian di Google Scholar
- Peringatan retraksi: artikel yang ditarik, diragukan (expression of concern), atau dikoreksi diberi lencana merah/oranye di address bar beserta rincian dan tautan pemberitahuannya; juga diperingatkan saat membuat sitasi
- Jendela Referensi: semua referensi ber-DOI diperiksa otomatis; tanda merah untuk yang ditarik, tombol hijau untuk membuka versi gratis
- Salin dengan Sitasi: pilih teks → klik kanan → Salin dengan Sitasi (APA), menghasilkan “kutipan” (Penulis et al., 2023), bisa sekalian dengan entri daftar pustaka; juga ⌥⇧⌘C dan dari daftar highlight di panel Catatan
- Pemeriksaan hanya mengirim DOI ke OpenAlex & Crossref, hasil disimpan 7 hari, tidak berjalan di jendela private, dan bisa dimatikan di Pengaturan → Riset

## 0.8.0 — 2026-11-30

- Cari di Workspace (⇧⌘F, tombol 🔍 di toolbar): satu kotak untuk mencari tab, referensi, isi catatan, teks highlight, bookmark, dan riwayat; bisa di workspace ini atau di semua workspace
- Hasil pencarian langsung dibuka: tab dipilih, referensi membuka PDF tersimpan atau DOI-nya, highlight membuka halamannya lalu melompat ke teks yang di-highlight
- Tombol Salin di address bar: salin alamat halaman; tahan klik untuk menyalin judul & alamat, tautan Markdown, atau tautan DOI (⌃⌘C)
- Tombol Tempel di address bar: tempel alamat, DOI, atau kata kunci dari clipboard lalu langsung dibuka; tahan klik untuk menempel tanpa membuka (⌃⌘V)
- Ketik atau tempel DOI saja (mis. 10.1109/5.771073) di address bar: langsung dibuka lewat doi.org
- Alamat yang terpotong baris saat disalin dari PDF otomatis digabung saat ditempel
- Perbaikan: garis fokus biru tidak lagi muncul di tab yang tidak aktif saat PY-Surf dibuka; yang ditandai hanya tab aktif

## 0.7.0 — 2026-11-30

- Highlight teks di halaman: pilih teks → klik kanan → Highlight (kuning, hijau, biru, merah muda) atau ⇧⌘H; highlight tersimpan dan muncul lagi saat halaman dibuka
- Panel Catatan (⌥⌘N, tombol di toolbar): catatan per halaman dan daftar highlight (klik untuk melompat ke teksnya)
- Ekspor catatan workspace ke Markdown: judul, tautan, sitasi APA, highlight sebagai kutipan, dan catatan
- Tab yang sedang dibuka kini jelas terlihat: latar dan garis berwarna workspace (ungu di jendela private), judul tebal
- Menu View → Tema: mode Terang/Gelap/Ikuti Sistem, latar Laut/Senja/Hutan/Malam, atau gambar sendiri
- Halaman Tab Baru: latar tema, nama workspace, bookmark, dan situs yang terakhir dikunjungi

## 0.6.0 — 2026-11-30

- Pustaka PDF per proyek: "Simpan PDF ke Proyek" dari halaman artikel (tombol ❝) atau dari PDF yang sedang terbuka
- PDF disimpan ke folder pilihan Anda (sekali pilih, mis. Documents/PY-Surf), satu subfolder per workspace, dengan nama rapi "Penulis Tahun - Judul.pdf"
- PDF diunduh lewat tab itu sendiri, jadi login institusi (IEEE, ScienceDirect, Scopus, dll.) tetap berlaku
- PDF yang dibuka langsung: DOI dicari di dalam PDF lalu referensinya dibuat otomatis
- Jendela Referensi: ikon PDF untuk membuka PDF tiap referensi, tombol Folder PDF; menu Riset: pilih/ganti folder pustaka

## 0.5.0 — 2026-11-30

- Sitasi satu klik: artikel jurnal terdeteksi otomatis (tombol ❝ di address bar atau ⇧⌘C), data lengkap diambil dari DOI (doi.org/Crossref)
- Gaya APA 7, IEEE, BibTeX, dan RIS; saat disalin ke Word, huruf miring (nama jurnal, volume) ikut terbawa
- DOI juga dikenali dari teks berlabel "DOI" dan tautan doi.org, jadi bekerja di Scopus, Semantic Scholar, dan ResearchGate; situs yang memuat isi belakangan dibaca ulang otomatis
- Halaman tanpa DOI disitasi dari metadata halaman, atau sebagai halaman web
- Referensi per workspace (⇧⌘R): cari, salin daftar pustaka (APA urut abjad, IEEE bernomor), ekspor BibTeX/RIS untuk Zotero, Mendeley, dan LaTeX
- Menu Riset: Buat Sitasi, Referensi Workspace, pilihan gaya sitasi

## 0.4.0 — 2026-11-30

- Workspace per proyek: setiap workspace (mis. Disertasi, Manuskrip Jurnal, Mengajar, Pribadi) punya tab dan sesinya sendiri; login dan cookie tetap dipakai bersama
- Pemilih workspace di toolbar dan menu Workspace; pindah cepat dengan ⌃1…⌃9; Workspace Baru (⌃⌘N) dengan template, warna, dan ikon
- Workspace yang ditinggalkan menidurkan semua tabnya (hemat RAM) dan melanjutkannya saat dibuka lagi
- Klik kanan tab: Pindahkan ke Workspace, Tidurkan Tab, Tutup Tab
- Tab dari versi sebelumnya otomatis masuk ke workspace "Utama"

## 0.3.1 — 2026-11-30

- Riwayat Penjelajahan (⌘Y): dikelompokkan per hari, bisa dicari, dibuka, dan dihapus (satu jam terakhir, hari ini, atau semua); 12 situs terakhir di menu Riwayat
- Saran di address bar saat mengetik: tab yang terbuka, bookmark, dan riwayat (↑/↓ lalu Enter)
- Zoom per situs (⌘+ / ⌘− / ⌘0) yang diingat untuk tiap situs, dengan penanda persen di address bar
- Cetak halaman (⌘P)
- Tab hemat RAM: tab yang tidak dibuka selama 30 menit "ditidurkan" (bisa diatur atau dimatikan di menu PY-Surf); tab yang memutar media atau memakai kamera/mikrofon tidak ditidurkan
- Membuka PY-Surf lebih cepat: dari sesi sebelumnya, hanya tab aktif yang langsung dimuat
- Tanggap tekanan memori: saat RAM Mac menipis, semua tab latar langsung ditidurkan dan cache memori WebKit dibersihkan
- Menu View: jumlah tab aktif & tidur, dan "Tidurkan Semua Tab Latar" (⌥⌘S)
- Bekerja sama dengan PY-Sys: tombol "Bebaskan RAM" di PY-Sys ikut menidurkan tab latar PY-Surf

## 0.2.0 — 2026-11-30

- Restore sesi otomatis, termasuk setelah crash
- Download manager dengan atribut karantina (Gatekeeper)
- Pemblokir pelacak & iklan bawaan (bisa dimatikan di menu PY-Surf)
- Jendela private (⇧⌘N)
- Bookmark (⌘D) dan cari di halaman (⌘F)
- Halaman error dan peringatan sertifikat tidak valid
- Bisa dijadikan browser default macOS
- Upload file, dialog alert/confirm, izin kamera & mikrofon
- Menu klik kanan: Unduh File dari Link, Unduh Gambar, Buka Link di Tab Baru
- Pemberitahuan versi baru dari GitHub Releases (menu PY-Surf → Periksa Pembaruan…)
- Dua bahasa: Indonesia & English (menu PY-Surf → Bahasa / Language)
- Riwayat Unduhan (⌥⌘L): cari, buka, tampilkan di Finder, hapus dari riwayat

## 0.1.0 — Fase 0 (tidak dirilis publik)

- Kerangka browser WebKit: multi-tab, address bar, navigasi, shortcut
- Swift Package + build.sh (tanpa Xcode), build universal Intel & Apple Silicon
- CI GitHub Actions
