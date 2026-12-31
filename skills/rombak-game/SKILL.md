---
name: rombak-game
description: Rombak game Roblox yang sudah ada. Rapor, tingkat Poles/Rombak/Bangun ulang, data pemain lama.
user-invocable: false
---

# Merombak game yang sudah ada

`rombak` dipakai untuk game yang sudah punya isi, baik sudah terbit maupun belum, buatan sendiri maupun buatan orang lain yang berhak owner ubah. Semua standar di plugin ini tetap berlaku, tetapi diterapkan bertahap ke game yang ada.

Sebelum langkah 1, lewati "Gerbang `ide` dan `rombak`" di skill `game-director`.

1. **Amankan.**
   - **Buat cadangan lengkap dulu**, sesuai skill `cadangan`. Sebelum cadangannya terbukti bisa dibuka, `rombak` tidak mengubah apa pun, termasuk menjalankan `git init`.
   - Pandu owner menyimpan salinan place sebagai experience DEV baru. Game asli tidak disentuh.
   - Kalau kodenya hanya ada di Studio, pindahkan ke `src/` di Git dan commit keadaan awal sebelum mengubah apa pun. Kalau sudah punya repo, ikuti susunannya dan kerjakan di branch baru. Pekerjaan owner yang belum di-commit tidak dibuang, di-stash, atau ikut di-commit tanpa bertanya.
   - Setelah cadangan terbukti, tambahkan dokumen yang belum ada dan daftarkan ke dashboard: `python "${CLAUDE_PLUGIN_ROOT}/templat/siapkan.py" . --nama "<judul>" --hanya-dokumen`. Berkas yang sudah ada tidak ditimpa. Aturan `.gitignore`, Git LFS, izin, dan CLAUDE.md dari templat diusulkan dulu ke owner, karena repo lama bisa punya aturan sendiri.
   - Salinan DEV tidak membawa data pemain, dan pass serta produknya punya ID lain. Catat semua ID lama.
2. **Tanya.** Dengan `superpowers:brainstorming`, tanyakan singkat: apa yang owner suka, apa yang mengganggu, keluhan pemain, hasil yang diharapkan, dan bagian yang tidak boleh diubah. Jangan menanyakan hal yang bisa dibaca dari game atau analytics.
3. **Bedah.** Baca kode, map, UI, shop, struktur data, dan aset, lalu mainkan game-nya. Periksa skrip dari luar yang bisa membawa pintu belakang, dan aset yang izinnya tidak jelas.
4. **Rapor.** Beri skor dengan bukti untuk core loop, alur dari masuk sampai main lagi (menurut `alur-bermain.md` milik `game-director`), tampilan, HUD, shop, retensi, performa, celah cheat, kerapian kode, dan keamanan anak. Bandingkan dengan data pemain kalau ada. Celah cheat, kehilangan data, dan pelanggaran batas di `roblox-kids-audience` disebut paling atas.
5. **Pilah.** Tiap bagian diberi satu label: pertahankan, perbaiki, ganti, atau buang, beserta alasannya. Ganti hanya kalau memperbaikinya lebih mahal atau hasilnya tetap kurang. Bagian Kit dasar dipasang satu per satu, bukan sekaligus.
6. **Pilih arah.** Tampilkan tiga tingkat di `docs/studio/pilihan/tingkat.html`, yang dibuka lewat dashboard, dengan gambar sebelum dan sesudah, isi pekerjaan, risiko, dan rekomendasi director:

| Tingkat | Yang berubah | Cocok kalau |
| --- | --- | --- |
| Poles | Tampilan, HUD, suara, efek, dan performa | Game sudah seru, tetapi terlihat kurang bagus |
| Rombak | Poles, ditambah shop, progres, map, dan sistem | Pemain datang, tetapi cepat pergi |
| Bangun ulang | Core loop baru, dengan tema dan aset terbaik dipertahankan | Dasarnya memang kurang seru |

7. **Rancang dan bangun.** Setelah owner memilih, buat rancangan menyeluruh seperti langkah C, tetapi hanya untuk bagian yang berubah. Setelah disetujui, lanjut dengan `buat`. Game tetap bisa dimainkan di akhir setiap tugas.
8. **Pindahkan.** `rilis` memperbarui experience LIVE yang lama, supaya alamat, data, pass, dan jumlah kunjungannya tetap. Kerjakan saat pemain sedikit, minta owner memulai ulang server, lalu pantau error dan data.

**Yang selalu dijaga**

- **Data pemain lama.** Progres dan barang tetap ada, terutama yang dibeli dengan Robux. Data lama dibaca lalu disalin ke format baru, sedangkan data aslinya tidak dihapus. Uji dengan contoh data berbentuk lama: pemain baru, pemain lama, pemilik pass, data kosong, dan data rusak.
- **Barang atau pass yang dihapus** diganti dengan yang setara atau lebih baik, dan pemiliknya diberi tahu di dalam game.
- **Bagian yang disukai pemain** tidak diubah tanpa persetujuan owner. Perubahan besar dijelaskan ke pemain lewat layar "What's new" yang singkat.
- **R15:** game lama tidak otomatis dikunci ke R6. Jelaskan dampaknya pada animasi, item, dan pemain, lalu owner yang memutuskan. Kalau tetap R15, standar gerak dan gesture diterapkan ke R15.
- **Game yang sudah terbit** tidak dijadikan privat untuk tes. Uji lengkap dilakukan di DEV, dan cara kembali ke versi lama sudah dicoba di sana sebelum rilis, termasuk data yang tersimpan setelah versi baru berjalan.
- **Setelah rilis**, bandingkan angka sebelum dan sesudah. Kalau memburuk, usulkan perbaikan atau kembali ke versi lama.

Simpan hasil tiap langkah segera, supaya `rombak` yang terhenti bisa dilanjutkan tanpa mengulang pertanyaan.
