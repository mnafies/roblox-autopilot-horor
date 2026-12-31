# Dari DEV ke LIVE

- **Dari DEV ke LIVE.** Game LIVE adalah experience terpisah, jadi pindahnya harus direncanakan, bukan sekadar publish:
  - ID pass, produk, badge, dan aset untuk DEV dan LIVE ada di satu berkas, dan game memilihnya dari `game.GameId`. User ID owner juga ada di sana. Tidak ada ID yang ditulis di tempat lain.
  - `PASANG.md` memuat semua setelan LIVE yang harus owner klik: R15 Only, akses data, fitur ban, izin aset, bahasa, server privat, perangkat yang didukung, dan kuesioner rating.
  - Setelah dipindah, LIVE dicoba dulu dalam keadaan privat: masuk, main sampai titik simpan kedua, keluar, masuk lagi, dan buka shop. Baru dibuka untuk umum.
  - Game memakai dua place: lobby (place awal) dan cerita. Keduanya diterbitkan dengan versi yang sama, dan id place-nya masuk ke berkas `Ids`.
  - Tulis cara kembali ke versi sebelumnya kalau rilis bermasalah.
- `rilis`: hanya berjalan setelah siap publik, termasuk uji tamat oleh orang sungguhan. Halaman resmi rating dibaca ulang, dan tanggalnya ditulis di RATING.md. Pandu owner lewat PASANG.md langkah demi langkah, periksa pindahan DEV ke LIVE, lalu ingatkan langkah berikutnya. Tombol publish selalu owner yang mengeklik.
- Buat cadangan lengkap sebelum `rilis` (skill `cadangan`).
- Untuk game yang dirombak, pemindahannya mengikuti langkah 8 di skill `rombak-game`: experience LIVE yang lama diperbarui, bukan diganti.
- PASANG.md juga menjelaskan cara memakai dashboard Bans di Creator Hub kalau Owner Panel bermasalah.
