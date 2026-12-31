# Dokumen dan catatan proyek

Semua ada di `docs/studio/`:

| File | Isi |
| --- | --- |
| BLUEPRINT.md | Ringkasan 1-2 halaman dan tautan ke galeri visual. Hanya ini dan galerinya yang wajib owner lihat dan setujui |
| HARAPAN.md | Ringkasan harapan owner dari langkah A, yang sudah owner benarkan |
| GDD.md | Master GDD: gameplay inti, alur bermain dan alasannya, konsep cerita, pilar, unsur immersive, ekonomi, dan tautan ke semua dokumen lain |
| fitur/*.md | Satu file per fitur, misalnya combat atau inventory: aturan, angka, layar, keadaan khusus, dan "Selesai jika" |
| TDD.md | Platform, arsitektur kode, data, keamanan dan anti-cheat, kode pihak luar, alat, target performa |
| ART.md | Art bible: ciri khas game (dunia, palet, cahaya, bentuk khas), karakter, lingkungan, UI, pencahayaan, sesuai skill `standar-visual` |
| GERAK.md | Daftar efek per tingkat, momen wow, animasi dan gesture R6, adegan sinematik, kamera, getaran |
| NARASI.md | Dunia, tokoh, alur, dialog. Panjangnya sesuai kebutuhan game |
| LEVEL.md | Denah tiap map dan lobby kalau ada, tempo, rute, dan titik penting, sebelum dibangun di Studio |
| UIUX.md | Alur menu dari loading sampai main lagi, HUD sesuai skill `standar-hud`, umpan balik ke pemain, dan daftar tombol tiap aksi untuk sentuhan, keyboard, dan gamepad |
| AUDIO.md | Arah musik, daftar efek suara, voice over bila perlu, target volume |
| PEMAIN.md | Psikologi pemain dan shop, sesuai skill `psikologi-pemain` dan `psikologi-shop` |
| PRODUKSI.md | Siapa, kapan, berapa, ketergantungan, dan risiko |
| BACKLOG.md | Urutan tugas dan "Selesai jika" |
| RILIS.md | Rencana tes termasuk daftar uji alur bermain, aturan anak, analytics, dan rencana isi 4 minggu pertama |
| MARKETING.md | Judul, pesan utama, konsep ikon, thumbnail, dan trailer, serta daftar bahan peluncuran |

- Setiap fakta ditulis di satu dokumen saja, dan dokumen lain menautkannya. Dokumen yang tidak dibutuhkan cukup satu baris alasan.
- Catatan kerja selama produksi: STATUS.md, KEPUTUSAN.md, PLAYTEST.md, dan CATATAN.md untuk catatan owner dari Dashboard.
- Bukti tiap tugas, misalnya tangkapan layar, klip, dan laporan QA, disimpan di `docs/studio/bukti/<nomor tugas>/`, dalam ukuran kecil.

## Tempat yang dibaca dashboard

| Tempat | Isi |
| --- | --- |
| `pilihan/index.html` | Halaman pilihan langkah B: gambar konsep dulu, lalu isi lengkapnya |
| `pilihan/ciri-khas.md`, `pilihan/cocok-harapan.md` | Berkas kerja langkah B: beda tiap pilihan, dan pencocokannya dengan HARAPAN.md |
| `pilihan/tingkat.html` | Tingkat perubahan milik `rombak` |
| `rancangan/index.html` | Galeri langkah C |
| `rancangan/R12-toko.png` dan `bukti/<tugas>/R12-toko.png` | Rancangan yang disetujui dan foto hasilnya. Nomor `R` yang sama ditampilkan berdampingan |
| `bukti/<tugas>/qa-1.md`, `qa-2.md` | Laporan agent `roblox-qa` apa adanya. Setelah temuan ditangani, tambahkan baris `Status: diperbaiki (commit ...)` di bawahnya |
| `bukti/<tugas atau tahap>/uji-cheat.md` | Laporan uji cheat, dengan susunan yang sama |
| `audit/<tanggal>-ketagihan.md` | Laporan `audit-ketagihan` |

Halaman HTML dibuka terpisah tanpa internet, jadi semua gambar, audio, huruf, dan skripnya disimpan di dalam proyek dengan alamat relatif.

## Bentuk STATUS.md

Susunannya tetap, karena dibaca sesi baru dan dashboard. Isi yang belum ada ditulis "belum".

```text
# Status

- Game: <judul>
- Tahap: <A | B | C | persiapan | 1 Prototipe | 2 Contoh jadi | 3 Fitur lengkap | 4 Isi lengkap | 5 Calon rilis | siap review | siap publik | terbit>
- Langkah terakhir: <langkah di dalam tahap itu>
- Persetujuan 1 (arah): <belum | tanggal, pilihan>
- Persetujuan 2 (rancangan): <belum | tanggal>
- Persetujuan 3 (game jadi): <belum | tanggal>
- DEV: <placeId>, <GameId>. LIVE: <placeId>, <GameId>
- Pemilik di Roblox: <akun pribadi | grup>
- Versi kit: <versi>
- Sesi aktif: <branch, waktu mulai | tidak ada>

## Menunggu owner            tiap butir boleh punya "- Jawab: `kalimat yang tinggal disalin`"
## Sedang dikerjakan
## Hasil terakhir dan buktinya
## Berikutnya
## Hambatan
## Angka performa per tahap  tabel: Tahap, Pilihan grafis, FPS terendah, Memori (MB), Draw call, Diukur di
## Riwayat tahap             tabel: Tahap, Lulus tanggal, Bukti
## Belum diuji
```

BACKLOG.md memakai empat bagian: Menunggu, Sedang dikerjakan, Selesai, Terhambat. Tugas dipindahkan antarbagian, bukan disalin:

```text
- [x] T04: Layar toko
  - Tahap: 2 Contoh jadi
  - Selesai jika: semua barang terbaca di HP kecil
  - Bukti: `bukti/T04/R12-toko.png`, semua barang terbaca
  - Commit: abc1234
  - Belum diuji: HP asli
```

`Hambatan:` dipakai untuk tugas yang terhambat. Tugas tanpa `Bukti:` tidak dihitung selesai. Tulis nomor tugas di awal pesan commit, supaya commit-nya ikut tampil.
