<p align="center"><img src="Support/logo.png" width="96" alt="Logo PY-Surf"></p>

<h1 align="center">Panduan PY-Surf</h1>

<p align="center">Browser untuk peneliti, dosen, dan mahasiswa di macOS<br>
Versi 1.0 · <a href="GUIDE.md">English version</a></p>

---

## Daftar Isi

1. [Apa itu PY-Surf dan apa manfaatnya](#1-apa-itu-py-surf-dan-apa-manfaatnya)
2. [Kebutuhan sistem](#2-kebutuhan-sistem)
3. [Memasang PY-Surf](#3-memasang-py-surf)
4. [Lima menit pertama](#4-lima-menit-pertama)
5. [Menjelajah sehari-hari](#5-menjelajah-sehari-hari)
6. [Workspace: satu ruang untuk tiap proyek](#6-workspace-satu-ruang-untuk-tiap-proyek)
7. [Sitasi satu klik](#7-sitasi-satu-klik)
8. [Daftar referensi](#8-daftar-referensi)
9. [Pustaka PDF](#9-pustaka-pdf)
10. [Lencana artikel: versi gratis, berbayar, retraksi](#10-lencana-artikel-versi-gratis-berbayar-retraksi)
11. [Akses lewat perpustakaan kampus](#11-akses-lewat-perpustakaan-kampus)
12. [Highlight, catatan, dan salin dengan sitasi](#12-highlight-catatan-dan-salin-dengan-sitasi)
13. [Cari di Workspace](#13-cari-di-workspace)
14. [Tema dan tampilan](#14-tema-dan-tampilan)
15. [Hemat RAM](#15-hemat-ram)
16. [Privasi: apa yang dikirim ke luar](#16-privasi-apa-yang-dikirim-ke-luar)
17. [Pindah dari aplikasi lain, cadangkan, dan pulihkan](#17-pindah-dari-aplikasi-lain-cadangkan-dan-pulihkan)
18. [Contoh alur kerja: menulis tinjauan pustaka](#18-contoh-alur-kerja-menulis-tinjauan-pustaka)
19. [Daftar pintasan keyboard](#19-daftar-pintasan-keyboard)
20. [Pertanyaan umum dan mengatasi masalah](#20-pertanyaan-umum-dan-mengatasi-masalah)
21. [Melapor masalah atau mengusulkan fitur](#21-melapor-masalah-atau-mengusulkan-fitur)

---

## 1. Apa itu PY-Surf dan apa manfaatnya

PY-Surf adalah browser web untuk Mac yang dirancang khusus untuk **pekerjaan riset**: mencari literatur, membaca artikel jurnal, mengumpulkan referensi, dan menulis naskah. Browser biasa hanya membuka halaman; PY-Surf juga membantu Anda **mengelola apa yang Anda baca**.

**Manfaat utama:**

| Pekerjaan | Tanpa PY-Surf | Dengan PY-Surf |
|---|---|---|
| Membuat sitasi | Salin judul, penulis, jurnal satu per satu, atau buka aplikasi lain | Satu klik tombol ❝ → APA 7 / IEEE siap tempel ke Word |
| Mengelola referensi | Daftar di Word atau aplikasi terpisah | Referensi otomatis terkumpul per proyek, bisa diekspor ke Zotero/Mendeley/LaTeX |
| Menyimpan PDF | Nama file acak (`1-s2.0-S0140…pdf`) di folder Downloads | Tersimpan rapi sebagai `Penulis Tahun - Judul.pdf` di folder proyek |
| Mencatat bacaan | Kertas, aplikasi catatan terpisah | Highlight langsung di halaman + catatan per artikel, bisa diekspor ke Markdown |
| Mengutip kalimat | Salin teks lalu ketik sitasinya manual | “Kutipan” (Penulis et al., 2023) tersalin sekaligus |
| Mencari versi gratis | Mencari manual di Google Scholar/ResearchGate | Lencana hijau **PDF Gratis** muncul otomatis bila ada versi legal |
| Menghindari artikel bermasalah | Jarang diperiksa | Lencana merah **Ditarik** untuk artikel yang sudah di-*retract* |
| Banyak proyek sekaligus | Puluhan tab bercampur | Workspace terpisah per proyek, tab yang tidak dipakai "tidur" |

**Untuk siapa?** Mahasiswa S1–S3 yang sedang menulis skripsi, tesis, atau disertasi; dosen dan peneliti yang menulis artikel jurnal; siapa pun yang sering membaca literatur ilmiah.

**Prinsip PY-Surf:**
- **Ringan:** dibangun di atas WebKit (mesin yang sama dengan Safari), bukan Chromium, sehingga hemat RAM dan baterai.
- **Privat:** pelacak dan iklan diblokir; semua data riset tersimpan di Mac Anda sendiri, tidak di server.
- **Gratis dan terbuka:** kode sumbernya terbuka di GitHub dan bisa diperiksa siapa saja.
- **Dua bahasa:** Indonesia dan English.

---

## 2. Kebutuhan sistem

- **macOS 14 Sonoma** atau lebih baru (termasuk macOS 15 Sequoia dan macOS 26).
- Mac **Apple Silicon** (M1, M2, M3, M4, …) maupun **Intel**. Satu aplikasi berjalan di keduanya.
- Sekitar 30 MB ruang disk.

Cara memeriksa versi macOS: menu Apple  → **Tentang Mac Ini**.

---

## 3. Memasang PY-Surf

### 3.1 Unduh

1. Buka **https://github.com/periyad1/PY-Surf/releases/latest**.
2. Di bagian **Assets**, klik file **`PY-Surf-x.y.z.dmg`** (x.y.z = nomor versi).
3. Buka file DMG yang sudah terunduh, lalu **seret ikon PY-Surf ke folder Applications**.
4. Keluarkan (eject) DMG-nya.

### 3.2 Membuka pertama kali (penting)

PY-Surf adalah aplikasi gratis yang **tidak didaftarkan ke Apple** (pendaftaran berbayar USD 99 per tahun). Karena itu, saat pertama kali dibuka, macOS akan menampilkan peringatan seperti *"PY-Surf tidak dapat dibuka karena Apple tidak dapat memeriksanya…"*. Ini **wajar** dan hanya perlu dilakukan **sekali**.

#### macOS 15 Sequoia dan yang lebih baru

1. Buka **PY-Surf** dari folder Applications. Peringatan muncul → klik **Selesai** / **Done** (jangan pilih "Pindahkan ke Sampah").
2. Buka menu Apple  → **Pengaturan Sistem** → **Privasi & Keamanan**.
3. Gulir ke bawah sampai bagian **Keamanan**. Di sana ada tulisan *"PY-Surf diblokir…"* → klik **Tetap Buka** / **Open Anyway**.
   > Tombol ini hanya muncul sekitar **satu jam** setelah Anda mencoba membuka aplikasi. Jika tidak ada, ulangi langkah 1.
4. Klik **Tetap Buka** sekali lagi, lalu masukkan **kata sandi Mac** Anda.
5. PY-Surf terbuka. Berikutnya cukup buka seperti aplikasi biasa.

#### macOS 14 Sonoma

1. Di Finder, buka folder **Applications**.
2. **Klik kanan** (atau Control-klik) ikon **PY-Surf** → pilih **Buka**.
3. Di jendela peringatan, klik **Buka** lagi.

#### Cara alternatif lewat Terminal (semua versi macOS)

Jika cara di atas tidak berhasil, buka aplikasi **Terminal** (Launchpad → Lainnya → Terminal), salin perintah berikut, tekan Enter:

```bash
xattr -dr com.apple.quarantine /Applications/PY-Surf.app
```

Setelah itu PY-Surf bisa dibuka seperti biasa.

> **Apakah aman?** Peringatan itu muncul karena PY-Surf tidak membayar pendaftaran Apple, bukan karena berbahaya. Seluruh kode PY-Surf terbuka di GitHub. Unduh **hanya** dari halaman Releases resmi di atas.

### 3.3 Pembaruan

PY-Surf memeriksa versi baru secara otomatis. Jika ada, muncul bar di bagian atas jendela → klik **Unduh pembaruan** → **Buka DMG** → seret PY-Surf ke Applications → pilih **Ganti**. Klik **Lihat perubahan** untuk membaca apa yang baru. Data Anda (workspace, referensi, catatan) **tidak hilang**.

Setelah pembaruan, macOS mungkin meminta persetujuan lagi; ulangi langkah 3.2.

Pemeriksaan manual: menu **PY-Surf → Periksa Pembaruan…**

### 3.4 Menjadikan browser default (opsional)

**PY-Surf → Pengaturan (⌘,) → Umum → Jadikan PY-Surf Browser Default…**, lalu konfirmasi di dialog macOS. Tautan dari Mail, Word, atau aplikasi lain akan terbuka di PY-Surf.

---

## 4. Lima menit pertama

Saat pertama kali dibuka, PY-Surf menampilkan **jendela sambutan** lima halaman. Di halaman terakhir, lakukan tiga pengaturan ini:

1. **Mesin pencari.** Pilih **Google Scholar** jika sebagian besar pencarian Anda untuk literatur, atau DuckDuckGo/Google/Bing untuk pencarian umum.
2. **Folder pustaka PDF.** Klik **Pilih…** dan buat/pilih folder, misalnya `Dokumen/PY-Surf`. Semua PDF jurnal akan disimpan di sini, rapi per proyek.
3. **Proxy perpustakaan (opsional).** Jika kampus Anda punya EZproxy, isi alamatnya (lihat [bagian 11](#11-akses-lewat-perpustakaan-kampus)).

Lalu buat workspace pertama: klik tombol workspace di kiri atas (bertuliskan **Utama**) → **Workspace Baru…** → pilih templat **Disertasi**, **Manuskrip Jurnal**, **Mengajar**, atau **Pribadi**.

Layar sambutan bisa dibuka lagi kapan saja: menu **Bantuan → Tampilkan Sambutan**.

---

## 5. Menjelajah sehari-hari

### Address bar

- Ketik **alamat** (`kompas.com`), **kata kunci** (`driver fatigue detection`), atau **DOI saja** (`10.1109/5.771073`). DOI langsung dibuka lewat doi.org.
- Saat mengetik, muncul **saran** dari tab yang terbuka, bookmark, dan riwayat, ditambah **saran pencarian online** dari mesin pencari pilihan Anda. Pilih dengan ↑/↓, buka dengan Enter. Saran online bisa dimatikan di **Pengaturan → Umum**, dan tidak pernah dipakai di jendela private.
- Ikon 🔒 berarti koneksi aman (HTTPS).
- **Tombol Salin (📄)**: menyalin alamat halaman, lalu ikonnya berubah jadi ✓ sebentar. **Tahan klik** untuk menyalin *judul + alamat*, *tautan Markdown*, atau *tautan DOI*. Pintasan: **⌃⌘C**.
- **Tombol Tempel (📋)**: isi clipboard langsung dibuka, baik alamat, kata kunci, maupun DOI. **Tahan klik → Tempel untuk Diedit** jika ingin mengubahnya dulu. Pintasan: **⌃⌘V**. Alamat yang terpotong jadi dua baris (biasa terjadi saat menyalin dari PDF) otomatis digabung.

### Tab

- **⌘T** tab baru, **⌘W** tutup tab, **⇧⌘T** buka lagi tab yang baru ditutup.
- **⌃Tab** / **⌃⇧Tab** pindah ke tab berikutnya/sebelumnya. **⌘1** … **⌘8** langsung ke tab ke-1 sampai ke-8, **⌘9** ke tab terakhir.
- **Seret** tab ke kiri atau kanan untuk mengubah urutannya. Tab tersemat hanya bisa diurutkan di antara tab tersemat.
- **Cari Tab (⇧⌘A)**: cari tab yang terbuka (juga referensi, catatan, dan bookmark) di satu kotak.
- Tab aktif ditandai dengan **warna workspace** dan judul tebal.
- Ikon 🌙 di tab artinya tab sedang **tidur** untuk menghemat RAM; dimuat lagi saat diklik.
- Klik kanan tab: tutup, tidurkan, atau pindahkan ke workspace lain.
- **Sematkan tab** (klik kanan tab → **Sematkan Tab**, atau menu **File → Sematkan Tab**) untuk situs yang selalu dipakai di workspace itu, misalnya Google Scholar, Overleaf, atau SIAKAD. Tab tersemat:
  - tampil ringkas (ikon dengan tanda 📌) di paling kiri baris tab;
  - **tidak bisa ditutup**, baik dengan ✕, ⌘W, maupun oleh situsnya sendiri;
  - **tetap tersimpan di workspace**, juga setelah PY-Surf ditutup dan dibuka lagi;
  - ikut pindah dengan status tersemat bila dipindahkan ke workspace lain;
  - tetap boleh "tidur" untuk menghemat RAM, lalu dimuat lagi saat diklik.

  Untuk menutupnya: klik kanan → **Lepas Sematan Tab**, lalu tutup seperti biasa.

### Halaman Tab Baru

Menampilkan nama workspace, **kotak pencarian** (ketik alamat, kata kunci, atau DOI lalu Enter), **bookmark** (bisa difilter per kategori), dan **situs yang terakhir dikunjungi**. Arahkan kursor ke sebuah situs lalu klik **✕** untuk menghapusnya dari daftar, atau klik **Hapus Semua**. Riwayat lengkap (⌘Y) tetap tersimpan; situs yang dihapus muncul lagi bila dikunjungi kembali.

### Lokasi unduhan

Secara bawaan, file langsung tersimpan di folder **Downloads**. Ubah di **Pengaturan (⌘,) → Umum → Lokasi unduhan**, atau langsung dari panel Unduhan (tombol ⬇︎ → **Simpan ke:**):

- **Simpan langsung ke folder Downloads** (bawaan).
- **Tanyakan lokasi setiap kali**: muncul dialog *Simpan Sebagai…* untuk memilih folder dan nama file sebelum unduhan dimulai. Klik **Batal** untuk membatalkan unduhan.
- **Simpan langsung ke folder pilihan**: pilih sekali folder mana pun (misalnya `Dokumen/Bahan Kuliah`), lalu semua unduhan masuk ke sana.

Untuk sesekali menyimpan di tempat lain tanpa mengubah pengaturan: klik kanan → **Unduh File Sebagai…** atau **Unduh Gambar Sebagai…**.

> PDF jurnal yang disimpan lewat **Simpan PDF ke Proyek** tetap masuk ke folder pustaka PDF (bagian 9), bukan ke lokasi unduhan.

### Mode Baca

**Manfaat:** membaca artikel panjang dengan nyaman, tanpa iklan, menu, dan pop-up.

- Klik **📄** di address bar, atau tekan **⌥⌘R** (menu **View → Mode Baca**).
- Atur **ukuran huruf** (A− / A+), jenis huruf **Serif/Sans**, dan tema **Terang, Sepia, atau Gelap**. Pilihan Anda diingat.
- Mengklik tautan di dalam Mode Baca membuka tautan itu di tab.
- **Simpan sebagai PDF** (tombol ⬇︎📄 di bilah Mode Baca, atau **⇧⌘S** selagi Mode Baca terbuka): PDF bersih berisi teks artikel saja, tema terang, dengan ukuran dan jenis huruf pilihan Anda.
- **Tutup** atau tekan **esc** untuk kembali ke halaman aslinya.
- Tidak semua halaman cocok, misalnya beranda situs atau halaman login. Bila tidak bisa, muncul pemberitahuan singkat.
- Highlight dan sitasi tetap dibuat dari halaman aslinya.

### Kualitas jurnal (Q1–Q4, SINTA, discontinued)

**Manfaat:** langsung tahu mutu jurnal sebuah artikel, saat memilih rujukan maupun jurnal tujuan publikasi.

- Di halaman artikel ber-DOI muncul lencana di address bar: **Q1/Q2/Q3/Q4** (kuartil Scopus/SJR, hijau → oranye) dan **Scopus ✕** merah bila jurnalnya ada di daftar yang dikeluarkan dari Scopus (*discontinued*).
- Klik lencananya untuk rincian: penerbit, ISSN, SJR, status **DOAJ**, h-index, rata-rata sitasi 2 tahun, serta tombol **Cek di SINTA**, **SCImago**, dan **Scopus**.
- **Sekali atur (Pengaturan → Riset → Kualitas jurnal):**
  - **Kuartil SJR:** buka scimagojr.com → *Journal Rankings* → **Download data** (gratis), lalu **Impor File SCImago…**.
  - **Discontinued Scopus:** unduh daftar *Discontinued titles* dari situs Scopus (Elsevier), buka di Excel/Numbers, **simpan sebagai CSV**, lalu **Impor Daftar (CSV)…**.
  - Perbarui setahun sekali.
- Peringkat **SINTA** tidak punya data terbuka, jadi dicek langsung di situs SINTA lewat tombol **Cek di SINTA** (dicari dengan ISSN).

### Anotasi PDF

**Manfaat:** membaca dan menandai PDF jurnal tanpa aplikasi lain, dan catatannya tetap tersimpan di PDF.

- Di tab PDF, klik **✎** di address bar atau tekan **⇧⌘E**. Dari **Referensi**: klik kanan → **Anotasi PDF…** (untuk PDF yang sudah disimpan ke proyek).
- Blok teks, lalu pilih **sorotan kuning/hijau/biru** atau **garis bawah**. **Catatan** menambah catatan tempel; **penghapus** membuang anotasi pada teks terpilih.
- **Salin Sorotan** menyalin semua sorotan dan catatan sebagai daftar Markdown lengkap dengan nomor halaman dan judul/DOI, siap ditempel ke Catatan, Word, atau Notion.
- **Simpan (⌘S):** PDF dari pustaka proyek ditimpa dengan versi beranotasi; PDF dari web disimpan ke lokasi pilihan Anda. Anotasi tersimpan di dalam file PDF, jadi terlihat juga di Preview, Adobe Reader, dan Zotero.

### Antrean baca

**Manfaat:** mengelola puluhan paper untuk tinjauan pustaka atau disertasi.

- Di jendela **Referensi**, klik ikon status di kiri setiap referensi: **Akan dibaca → Sedang dibaca → Sudah dibaca → Dikutip**.
- **Tulis Ringkasan…** (di menu yang sama) menyimpan ringkasan singkat yang tampil di bawah sitasinya dan ikut dicari.
- Saring daftar dengan pilihan status di toolbar (lengkap dengan jumlahnya).

### Peringatan paper baru

**Manfaat:** tidak ketinggalan publikasi terbaru di topik atau dari penulis yang Anda ikuti.

- **Riset → Peringatan Paper Baru…** (**⇧⌘K**). Pilih **Topik** (kata kunci, dicari di judul & abstrak) atau **Penulis**, lalu **Tambah**.
- PY-Surf memeriksa saat dibuka dan seminggu sekali, lalu memberi **notifikasi** bila ada paper baru (izinkan notifikasi saat diminta). Angka biru menandai paper yang belum dilihat.
- Klik sebuah peringatan untuk melihat paper 45 hari terakhir; **Buka** membukanya di tab. Klik kanan untuk memeriksa sekarang atau menghapus.

### Jejak Sitasi

**Manfaat:** menelusuri literatur dengan cepat (*snowballing*) untuk tinjauan pustaka.

- Di halaman artikel yang punya DOI, klik **⛬** (Jejak Sitasi) di address bar atau tekan **⇧⌘J** (menu **Riset → Jejak Sitasi…**).
- **Dikutip oleh:** paper yang mengutip artikel ini, diurutkan dari yang paling banyak dikutip (penelusuran *ke depan*).
- **Daftar pustaka:** paper yang dikutip artikel ini (penelusuran *ke belakang*).
- Tiap baris: **Buka** (di tab baru), **+ Referensi** (langsung masuk ke Referensi workspace aktif, lengkap dari doi.org), dan **⑂** untuk menelusuri jejak paper itu. Tombol **←** kembali ke jejak sebelumnya.
- Saring hasil dengan kata pada judul, penulis, atau jurnal; **Muat lagi** untuk 25 paper berikutnya.
- Data dari **OpenAlex** (gratis dan terbuka); hanya nomor DOI yang dikirim. Paper yang sangat baru atau tanpa DOI bisa belum tersedia.

### Split View

**Manfaat:** membaca paper sambil menulis di Google Docs atau Overleaf, atau membandingkan dua artikel, dalam satu jendela.

- Tekan **⇧⌘D** (menu **Navigasi → Split View**): tab yang terakhir Anda buka tampil di sebelah kanan. Atau klik kanan sebuah tab → **Buka di Sebelah Kanan**.
- Seret garis tengah untuk mengatur lebar kiri/kanan.
- Address bar mengendalikan tab **kiri**. Klik **⇄** di kepala tab kanan untuk menukar posisi; **✕** menutup split view (tabnya tetap ada).
- Tab di kanan tidak ditidurkan selama tampil. Panel AI tetap bisa dibuka di sampingnya.

### Kata sandi tersimpan

**Manfaat:** tidak perlu mengetik ulang akun SINTA, SSO kampus, portal jurnal, atau email setiap kali login.

- **Menyimpan:** setelah Anda login di sebuah situs, muncul pertanyaan **Simpan kata sandi untuk …?** di atas halaman. Nama penggunanya bisa diperbaiki sebelum diklik **Simpan**. Pilih **Jangan untuk situs ini** bila tidak ingin ditanya lagi di situs itu. Login dua langkah (mis. Google: email dulu, lalu kata sandi) juga dikenali.
- **Mengisi:** cukup **klik kotak email atau kata sandi** di halaman login, sentuh **Touch ID**, dan form langsung terisi (bila ada beberapa akun, pilih salah satu). Bisa juga lewat tombol **🔑** di address bar atau **⌥⌘A** (menu **Edit → Isi Kata Sandi**). Setelah Touch ID, Mac tidak bertanya lagi selama 5 menit.
- **Kapan diisi** bisa diubah di **Pengaturan → Kata Sandi → Isi otomatis**: saat kotak login diklik (disarankan), hanya lewat tombol 🔑, atau langsung saat halaman login terbuka (kurang aman).
- **Mengelola:** **Pengaturan → Kata Sandi** (atau **Edit → Kata Sandi…**): cari, lihat (👁, dengan Touch ID), salin (clipboard dibersihkan otomatis setelah 60 detik), atau hapus.
- **Pindah dari Google / Chrome / Passwords Mac:** ekspor kata sandi ke file CSV (Google: passwords.google.com → Pengaturan → Ekspor sandi; Chrome: Pengaturan → Isi otomatis → Pengelola Sandi → Ekspor; app Passwords Mac: File → Ekspor), lalu di PY-Surf klik **Impor CSV…**. Setelah selesai, PY-Surf menawarkan memindahkan file CSV ke Tong Sampah, karena isinya tidak terenkripsi.
- **Keluar dari PY-Surf kapan saja:** **Ekspor CSV…** menghasilkan file yang bisa diimpor ke app Passwords Mac, Google, Chrome, atau Firefox.

**Keamanan:** kata sandi disimpan terenkripsi di **Keychain Mac** Anda, tidak dikirim ke mana pun, dan tidak ikut file cadangan PY-Surf. Situs tidak bisa membaca kata sandi tersimpan. Form hanya diisi setelah klik Anda sendiri (klik palsu dari situs diabaikan), hanya di kotak yang terlihat, hanya di situs yang alamatnya cocok, dan iframe dari situs lain (mis. iklan) tidak pernah diisi. Di jendela private, PY-Surf tidak menawarkan menyimpan kata sandi.

**Keterbatasan:** kata sandi ini tidak disinkronkan ke iPhone/iPad, dan login dengan *passkey* belum didukung (keduanya memerlukan izin khusus dari Apple untuk aplikasi berbayar). Bila Mac diganti, pindahkan dengan Ekspor CSV → Impor CSV.

### Panel AI

**Manfaat:** bertanya ke AI tentang artikel yang sedang dibaca tanpa berpindah aplikasi atau tab.

- Klik **✨ Panel AI** di toolbar atau tekan **⌥⌘I**. Panel muncul di kanan halaman. Lebarnya bisa diubah dengan menyeret garis di sisi kirinya.
- Pilih AI-nya di atas panel: **Gemini, ChatGPT, Claude, Perplexity, Copilot, atau NotebookLM**. Login sekali dengan akun Anda sendiri; langganan yang sudah ada (mis. Gemini Pro, ChatGPT Plus, Claude Pro) tetap berlaku. Tidak perlu kunci API dan tidak ada biaya dari PY-Surf.
- **Kirim ke AI:** pilih perintah siap pakai, yaitu *Ringkas artikel ini, Jelaskan metodenya, Kelemahan & keterbatasan, Poin untuk tinjauan pustaka, Jelaskan istilah penting, Terjemahkan,* atau *Kirim teksnya saja*. PY-Surf mengambil teks artikel (atau hanya teks yang Anda blok), menambahkan judul, alamat, dan DOI, lalu menempelkannya di kotak chat. Periksa, lalu tekan **Enter**. Pintasan untuk *Ringkas*: **⇧⌥⌘I**. Bila teks belum masuk, klik kotak chat dan tekan **⌘V**.
- Teks yang sangat panjang dipotong di ±30.000 karakter. Untuk PDF, blok teksnya lalu salin, atau unggah PDF-nya langsung ke AI.
- Tautan dari jawaban AI dibuka di tab baru. **↗** membuka percakapan di tab.
- **Hemat RAM:** halaman AI baru dimuat saat panel pertama kali dibuka, dan dilepas dari memori bila panel tertutup lebih dari 10 menit.
- Panel AI tidak tersedia di jendela private.

**Privasi:** teks halaman hanya dikirim ke AI pilihan Anda saat Anda menekan **Kirim ke AI**, dan mengikuti kebijakan privasi penyedia AI tersebut. Jangan kirim data rahasia atau data penelitian yang belum boleh dibagikan.

### Sinkron dari Google Chrome

**Manfaat:** yang Anda buka dan cari di Chrome ikut muncul di PY-Surf, cocok bila Anda masih memakai Chrome berdampingan dengan PY-Surf.

- Buka **Pengaturan → Data → Sinkron dari Google Chrome**, klik **Hubungkan Chrome…**, lalu klik **Izinkan** (folder Chrome sudah dipilihkan). Cukup sekali.
- Setelah itu, otomatis tiap ±30 detik:
  - **Riwayat** Chrome masuk ke Riwayat PY-Surf (⌘Y) dan saran address bar. Sinkron pertama mengambil 90 hari terakhir.
  - **Kata kunci yang dicari** di Chrome muncul sebagai saran saat Anda mengetik di address bar PY-Surf.
  - **Bookmark baru** dari Chrome masuk dengan kategori **Chrome** atau **Chrome – nama folder** (bisa dimatikan). Bookmark yang Anda hapus di PY-Surf tidak muncul lagi.
- Punya beberapa profil Chrome? Pilih profilnya di pengaturan yang sama.
- **Ambil Tab dari Chrome** (menu **Navigasi**, atau tombol di pengaturan yang sama): semua tab yang sedang terbuka di Chrome ditambahkan ke PY-Surf sebagai tab "tidur", baru dimuat saat dibuka sehingga tidak langsung memakan RAM. Pertama kali, macOS meminta izin agar PY-Surf boleh mengakses Chrome (**Pengaturan Sistem → Privasi & Keamanan → Otomasi**).
- **Hapus Riwayat dari Chrome** membuang semua riwayat dan pencarian yang diambil dari Chrome, tanpa menyentuh riwayat PY-Surf sendiri.

**Batasan:** satu arah (Chrome → PY-Surf) dan hanya Chrome di Mac yang sama. Chrome di HP/Mac lain dan akun Google tidak bisa disinkron, karena Chrome Sync milik Google tertutup untuk browser lain. Kata sandi Chrome tidak dibaca; pindahkan lewat **Ekspor CSV → Impor CSV** (lihat *Kata sandi tersimpan*). PY-Surf tidak pernah mengubah data Chrome.

### Bookmark dan kategori

**Manfaat:** bookmark tidak menumpuk dalam satu daftar panjang. Kelompokkan, misalnya: *Jurnal*, *Basis Data* (Scopus, SINTA, Garuda), *Kampus* (SIAKAD, perpustakaan), *Alat Menulis* (Overleaf, Grammarly).

- **Tambah:** klik **☆** di address bar. Bookmark langsung tersimpan, lalu muncul kotak kecil untuk mengubah **judul** dan memilih **kategori**. Ada juga tombol **Kategori Baru…**. Klik **★** lagi untuk mengubah kategori atau menghapus bookmark.
- **⌘D** menambah bookmark ke kategori yang terakhir dipakai, atau menghapusnya bila sudah ada.
- **Kelola Bookmark (⌥⌘B):** menu **Bookmark → Kelola Bookmark & Kategori…**
  - Kolom kiri: **Semua Bookmark**, **Tanpa Kategori**, dan daftar kategori beserta jumlah isinya.
  - **Kategori Baru** (tombol + di bawah). Klik kanan sebuah kategori untuk **Ganti Nama**, **Naikkan/Turunkan**, **Buka Semua di Tab Baru**, atau **Hapus Kategori**. Bookmark di kategori yang dihapus pindah ke *Tanpa Kategori*, tidak ikut terhapus.
  - **Seret** bookmark ke kategori di kiri untuk memindahkannya, atau klik kanan → **Pindahkan ke**.
  - Klik dua kali untuk membuka; klik kanan → **Ubah…** untuk mengganti judul.
  - Kotak cari di kanan atas mencari judul, alamat, dan nama kategori.
- **Menu Bookmark** menampilkan satu submenu per kategori, lengkap dengan **Buka Semua di Tab Baru**.
- **Halaman Tab Baru:** pilih kategori pada deretan tombol di atas bookmark.
- **Impor** dari Safari/Chrome/Firefox (lihat bagian 17): folder bookmark di browser lama otomatis menjadi kategori.

### Fitur lain

| Fitur | Cara |
|---|---|
| Bookmark | ☆ di address bar (pilih kategori) atau **⌘D**; kelola di **⌥⌘B** |
| Riwayat | **⌘Y** (bisa dicari dan dihapus) |
| Unduhan | Tombol ⬇︎ di toolbar; riwayat unduhan **⌥⌘L**; lokasi simpan bisa diatur (lihat di bawah) |
| Cari di halaman | **⌘F**, lalu **⌘G** / **⇧⌘G** |
| Zoom (diingat per situs) | **⌘+**, **⌘−**, **⌘0** |
| Simpan halaman sebagai PDF (satu halaman panjang, tanpa terpotong) | **⇧⌘S** atau **File → Simpan Halaman sebagai PDF…** |
| Simpan halaman sebagai arsip web (bisa dibuka lagi tanpa internet) | **File → Simpan Halaman sebagai Arsip Web…** |
| Cetak | **⌘P** |
| Alat pengembang (Periksa Elemen) | Nyalakan di **Pengaturan → Umum** |
| Jendela private (tidak menyimpan riwayat) | **⇧⌘N** |
| Klik kanan gambar/link | Unduh gambar, unduh file, buka di tab baru |

---

## 6. Workspace: satu ruang untuk tiap proyek

**Manfaat:** tab, referensi, catatan, dan folder PDF untuk proyek disertasi tidak bercampur dengan bahan mengajar atau urusan pribadi. Pindah proyek cukup satu klik, tanpa menutup puluhan tab.

- **Pindah workspace:** tombol di kiri atas, atau **⌃1** … **⌃9**.
- **Buat baru:** **⌃⌘N** atau tombol workspace → **Workspace Baru…**. Pilih nama, warna, dan ikon.
- **Ubah/hapus:** tombol workspace → **Ubah Workspace Ini…**
- **Pindahkan tab:** klik kanan tab → **Pindahkan ke Workspace**, atau menu **Workspace**.
- Workspace yang ditinggalkan **mengingat tabnya**, tetapi tabnya ditidurkan sehingga tidak memakan RAM.
- Login situs (cookie) dipakai bersama di semua workspace, jadi cukup login sekali.

---

## 7. Sitasi satu klik

**Manfaat:** tidak perlu lagi mengetik daftar pustaka secara manual. Data diambil dari DOI, sehingga lengkap dan akurat.

1. Buka halaman artikel jurnal (IEEE Xplore, ScienceDirect, SpringerLink, MDPI, Scopus, Wiley, Taylor & Francis, Garuda, SINTA, dll.).
2. Tombol **❝** muncul di address bar. Klik tombol itu, atau tekan **⇧⌘C**.
3. Pilih gaya: **APA 7**, **IEEE**, **Harvard**, **Chicago** (author-date), **Vancouver**, **MLA 9**, **BibTeX**, atau **RIS**.
4. Klik **Salin**, lalu tempel ke Word atau Google Docs. **Huruf miring** (nama jurnal, volume) ikut terbawa.
5. Klik **Tambah ke Referensi** untuk menyimpannya di daftar referensi workspace.

**Catatan:**
- Halaman tanpa DOI tetap bisa disitasi dari data halamannya, atau sebagai halaman web.
- Situs yang memuat isi belakangan (misalnya Scopus) dibaca ulang otomatis setelah beberapa detik.
- Gaya bawaan bisa diubah di **Pengaturan → Riset → Gaya sitasi**.

---

## 8. Daftar referensi

Buka dengan **⇧⌘R** (menu **Riset → Referensi Workspace…**).

- **Cari** berdasarkan judul, penulis, jurnal, atau DOI.
- **Salin Daftar Pustaka:** semua referensi sekaligus. APA diurutkan abjad, IEEE diberi nomor.
- **Ekspor BibTeX/RIS:** untuk Zotero, Mendeley, EndNote, atau LaTeX/Overleaf.
- Tiap baris memiliki tombol:
  - 📄 **Salin sitasi**
  - ↗ **Buka artikel**
  - 📕 **Buka PDF** (jika tersimpan)
  - 🔓 **Buka versi gratis** (jika ada)
  - ⚠️ **Peringatan** jika artikel ditarik/dikoreksi
- Klik kanan baris: salin dalam gaya lain, tampilkan PDF di Finder, hapus.
- Pilih workspace lain di toolbar untuk melihat referensinya.

---

## 9. Pustaka PDF

**Manfaat:** tidak ada lagi PDF bernama acak yang tercecer di folder Downloads.

1. Pilih folder pustaka sekali saja: **Pengaturan → Riset → Pustaka PDF**, atau menu **Riset**.
2. Di halaman artikel, klik **❝** → **Simpan PDF ke Proyek**. Bisa juga saat PDF sedang terbuka di tab.
3. PDF diunduh **lewat tab itu sendiri**, jadi login institusi tetap berlaku. Hasilnya tersimpan sebagai `Folder Pustaka/Nama Workspace/Penulis Tahun - Judul.pdf`.
4. PDF otomatis terhubung ke referensinya. Bila PDF dibuka langsung, DOI-nya dicari di dalam PDF.

Buka folder PDF workspace dari jendela Referensi (tombol **Folder PDF**) atau menu **Riset**.

> File PDF disimpan sebagai file biasa di folder Anda, sehingga bisa dibuka di Preview, dianotasi, atau disinkronkan dengan iCloud Drive/Google Drive.

---

## 10. Lencana artikel: versi gratis, berbayar, retraksi

Di halaman artikel ber-DOI, PY-Surf menampilkan lencana di address bar:

| Lencana | Arti | Yang bisa dilakukan |
|---|---|---|
| 🟢 **PDF Gratis** / **Versi Gratis** | Ada versi *Open Access* yang legal (repositori kampus, arXiv, PubMed Central, situs penerbit) | Klik untuk membukanya di tab baru. Arahkan kursor untuk melihat sumber dan jenis versinya (versi terbit, naskah diterima, preprint). |
| ⚫ **Berbayar** | Artikel tertutup; perlu langganan atau login institusi, dan versi gratisnya tidak ditemukan | Klik → **Buka lewat Perpustakaan** (jika proxy diatur) atau **Cari di Google Scholar** (kadang ada salinan dari penulis) |
| 🔴 **Ditarik** / **Diragukan** | Artikel sudah **ditarik** (*retracted*) atau mendapat *expression of concern* | Klik untuk rincian dan tautan pemberitahuan resmi. **Pertimbangkan ulang sebelum mengutip.** |
| 🟠 **Dikoreksi** | Artikel memiliki erratum/koreksi | Klik untuk melihat koreksinya; pastikan data yang Anda kutip sudah versi terkoreksi |
| *(tidak ada lencana)* | Halaman bukan artikel ber-DOI, pemeriksaan dimatikan, atau sedang offline | — |

**Mengapa penting?** Mengutip artikel yang sudah ditarik dapat menjadi catatan serius dari penguji atau reviewer. Jendela Referensi juga memeriksa **seluruh daftar referensi** Anda secara otomatis.

Sumber data: **OpenAlex** (versi gratis, status retraksi) dan **Crossref** (termasuk basis data **Retraction Watch**). Hasil disimpan 7 hari. Pemeriksaan bisa dimatikan di **Pengaturan → Riset**.

> Lencana abu-abu tetap muncul walaupun Anda sudah bisa membaca teks lengkap karena login kampus. Artinya artikel itu berbayar, bukan Anda tidak punya akses.

---

## 11. Akses lewat perpustakaan kampus

Banyak kampus menyediakan **EZproxy**: artikel berbayar bisa dibuka gratis dengan login akun kampus, dari mana saja.

**Mengatur (sekali saja):**
1. Tanyakan alamat proxy ke perpustakaan kampus Anda, atau cari di situs perpustakaan. Biasanya bentuknya seperti
   `https://ezproxy.namakampus.ac.id/login?url=`
2. Buka **Pengaturan (⌘,) → Riset → Proxy perpustakaan kampus**, tempel alamatnya, lalu klik **Simpan**. Status **Aktif ✓** akan muncul.
   - Jika hanya mengetik nama servernya (`ezproxy.namakampus.ac.id`), PY-Surf otomatis menambahkan `/login?url=`.
   - Untuk format proxy lain, tulis `{url}` di tempat alamat artikel seharusnya berada.

**Memakai:**
- Klik lencana **Berbayar** → **Buka lewat Perpustakaan**, atau
- Menu **Riset → Buka Lewat Perpustakaan Kampus** (**⌥⌘P**) dari halaman mana pun.

Halaman login kampus akan muncul. Setelah login, artikel terbuka dengan akses institusi.

---

## 12. Highlight, catatan, dan salin dengan sitasi

### Highlight

1. Pilih (blok) teks di halaman.
2. Klik kanan → **Highlight** → pilih **Kuning, Hijau, Biru, atau Merah Muda**. Bisa juga **⇧⌘H** untuk kuning.
3. Highlight tersimpan dan **muncul lagi** setiap kali halaman dibuka.

Tips: pakai warna sebagai kode, misalnya kuning untuk temuan, hijau untuk metode, biru untuk definisi, dan merah muda untuk hal yang perlu dikritisi.

### Panel Catatan

Buka dengan **⌥⌘N** atau tombol 📝 di toolbar. Panel di sisi kanan berisi:
- **Catatan bebas** untuk halaman ini (tersimpan otomatis).
- **Daftar highlight**: klik untuk melompat ke teksnya; klik kanan untuk menyalin, menyalin dengan sitasi, atau menghapus.

### Ekspor catatan ke Markdown

Menu **Riset → Ekspor Catatan Workspace (Markdown)…** menghasilkan satu file `.md` berisi, untuk setiap halaman: judul, tautan, **sitasi APA**, semua highlight sebagai kutipan, dan catatan Anda. File ini bisa dibuka di **Obsidian**, **Typora**, **VS Code**, atau ditempel ke **Word**.

### Salin dengan Sitasi

**Manfaat:** mengutip kalimat dari artikel ke naskah tanpa mengetik sitasinya.

1. Pilih teks di halaman.
2. Klik kanan → **Salin dengan Sitasi (APA)**, lalu pilih:
   - **Kutipan + Sitasi dalam Teks** → `“…teks…” (Smith et al., 2023)`
   - **Kutipan + Daftar Pustaka** → kutipan di atas plus entri daftar pustaka APA lengkap
3. Tempel ke naskah.

Pintasan: **⌥⇧⌘C**. Bisa juga dari klik kanan highlight di panel Catatan.

> Nomor halaman belum otomatis. Tambahkan sendiri jika diperlukan, misalnya `(Smith et al., 2023, p. 5)`.

---

## 13. Cari di Workspace

Tekan **⇧⌘F** (atau tombol 🔍 di toolbar). Satu kotak pencarian untuk:
**tab** yang terbuka, **referensi**, **isi catatan**, **teks highlight**, **bookmark**, dan **riwayat**.

- Pilih cakupan: **workspace ini** atau **Semua Workspace**.
- Pilih hasil dengan ↑/↓, buka dengan **Enter**:
  - tab langsung dipilih;
  - referensi membuka PDF tersimpan atau DOI-nya;
  - highlight membuka halamannya dan **melompat ke teks yang di-highlight**.

Contoh: Anda ingat pernah meng-highlight kalimat tentang "PERCLOS" tetapi lupa di artikel mana. Ketik `perclos` dan hasilnya langsung muncul.

---

## 14. Tema dan tampilan

**Pengaturan → Tampilan** atau menu **View → Tema**:
- **Mode:** Ikuti Sistem, Terang, atau Gelap.
- **Latar:** Polos, Laut, Senja, Hutan, Malam, atau **gambar sendiri** (pilih foto apa saja; ukuran lebar seperti 2560×1440 paling bagus).

Latar tampil di belakang baris tab dan di halaman Tab Baru. Bahasa diubah di **Pengaturan → Umum** atau menu **PY-Surf → Bahasa / Language**.

---

## 15. Hemat RAM

PY-Surf dirancang agar tetap ringan walaupun puluhan tab terbuka:

- **Indikator RAM di toolbar:** label **"RAM 1,2 GB"** menunjukkan total RAM PY-Surf, yaitu aplikasinya ditambah semua proses tab. Titik hijau berarti di bawah 1,5 GB, kuning 1,5–3 GB, merah di atas 3 GB. Klik untuk melihat RAM per tab (dari yang paling besar), menidurkan satu tab (🌙), atau **Tidurkan tab latar** sekaligus. Angkanya bisa lebih besar dari baris "PY-Surf" di Activity Monitor, karena di sana proses tab tercatat terpisah ("PY-Surf Web Content"). Rinciannya: aplikasi, tab/halaman, GPU, utilitas & jaringan, dan CPU. **Catatan:** macOS tidak mengizinkan PY-Surf mengukur RAM proses tabnya sendiri (aturan sandbox Apple), jadi angka tab, GPU, dan jaringan dikirim oleh **[PY-Sys](https://github.com/periyad1/PY-Sys) 1.7.7+** bila sedang berjalan. Tanpa PY-Sys, yang terukur hanya RAM aplikasi, ditandai **+** (angka sebenarnya lebih besar). Indikator bisa disembunyikan di **Pengaturan → Privasi & RAM**.

- **Tab tidur:** tab yang tidak dibuka selama 30 menit (bisa diubah di **Pengaturan → Privasi & RAM**) dikosongkan dari memori, lalu dimuat lagi saat diklik. Posisi back/forward tetap ada.
- **Workspace yang ditinggalkan:** semua tabnya ditidurkan.
- **Saat RAM Mac menipis:** semua tab latar langsung ditidurkan.
- **Tidurkan semua tab latar sekarang:** **⌥⌘S**.
- **Saat aplikasi dibuka:** hanya tab yang aktif yang dimuat; tab lainnya dimuat saat dibuka.
- **Terhubung dengan [PY-Sys](https://github.com/periyad1/PY-Sys):** tombol **Bebaskan RAM** di PY-Sys juga menidurkan tab latar PY-Surf.

---

## 16. Privasi: apa yang dikirim ke luar

| Data | Disimpan di | Dikirim ke |
|---|---|---|
| Riwayat, bookmark, tab, workspace | Mac Anda | Tidak ke mana pun |
| Referensi, catatan, highlight | Mac Anda | Tidak ke mana pun |
| PDF | Folder pilihan Anda | Tidak ke mana pun |
| Nomor DOI (saat membuat sitasi) | — | doi.org / Crossref |
| Nomor DOI (cek versi gratis & retraksi) | Cache 7 hari di Mac Anda | OpenAlex dan Crossref. **Bisa dimatikan** |
| Kata kunci yang diketik di address bar (saran pencarian) | — | Mesin pencari pilihan Anda. **Bisa dimatikan**; tidak pernah di jendela private, untuk alamat, atau untuk DOI |
| Kata sandi tersimpan | Keychain Mac Anda (terenkripsi) | Tidak ke mana pun |
| Jejak Sitasi, kualitas jurnal | — | OpenAlex (hanya nomor DOI / ID jurnal) |
| Data kuartil SJR & daftar discontinued | Mac Anda (file yang Anda impor) | Tidak ke mana pun |
| Peringatan paper baru | Mac Anda | OpenAlex (hanya kata kunci / nama penulis) |
| Cadangan otomatis | Folder pilihan Anda (mis. iCloud Drive) | Hanya ke layanan folder itu |
| Riwayat, pencarian, dan bookmark yang diambil dari Chrome | Mac Anda (dibaca dari profil Chrome) | Tidak ke mana pun |
| Teks halaman yang Anda kirim lewat **Kirim ke AI** | — | AI pilihan Anda di panel AI, hanya saat Anda menekan Kirim |
| Pemeriksaan pembaruan | — | GitHub (hanya nomor versi terbaru) |

- **Pemblokir pelacak & iklan** aktif secara bawaan.
- **Jendela private (⇧⌘N):** tidak menyimpan riwayat, cookie, highlight, atau catatan, dan tidak mengirim DOI ke mana pun. Semua dihapus saat jendela ditutup.
- PY-Surf tidak memiliki akun, tidak memiliki server, dan tidak mengumpulkan statistik penggunaan.

---

## 17. Pindah dari aplikasi lain, cadangkan, dan pulihkan

Semua ada di **Pengaturan (⌘,) → Data**.

### Impor bookmark

Ekspor dulu bookmark dari browser lama ke file HTML:
- **Safari:** menu **File → Ekspor → Bookmark…**
- **Chrome / Edge / Brave:** buka Pengelola Bookmark (**⌥⌘B**) → menu **⋮** → **Ekspor bookmark**
- **Firefox:** **⇧⌘O** (Pustaka) → **Impor dan Cadangkan** → **Ekspor Bookmark ke HTML…**

Lalu di PY-Surf: **Impor File HTML…** → pilih file tersebut. Bookmark yang sudah ada tidak digandakan, dan **folder bookmark di browser lama menjadi kategori** (folder bawaan seperti *Bookmarks Bar* atau *Favorit* diabaikan).

### Impor referensi dari Zotero, Mendeley, dan lainnya

Ekspor dulu ke **BibTeX (.bib)** atau **RIS (.ris)**:
- **Zotero:** klik kanan koleksi → **Ekspor Koleksi…** → format **BibTeX** atau **RIS**
- **Mendeley Reference Manager:** pilih referensi (⌘A untuk semua) → tombol **Export** di panel kanan → **BibTeX** atau **RIS**. Gunakan aplikasi desktop Mendeley untuk mengekspor seluruh pustaka sekaligus; versi web hanya bisa mengekspor referensi atau koleksi yang dipilih. PDF tidak ikut terekspor; simpan ulang lewat **Simpan PDF ke Proyek**.
- **EndNote:** **File → Export** → gaya keluaran **RefMan (RIS)**
- **Scopus / Web of Science:** pilih artikel → **Export** → RIS atau BibTeX
- **Google Scholar:** klik **❞ Kutip** di bawah hasil → **BibTeX** atau **RefMan**, lalu simpan halamannya sebagai file

Lalu di PY-Surf: **Impor BibTeX/RIS…** Referensi masuk ke **workspace yang sedang aktif**.

**Kembali ke Mendeley (atau Zotero/EndNote):** jendela Referensi (⇧⌘R) → ekspor **BibTeX** atau **RIS** → di Mendeley klik **+Add references → Import**. Belum ada sinkronisasi otomatis, dan plugin Mendeley Cite di Word hanya membaca pustaka Mendeley; jadi bila menulis dengan Mendeley Cite, ekspor dulu referensi dari PY-Surf ke Mendeley.

 Bisa memilih beberapa file sekaligus. Referensi dengan DOI yang sama diperbarui, tidak digandakan.

### Cadangkan dan pulihkan

- **Cadangkan…** menyimpan semua workspace, tab, referensi, catatan, highlight, bookmark, riwayat, dan pengaturan utama ke satu file `.pysurf-backup`. Simpan di flashdisk atau cloud.
- **Pulihkan…** memilih file cadangan. PY-Surf menutup diri; **buka lagi**, dan data yang dipulihkan langsung terpakai. *Data yang ada saat ini akan diganti.*
- **Cadangan otomatis:** **Pilih Folder…** (mis. di iCloud Drive atau Google Drive), dan PY-Surf mencadangkan sendiri sehari sekali, menyimpan 7 cadangan terbaru. Untuk pindah ke Mac lain, pasang PY-Surf di sana lalu **Pulihkan…** dari cadangan terbaru di folder itu. Kata sandi tidak ikut (tetap di Keychain; pindahkan lewat Ekspor/Impor CSV).

### Kirim masukan

**Bantuan → Kirim Masukan atau Laporkan Masalah…** membuka formulir GitHub yang sudah berisi versi PY-Surf dan macOS Anda. Tulis masalah atau usulannya, lalu kirim (perlu akun GitHub gratis). Tidak ada data yang terkirim otomatis.
- **PDF tidak ikut dicadangkan.** Cukup salin folder pustaka PDF Anda.

**Pindah ke Mac baru:** cadangkan di Mac lama → pasang PY-Surf di Mac baru → pulihkan → salin folder PDF → pilih folder itu lagi di **Pengaturan → Riset**.

> Lokasi data PY-Surf (untuk pengguna lanjutan):
> `~/Library/Containers/id.pysurf.app/Data/Library/Application Support/PY-Surf/`

---

## 18. Contoh alur kerja: menulis tinjauan pustaka

Contoh untuk mahasiswa doktoral yang menulis Bab 2 disertasi:

1. **Siapkan workspace.** **⌃⌘N** → templat **Disertasi**. Pilih mesin pencari **Google Scholar** di Pengaturan.
2. **Cari literatur.** Ketik kata kunci di address bar, misalnya `driver drowsiness detection EEG`. Buka artikel yang menarik di tab baru (klik kanan link → **Buka di Tab Baru**).
3. **Saring.** Perhatikan lencana:
   - 🔴 **Ditarik**: lewati.
   - 🟢 **PDF Gratis**: klik untuk membaca.
   - ⚫ **Berbayar**: **Buka lewat Perpustakaan**.
4. **Simpan.** Di artikel yang relevan: ❝ → **Tambah ke Referensi** → **Simpan PDF ke Proyek**.
5. **Baca dan tandai.** Highlight kuning untuk temuan dan hijau untuk metode. Tulis ringkasan singkat di panel Catatan (⌥⌘N).
6. **Tulis.** Saat menulis di Word, butuh kutipan? Pilih kalimatnya → **Salin dengan Sitasi** → tempel.
7. **Temukan lagi.** Lupa sumber suatu kalimat? **⇧⌘F** → ketik kata kuncinya.
8. **Rangkum.** **Riset → Ekspor Catatan Workspace (Markdown)** untuk mendapatkan seluruh highlight dan catatan dalam satu dokumen.
9. **Daftar pustaka.** **⇧⌘R** → **Salin Daftar Pustaka** (APA 7) → tempel di akhir bab. Atau ekspor **BibTeX** untuk LaTeX/Overleaf.
10. **Periksa akhir.** Di jendela Referensi, pastikan tidak ada tanda ⚠️ merah.

---

## 19. Daftar pintasan keyboard

### Umum

| Pintasan | Fungsi |
|---|---|
| ⌘, | Pengaturan |
| ⌘? | Panduan ini |
| ⌘N | Jendela utama |
| ⇧⌘N | Jendela private |
| ⇧⌘S | Simpan halaman sebagai PDF |
| ⌥⌘A | Isi kata sandi tersimpan |
| ⌥⌘I | Buka/tutup panel AI |
| ⇧⌘J | Jejak Sitasi |
| ⇧⌘D | Split View |
| ⇧⌘E | Anotasi PDF |
| ⇧⌘K | Peringatan paper baru |
| ⇧⌥⌘I | Kirim ke AI: ringkas artikel ini |
| ⌘P | Cetak |

### Tab dan navigasi

| Pintasan | Fungsi |
|---|---|
| ⌘T | Tab baru |
| ⌘W | Tutup tab |
| ⇧⌘T | Buka lagi tab yang ditutup |
| ⌃Tab / ⌃⇧Tab | Tab berikutnya / sebelumnya |
| ⌘1 … ⌘8 / ⌘9 | Tab ke-1 … ke-8 / tab terakhir |
| ⇧⌘A | Cari tab |
| ⌥⌘R | Mode Baca |
| ⌘L | Ke address bar |
| ⌘[ / ⌘] | Kembali / maju |
| ⌘R | Muat ulang |
| ⌃⌘C | Salin alamat halaman |
| ⌃⌘V | Tempel dan buka |
| ⌘F, ⌘G, ⇧⌘G | Cari di halaman, berikutnya, sebelumnya |
| ⌘+ / ⌘− / ⌘0 | Perbesar / perkecil / ukuran asli |
| ⌥⌘S | Tidurkan semua tab latar |

### Workspace

| Pintasan | Fungsi |
|---|---|
| ⌃1 … ⌃9 | Pindah ke workspace 1–9 |
| ⌃⌘N | Workspace baru |
| ⇧⌘F | Cari di Workspace |

### Riset

| Pintasan | Fungsi |
|---|---|
| ⇧⌘C | Buat sitasi halaman ini |
| ⇧⌘R | Jendela Referensi |
| ⇧⌘H | Highlight teks terpilih (kuning) |
| ⌥⌘N | Panel Catatan |
| ⌥⇧⌘C | Salin teks terpilih dengan sitasi |
| ⌥⌘P | Buka lewat perpustakaan kampus |

### Riwayat dan bookmark

| Pintasan | Fungsi |
|---|---|
| ⌘D | Tambah/hapus bookmark (ke kategori terakhir) |
| ⌥⌘B | Kelola bookmark & kategori |
| ⌘Y | Riwayat |
| ⌥⌘L | Riwayat unduhan |

---

## 20. Pertanyaan umum dan mengatasi masalah

**PY-Surf tidak bisa dibuka / "tidak dapat diperiksa".**
Lihat [bagian 3.2](#32-membuka-pertama-kali-penting). Jika tombol **Tetap Buka** tidak muncul, coba buka aplikasinya sekali lagi lalu langsung buka Privasi & Keamanan, atau pakai perintah Terminal di bagian 3.2.

**Tombol ❝ tidak muncul di halaman artikel.**
Tunggu beberapa detik hingga halaman selesai dimuat (situs seperti Scopus memuat isi belakangan). Jika tetap tidak muncul, halaman itu mungkin tidak memuat DOI. Tekan **⇧⌘C** untuk menyitasinya sebagai halaman web, atau cari DOI-nya lalu tempel di address bar.

**Lencana hijau/abu-abu/merah tidak muncul.**
Pastikan **Pengaturan → Riset → Periksa versi gratis & retraksi** aktif, Anda tidak di jendela private, Mac terhubung ke internet, dan halamannya artikel ber-DOI.

**"Simpan PDF ke Proyek" gagal.**
Pastikan folder pustaka sudah dipilih dan Anda punya akses ke PDF-nya (sudah login kampus, atau artikelnya Open Access). Beberapa situs menampilkan halaman HTML alih-alih PDF; buka PDF-nya di tab terlebih dahulu, lalu simpan dari sana.

**Sebuah situs tidak berjalan dengan benar.**
Coba matikan sementara **Blokir Pelacak & Iklan** (Pengaturan → Privasi & RAM), lalu muat ulang. PY-Surf memakai mesin yang sama dengan Safari; jika situs juga bermasalah di Safari, masalahnya ada di situs itu. Mohon laporkan situsnya (lihat bagian 21).

**Login situs hilang setelah tab tidur.**
Tidak seharusnya terjadi, karena cookie tetap tersimpan. Jika sering terjadi di situs tertentu, perpanjang waktu tidur tab di Pengaturan → Privasi & RAM, lalu laporkan situsnya.

**Highlight tidak muncul lagi saat halaman dibuka.**
Isi halaman mungkin berubah (misalnya situs menampilkan versi berbeda). Highlight tetap tersimpan di panel Catatan dan bisa disalin dari sana.

**Bagaimana menghapus PY-Surf sepenuhnya?**
Cadangkan data jika perlu → seret `PY-Surf.app` ke Sampah → hapus folder data di
`~/Library/Containers/id.pysurf.app` (Finder → **Buka → Pergi ke Folder…** → tempel alamat itu). Folder PDF Anda tidak tersentuh.

**Apakah PY-Surf tersedia untuk Windows atau iPhone?**
Belum. PY-Surf saat ini khusus macOS.

---

## 21. Melapor masalah atau mengusulkan fitur

Masukan Anda sangat membantu, terutama laporan **situs jurnal yang tidak terdeteksi dengan benar**.

- Menu **Bantuan → Laporkan Masalah / Usulan…** membuka halaman GitHub Issues: **https://github.com/periyad1/PY-Surf/issues**
- Sertakan: versi PY-Surf (**Pengaturan → Umum**), versi macOS, alamat halaman yang bermasalah, apa yang Anda harapkan, dan apa yang terjadi. Tangkapan layar sangat membantu (⇧⌘4).

### Mendukung pengembangan

PY-Surf gratis dan tanpa iklan. Jika bermanfaat, Anda bisa berkontribusi lewat **QRIS**: buka menu **PY-Surf → Tentang PY-Surf** (atau **Bantuan → Dukung Pengembangan PY-Surf…**), lalu pindai QR-nya dengan aplikasi bank atau e-wallet (DANA, GoPay, OVO, ShopeePay, m-banking). Nominal bebas.

<p align="center"><img src="assets/donasi-qr.png" width="200" alt="QRIS kontribusi PY-Surf"></p>

Terima kasih telah menggunakan PY-Surf. Selamat meneliti! 🎓
