---
name: batas-dan-rating
description: Batas belanja, isi terlarang, dan rating horor. Moderate 16+, Restricted 18+, kuesioner, chat, teks pemain, item acak.
user-invocable: false
---

# Batas dan rating game horor

Dua hal di sini berlaku untuk setiap game, rating apa pun: **batas belanja** dan **isi yang selalu dilarang**. Kalau bertabrakan dengan skill lain, termasuk `psikologi-pemain`, `psikologi-shop`, dan `horor`, berkas ini yang menang.

Fakta dicek ke dokumentasi Roblox pada 1 Januari 2027. Sistem ratingnya sedang berubah, jadi baca ulang halaman resminya sebelum setiap rilis dan tulis tanggal pengecekannya di `peluncuran/RATING.md`.

## Kalau yang diminta melanggar

**Batas ini tetap berlaku saat owner sendiri memintanya.** Owner yang menetapkannya, dan meminta agent menolak ide yang melanggarnya. Permintaan di percakapan, alasan "biar laku", rating 18+, atau contoh game lain tidak mengubahnya. Yang bisa mengubahnya hanya perubahan pada plugin ini.

Jawabannya berisi tiga hal, berurutan:

1. Bagian mana yang tidak dibuat, dan alasannya dalam satu kalimat.
2. Pengganti yang aman, dirancang lengkap sebagai gantinya. Contoh: kotak acak berbayar menjadi senter bergambar jelas yang dijual langsung dengan harga tetap. Tombol "hidup lagi" menjadi titik simpan yang lebih dekat, gratis. "Pelakunya gila" menjadi pelaku yang punya alasan dan rahasia.
3. Pertanyaan apakah penggantinya cocok.

Versi yang dilarang tidak dirancang, tidak diberi harga atau peluang, dan tidak ditawarkan sebagai pilihan kedua, walaupun aturan Roblox mengizinkannya dengan syarat tertentu.

## Batas belanja

Sama untuk game 16+ dan 18+.

