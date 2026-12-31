---
name: standar-visual
description: Gaya visual khas per game, art bible, efek, animasi R15, rasa aksi, denah. Untuk aset, map, VFX, dan ART.md.
user-invocable: false
---

# Standar visual

**Satu gaya khas yang dibuat baru untuk tiap game: asli, konsisten, dan terbaca di HP dalam gelap.** Tidak harus realistis. Bentuk yang disederhanakan dan sedikit janggal sering lebih seram, lebih ringan, dan lebih mudah diingat daripada realisme setengah jadi.

- Standar lengkapnya di [art-bible](references/art-bible.md).
- **Patokan mutunya daftar "Lulus kalau" di art-bible, bukan gambar.** Plugin ini sengaja tidak membawa gambar contoh, supaya game baru tidak meniru game lain.
- **Dunia, palet, cahaya, dan bentuk khas dibuat baru untuk tiap game**, dicatat di bagian "Ciri khas" di ART.md, dari ide dan jawaban owner untuk game itu. Cara memeriksanya di langkah B (`ide-b.md` di skill `game-director`).
- Alat bantu Blender-nya `acuan/kit.py`. Isinya hanya pembuat bentuk, tanpa warna dan tanpa benda jadi. Warnanya selalu dari `theme.json` game itu.
- **Avatar dikunci ke R15.** Setelannya hanya ada di Studio > Avatar Settings > ⋯ > **R15 Only**, jadi minta owner mengkliknya saat pengecekan awal. Buktikan dengan `RigType` saat Play.
- **Dilihat dari mata tokoh.** Yang paling sering dilihat pemain adalah tangan dan alatnya sendiri, jadi keduanya dikerjakan paling rapi. Teman terlihat sebagai badan R15 utuh.
- **Gambar dulu, produksi belakangan.** Tidak ada aset final atau layar di Studio sebelum gambarnya disetujui di langkah C. Model konsep untuk langkah B dan C boleh dibuat. Setelah itu, buktikan satu aset utama, satu potongan ruang, satu layar, satu momen yang diingat, dan satu gerakan tangan di Studio sebelum sisanya dibuat.
- Gambar konsep harus bisa dicapai di Roblox. Jangan tampilkan detail atau cahaya yang tidak akan ada di game.
- **Seramnya dari bentuk, bayangan, dan suara, bukan darah.** Model, tekstur, dan gambar dengan kekerasan realistis bisa ditolak Roblox saat diunggah, apa pun ratingnya (`batas-dan-rating`).
- Tiap aset harus lulus daftar "Lulus kalau" di art-bible, lalu dibandingkan dengan rancangan game itu sendiri. Yang gagal diperbaiki, bukan dijelaskan.
- Semua karakter, nama, logo, dan musik harus orisinal. Jangan meniru merek, film, atau game lain. Catat asal dan lisensi setiap aset.
- Ikon, thumbnail, dan gambar shop dibuat setelah aset aslinya final.

## Rincian per pekerjaan

| Saat mengerjakan | Baca |
| --- | --- |
| Aset, lingkungan, cahaya, dan daftar lulus | [art-bible](references/art-bible.md) |
| Partikel, momen yang diingat, CGI | [efek](references/efek.md) |
| Animasi, gerakan tangan, reaksi, monster bergerak | [gerak](references/gerak.md) |
| Angka guncangan dan henti sekejap | [rasa-aksi](references/rasa-aksi.md) |
| Denah, jalur kabur, ukuran lorong, dan LEVEL.md | [level](references/level.md) |

## Rasa setiap aksi

- Tiap aksi inti (membuka pintu, menyalakan senter, bersembunyi, mengambil barang) punya empat jawaban sekaligus: gerak, efek, suara, dan kamera atau getaran. Getaran memakai `HapticEffect` di HP dan gamepad yang mendukung.
- Guncangan kamera kecil, dan mengikuti pilihan nyaman pemain.
- Uji: rekam video pendek dari playtest lalu tonton tanpa suara. Kalau aksinya tidak terasa, perbaiki sebelum membuat isi baru.
