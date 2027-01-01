---
name: alat-mcp
description: Alat MCP dan rantai kerja aset. Blender, FigCraft, VectorCraft, EffectCraft, SoundCraft, suara tokoh, Studio, cek MCP.
user-invocable: false
---

# Alat: semuanya dioperasikan lewat MCP

Tiap jenis hasil punya **satu alat pemilik**. Alat lain memakai hasilnya, bukan membuat ulang.

| Alat (nama MCP) | Pemilik dari | Diserahkan sebagai |
| --- | --- | --- |
| FigCraft (`figcraft`) | Tema UI, komponen, semua layar, prototipe yang bisa diklik | Variabel JSON, HTML, PNG |
| VectorCraft (`vectorcraft`) | Ikon, logo, badge, gambar pada poster dan papan | SVG ke FigCraft, PNG ke Studio |
| Blender (`blender`) | Monster, tangan, bangunan, benda, animasi R15, render adegan | FBX atau GLB, PNG |
| SolidCraft (`solidcraft`) | Bentuk keras presisi, misalnya mesin dan roda | Mesh ke Blender |
| MaterialCraft (`materialcraft`) | Material prosedural yang dipakai berulang | Tekstur PBR |
| TextureCraft (`texturecraft`) | Tekstur khusus satu model dan bake | Tekstur PBR |
| EffectCraft (`effectcraft`) | Lembar animasi partikel, gerak logo, efek video | PNG transparan, video |
| PhotoCraft (`photocraft`) | Thumbnail, ikon game, penggabungan dan perapian gambar | PNG |
| SoundCraft (`soundcraft`) | Musik, suasana, bunyi buatan, pelapisan, dan volume akhir | WAV atau FLAC |
| Suara (`suara`, bawaan plugin) | Ucapan tokoh dalam dua bahasa, dan efek suara benda nyata | WAV |
| FilmCraft (`filmcraft`) | Trailer dan klip media sosial | MP4 |
| Roblox Studio (`Roblox_Studio`) | Perakitan, playtest, unggah, tangkapan layar, rekaman | Game jadi |

| Saat | Baca |
| --- | --- |
| Awal `ide`, `rombak`, `buat`, `cek`, dan tiap sesi baru | [cek-mcp](references/cek-mcp.md) |
| Membuat UI, model, efek, gerak, audio, atau bahan marketing | [rantai-kerja](references/rantai-kerja.md) |
| Ukuran, ekspor, dan unggah aset | Skill `roblox-asset-pipeline` |

## Aturan supaya harmonis

- **Buktikan rantainya dulu.** Sebelum produksi massal, bawa satu ikon, satu layar, satu benda, satu efek, satu gesture, dan satu suara dari alat asalnya sampai tampil bersama di Studio.
- **Catat hubungan aset** di `art-source/ASSETS.md`: nama, jenis, alat, berkas sumber, hasil ekspor, ID Roblox, status (rencana, dikerjakan, siap, atau diunggah), yang memakainya, cara pemain mendapatkannya, lisensi, dan tanggal, dengan kolom dari templat. Kalau sumbernya berubah, ekspor ulang semua yang bergantung padanya.
- Perbaiki di alat asalnya. Ikon yang salah diperbaiki di VectorCraft, bukan ditambal di FigCraft atau Studio.
- Pakai alat karena dibutuhkan, bukan supaya semuanya terpakai. Kalau dua alat bisa, pakai pemiliknya.
- Kerjakan per kelompok: semua ikon sekaligus, lalu semua layar, dengan perintah `batch`. Ekspor hanya yang berubah.
- Pekerjaan yang tidak saling bergantung boleh berjalan bersamaan, misalnya audio dan model 3D. Satu aplikasi hanya dipakai satu agent pada satu waktu.
- Paling banyak tiga putaran perbaikan gambar per aset. Setelah itu pilih yang terbaik dan catat kekurangannya.
- Sebelum bekerja di Studio, baca `get_best_practices` dan skill yang cocok dari `list_roblox_skills`, karena API Roblox cepat berubah.

## Aturan memakainya

- Sebagian aplikasi Craft hanya boleh membaca dan menulis di folder agent miliknya. Folder itu dipakai bersama semua game, jadi bekerja hanya di subfolder dengan nama folder game ini, dan jangan membuka subfolder atau dokumen terbuka milik game lain. Lalu salin berkas sumber dan hasil ekspornya ke `art-source/` milik game. Jangan memperluas izin folder tanpa bertanya.
- Skrip Blender seperti `kit.py` dijalankan lewat MCP Blender.
- Baca daftar perintah alat itu sebelum pertama kali memakainya, jangan menebak nama perintah.
- Pengecualian: kode Luau dan dokumen diedit langsung sebagai berkas, lalu masuk ke Studio lewat Script Sync.
- Gambar, animasi, atau suara yang dipakai pemain berasal dari alat pemiliknya. `generate_mesh`, `generate_texture`, dan alat pembuat lain di MCP Studio tidak menggantikannya. `generate_animation` boleh untuk gerak R15 yang tidak terlihat dekat, misalnya badan teman, setelah dilihat hasilnya.

Periksa di komputer sebelum unggah, karena unggahan permanen.
