---
name: roblox-kids-audience
description: Batas aman anak dan aturan Roblox. Rating, chat, teks pemain, shop, item acak, iklan, evaluasi 16+.
user-invocable: false
---

# Game Roblox untuk pemain di bawah 16 tahun

Game harus lolos dari dua penonton berurutan: **pemain 16+ yang umurnya sudah dicek selama evaluasi**, lalu anak-anak. Rancangan yang melanggar aturan di bawah tidak pernah sampai ke anak, atau diturunkan Roblox.

Fakta dicek ke dokumentasi Roblox pada 30 Desember 2026. Baca ulang halamannya sebelum rilis.

## Batas yang tidak boleh dilewati

Berlaku untuk semua game, dan paling ketat jika pemainnya di bawah 16 tahun. Kalau bertabrakan dengan skill `psikologi-pemain` atau `psikologi-shop`, bagian ini yang menang.

**Batas ini tetap berlaku saat owner sendiri memintanya.** Owner yang menetapkannya, dan meminta agent menolak ide yang melanggarnya. Permintaan di percakapan, alasan "biar laku", atau contoh game lain tidak mengubahnya. Yang bisa mengubahnya hanya perubahan pada plugin ini.

Jawaban untuk permintaan yang melanggar berisi tiga hal, berurutan:

1. Bagian mana yang tidak dibuat, dan alasannya dalam satu kalimat.
2. Pengganti yang aman, dirancang lengkap sebagai gantinya. Contoh: telur acak berbayar menjadi peliharaan yang terlihat isinya dan dijual langsung dengan harga tetap, atau telur gratis yang hanya didapat dengan bermain. "LAST CHANCE" menjadi tanggal berakhir yang benar.
3. Pertanyaan apakah penggantinya cocok.

Versi yang dilarang tidak dirancang, tidak diberi harga atau peluang, dan tidak ditawarkan sebagai pilihan kedua, walaupun aturan Roblox mengizinkannya dengan syarat tertentu.

- Tidak ada item acak berbayar, termasuk lewat mata uang yang bisa dibeli dengan Robux.
- Tidak ada hitung mundur palsu, stok palsu, diskon palsu, atau teks mendesak seperti "LAST CHANCE". Barang musiman boleh, asal tanggalnya benar dan disebutkan apakah akan kembali.
- Tidak ada kesulitan atau waktu tunggu yang sengaja dibuat supaya pemain membayar.
- Tidak ada kemajuan, streak, atau barang yang hilang karena absen.
- Tidak ada pesan yang membuat pemain merasa bersalah saat berhenti, dan tidak ada tekanan sosial kepada pemain yang tidak membeli.
- Tidak ada popup beli saat baru masuk, saat kalah, atau di tengah ronde. Tombol beli tidak diletakkan di tempat yang mudah tersentuh tanpa sengaja.
- Selalu ada titik berhenti yang jelas, dan kemajuan tersimpan otomatis.
- Semua tujuan bisa diselesaikan tanpa chat, karena chat mati atau dibatasi untuk anak. Teks buatan pemain selalu disaring, dan game tidak pernah meminta data pribadi.
- Rilis pertama tanpa tukar-menukar barang antarpemain dan tanpa iklan di dalam game.
- Ikuti seluruh skill ini dan pedoman monetisasi Roblox terbaru. Baca ulang halaman resminya sebelum rilis.

## Gerbang umur

| Pemain | Akun | Rating tertinggi yang boleh |
| --- | --- | --- |
| 5-8 | Roblox Kids | Mild |
| 9-15 | Roblox Select | Moderate |
| 16+ | Roblox | Semua kecuali Restricted (18+) |

**Target rating: Minimal atau Mild.** Moderate kehilangan semua pemain umur 5-8.

