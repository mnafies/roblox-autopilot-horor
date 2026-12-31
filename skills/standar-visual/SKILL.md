---
name: standar-visual
description: Gaya visual bloxy modern, efek wow, animasi dan gesture R6, rasa aksi. Untuk aset, map, VFX, dan ART.md.
user-invocable: false
---

# Standar visual

**Bloxy modern: bentuk dasar kotak dengan sudut membulat, rapi seperti mainan koleksi mahal, keren dulu lalu lucu, pas dengan avatar R6, dan disukai semua umur.** Bloxy berarti proporsinya cocok dengan avatar, bukan balok polos bersudut tajam seperti Roblox lama.

- Standar lengkapnya di [art-bible](references/art-bible.md).
- **Patokan mutunya daftar "Lulus kalau" di art-bible, bukan gambar.** Plugin ini sengaja tidak membawa gambar contoh, supaya game baru tidak meniru game lain.
- **Dunia, palet, cahaya, dan bentuk khas dibuat baru untuk tiap game**, dicatat di bagian "Ciri khas" di ART.md, dari ide dan jawaban owner untuk game itu. Cara memeriksanya di langkah B (`ide-b.md` di skill `game-director`).
- Alat bantu Blender-nya `acuan/kit.py`. Isinya hanya pembuat bentuk, tanpa warna dan tanpa benda jadi. Warnanya selalu dari `theme.json` game itu.
- **Avatar dikunci ke R6.** Setelannya hanya ada di Studio > Avatar Settings > ⋯ > R6 Only, jadi minta owner mengkliknya saat pengecekan awal. Buktikan dengan `RigType` saat Play.
- **Gambar dulu, produksi belakangan.** Tidak ada aset final atau layar di Studio sebelum gambarnya disetujui di langkah C. Model konsep untuk langkah B dan C boleh dibuat. Setelah itu, buktikan satu aset utama, satu potongan lingkungan, satu layar, satu momen wow, dan satu gesture R6 di Studio sebelum sisanya dibuat.
- Gambar konsep harus bisa dicapai di Roblox. Jangan tampilkan detail atau cahaya yang tidak akan ada di game.
- Tiap aset harus lulus daftar "Lulus kalau" di art-bible, lalu dibandingkan dengan rancangan game itu sendiri. Yang gagal diperbaiki, bukan dijelaskan.
- Semua karakter, nama, logo, dan musik harus orisinal. Jangan meniru merek, film, atau game lain. Catat asal dan lisensi setiap aset.
- Ikon, thumbnail, dan gambar shop dibuat setelah aset aslinya final.

## Rincian per pekerjaan

| Saat mengerjakan | Baca |
| --- | --- |
| Aset, lingkungan, cahaya, dan daftar lulus | [art-bible](references/art-bible.md) |
| Partikel, momen wow, adegan sinematik, CGI | [efek](references/efek.md) |
| Animasi, gesture, reaksi, NPC bergerak | [gerak](references/gerak.md) |
| Angka guncangan, henti sekejap, dan pantulan | [rasa-aksi](references/rasa-aksi.md) |
| Denah map, jarak lompat, tempo, dan LEVEL.md | [level](references/level.md) |

## Rasa setiap aksi

- Tiap aksi inti punya empat jawaban sekaligus: gerak, efek, suara, dan kamera atau getaran. Getaran memakai `HapticEffect` di HP dan gamepad yang mendukung.
- Pukulan atau benturan penting boleh berhenti sekejap. Guncangan kamera kecil, dan mati saat Reduce Motion aktif.
- Uji: rekam video pendek dari playtest lalu tonton tanpa suara. Kalau aksinya tidak terasa, perbaiki sebelum membuat konten baru.