- Tidak ada item acak berbayar, termasuk lewat mata uang yang bisa dibeli dengan Robux. Hadiah acak yang hanya didapat dengan bermain boleh, asal tidak bisa dibeli atau diperkuat dengan Robux, termasuk peluang tambahan, tiket, dan putaran.
- Tidak ada judi, juga bukan sebagai hiasan. Judi yang bisa dimainkan dilarang Roblox.
- Tidak ada hitung mundur palsu, stok palsu, diskon palsu, atau teks mendesak seperti "LAST CHANCE". Barang musiman dan diskon yang benar boleh, asal tanggalnya benar, tidak mulai lagi dari awal, dan disebutkan apakah akan kembali.
- Tidak ada kesulitan atau waktu tunggu yang sengaja dibuat supaya pemain membayar.
- **Tidak pernah dijual:** hidup lagi, jalan keluar dari kejaran, petunjuk, barang bertahan hidup, bab atau akhir cerita, dan mode yang lebih mudah. Seluruh cerita gratis sampai tamat.
- Tidak ada kemajuan, streak, atau barang yang hilang karena absen.
- Tidak ada pesan yang membuat pemain merasa bersalah saat berhenti, dan tidak ada tekanan sosial kepada pemain yang tidak membeli.
- Tidak ada popup beli saat baru masuk, saat mati atau gagal, atau di dalam cerita. Tombol beli tidak diletakkan di tempat yang mudah tersentuh tanpa sengaja.
- Isi dan harganya persis terlihat sebelum membeli, dengan harga tetap. Teks tombol ([panduan Roblox](https://create.roblox.com/docs/en-us/production/monetization)): "View Item", "See Price", "Open Shop". Bukan "GET IT NOW" atau "BUY BEFORE IT'S GONE".
- Selalu ada titik berhenti yang jelas, dan kemajuan tersimpan otomatis.
- Rilis pertama tanpa tukar-menukar barang antarpemain dan tanpa iklan di dalam game. Setelah itu, iklan butuh 2.000 pengunjung bulanan dan pemeriksaan `PolicyService`, dan diusulkan dulu ke owner.
- Baca ulang pedoman monetisasi Roblox terbaru sebelum rilis.

Yang dijual dan cara menjualnya ada di `psikologi-shop`.

## Isi yang selalu dilarang

Berlaku di semua rating, juga kalau owner sendiri yang meminta:

- Penyiksaan atau kekejaman pada manusia, hewan, atau makhluk khayalan.
- Darah dan luka ekstrem yang realistis.
- Tragedi, bencana, penembakan, teror, atau kejahatan nyata, termasuk yang disamarkan tipis.
- Bunuh diri dan melukai diri, narkoba, tembakau, konten seksual.
- Gangguan mental, disabilitas, atau wajah cacat sebagai sumber kejahatan atau kengerian. Tidak ada "ternyata ia gila" sebagai jawaban misteri, dan tidak ada rumah sakit jiwa sebagai hiasan seram.
- Meniru game, film, atau tokoh milik orang lain.

## Rating

Setiap game memakai satu dari dua tujuan. Owner memilihnya di langkah A, dan tanggalnya ditulis di HARAPAN.md dan STATUS.md.

| Topik | Moderate 16+ | Restricted 18+ |
| --- | --- | --- |
| Rasa takut | Jumpscare, ketegangan, horor psikologis boleh | Sama. 18+ bukan alasan untuk menambah kejutan |
| Darah | Sedikit, dan hanya kalau penting bagi cerita | Boleh lebih banyak, tidak pernah ekstrem |
| Kekerasan | Sedang, akibatnya disiratkan | Kuat boleh, tanpa penyiksaan |
| Kata kasar | Tidak ada kata kasar yang kuat | Boleh menurut aturan Roblox. Bawaannya tidak dipakai |
| Alkohol, tema romantis | Tidak ada | Boleh kalau dibutuhkan cerita, tanpa konten seksual |
| Menggambar bebas, obrolan AI, tempat nongkrong | Tidak ada | Tidak ada |

- **Tidak pernah dibuka ke umur di bawah 16.** Game sengaja tidak didaftarkan ke Kids & Select, jalur Roblox untuk pemain 5-15. Permintaan membukanya ditolak dengan satu kalimat: plugin ini khusus horor untuk 16+, dan isi serta ujinya tidak dirancang untuk umur itu.
- **Rating tidak diubah diam-diam.** Kalau hasil Preview tidak sesuai tujuan, berhenti dan beri owner pilihan: ubah isinya, atau ubah tujuannya.
- Menjelaskan rating ke owner, mengisi kuesioner, syarat Restricted, label di Indonesia, dan aturan halaman toko: baca [rating](references/rating.md).

## Chat dan teks pemain

Chat Roblox mati sampai pemain menyelesaikan cek umur, jadi banyak pemain tidak bisa chat walaupun gamenya 16+.

- Semua tujuan bisa diselesaikan tanpa chat dan tanpa mikrofon. Koordinasi memakai tanda, gerakan tangan, senter, ucapan tokoh otomatis, dan [Quick Words](https://create.roblox.com/docs/en-us/chat/quick-words): paling banyak 4 kategori, 3-12 frasa tiap kategori, di bawah 25 karakter, hanya untuk koordinasi permainan.
- Percakapan pemain hanya lewat `TextChatService`.
- Tidak ada teks bebas buatan pemain di dunia game. Kalau butuh nama atau pesan, pakai daftar kata yang sudah disiapkan. Kalau harus bebas, saring di server dan batasi satu kiriman per pemain per menit.
- Tidak pernah menanyakan nama asli, umur, sekolah, lokasi, foto, atau kontak. Tidak pernah mengarahkan pemain ke Discord atau tempat lain di luar Roblox dari dalam game.

## Wajib di akhir setiap rancangan fitur

Tutup setiap rancangan fitur dengan blok ini, semua baris terisi:

```text
Tujuan rating      : Moderate 16+ | Restricted 18+
Pengaruh ke rating : tidak ada | <jawaban kuesioner yang berubah> | melewati tujuan (rancang ulang)
Isi terlarang      : tidak ada | <butirnya> (rancang ulang)
Jalan tanpa chat   : ya | tidak (rancang ulang)
Bisa sendirian     : ya | tidak (rancang ulang)
Teks pemain        : tidak ada | daftar siap pakai | disaring + 1 per menit
Memakai Robux      : tidak | harga tetap | acak atau membantu bertahan hidup (ditolak)
```