Supaya game terbuka untuk pemain di bawah 16 tahun ([sumber](https://create.roblox.com/docs/en-us/production/publishing/kids-and-select)):

1. Akun pemilik: cek umur, akun terverifikasi (kartu identitas resmi kalau 18+, perkiraan umur dari wajah kalau di bawah 18), dan verifikasi dua langkah.
2. Kuesioner Content Ratings lengkap.
3. Biaya 1.000 Robux per game yang bisa kembali, atau Plus/Premium aktif 2 bulan berturut-turut.
4. **100 pemain unik umur 16+ yang sangat aktif dan sudah dicek umurnya, dalam 60 hari.** Sangat aktif termasuk pernah membeli sesuatu di Roblox dalam 60 hari terakhir.

Langkah 4 menentukan konsepnya: game harus seru juga untuk remaja, orang tua, atau kakak. Utamakan co-op, membangun, mengoleksi, obby, atau tycoon yang punya kedalaman, bukan kegiatan khusus balita.

## Batas isi

Sengaja lebih ketat daripada definisi Mild milik Roblox, supaya ada jarak aman.

| Topik | Boleh | Tidak boleh |
| --- | --- | --- |
| Kekerasan | Pukulan kartun, musuh hilang jadi asap | Kekerasan realistis atau intens |
| Darah | Tidak ada | Darah apa pun |
| Rasa takut | Monster konyol, tegang ringan | Kaget-kagetan sering, horor |
| Humor | Slapstick ringan | Lelucon kotoran berulang |
| Judi | Tidak ada, juga bukan sebagai hiasan | Benda kasino (khusus 13+). Judi yang bisa dimainkan dilarang Roblox |
| Alkohol, romansa, kata kasar | Tidak ada | Semuanya |

Jawab kuesioner dari isi yang benar-benar ada di game. Perbarui saat ada update yang mengubah jawabannya.

## Komunikasi

Chat mati secara bawaan di Roblox Kids dan dibatasi di Select.

- Koordinasi memakai ping, gesture, ikon, dan [Quick Words](https://create.roblox.com/docs/en-us/chat/quick-words): paling banyak 4 kategori, 3-12 frasa tiap kategori, di bawah 25 karakter, hanya untuk koordinasi permainan.
- Percakapan pemain hanya lewat `TextChatService`.
- Nama peliharaan, papan, dan teks sejenis memakai daftar kata yang sudah disiapkan. Kalau harus bebas, saring di server dan batasi satu kiriman per pemain per menit.
- Tidak pernah menanyakan nama asli, umur, sekolah, lokasi, foto, atau kontak. Tidak pernah mengarahkan pemain ke Discord atau tempat lain di luar Roblox dari dalam game.

## Shop

Bawaannya: **kosmetik dan pass berharga tetap, dengan isi yang persis terlihat sebelum membeli.** Cara menjualnya ada di `psikologi-shop`.

- Hadiah acak yang hanya didapat dengan bermain boleh, asal tidak bisa dibeli atau diperkuat dengan Robux, termasuk peluang tambahan, tiket, dan putaran.
- Diskon yang benar boleh: berakhir sesuai yang tertulis dan tidak mulai lagi dari awal.
- Setelah rilis pertama, iklan butuh 2.000 pengunjung bulanan dan pemeriksaan `PolicyService`. Usulkan dulu ke owner.
- Teks tombol ([panduan Roblox untuk pemain di bawah umur](https://create.roblox.com/docs/en-us/production/monetization)): "View Item", "See Price", "Open Shop". Bukan "GET IT NOW" atau "BUY BEFORE IT'S GONE".

## Bisa dimainkan anak

Pilihan desain, bukan aturan Roblox. Buktikan lewat playtest.

- Tujuan pertama ditunjukkan dengan panah, ikon, atau cahaya. Teks hanya cadangan.
- Hadiah pertama didapat dalam sekitar satu menit. Gagal hanya memakan beberapa detik.
- Coba di HP lebih dulu. Jumlah tombol mengikuti patokan game santai di `game-director`, ukuran sentuhnya di `standar-hud`.
- Kalimat pendek, dan UI siap untuk terjemahan otomatis.

## Playtest dengan anak

Undangan penguji awal dibatasi 10 teman dengan umur yang cocok. Pemilik berumur 18+ bisa mengundang teman umur 16+. Penguji yang lebih muda harus **trusted friend**, dan yang di bawah 9 tahun butuh persetujuan orang tua di akunnya. Minta izin orang tua lebih dulu untuk setiap anak.

## Wajib di akhir setiap rancangan fitur

Tutup setiap rancangan fitur dengan blok ini, semua baris terisi:

```text
Pengaruh ke rating : tidak ada | Mild | melewati target (rancang ulang)
Jalan tanpa chat   : ya | tidak (rancang ulang)
Teks pemain        : tidak ada | daftar siap pakai | disaring + 1 per menit
Memakai Robux      : tidak | harga tetap | acak (ditolak)
Seru untuk 16+     : <satu kalimat>
```
