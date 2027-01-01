---
name: rombak-game
description: Rombak game horor yang sudah ada. Rapor, tingkat Poles/Rombak/Bangun ulang, data pemain lama.
user-invocable: false
---

# Merombak game yang sudah ada

`rombak` dipakai untuk game yang sudah punya isi, baik sudah terbit maupun belum, buatan sendiri maupun buatan orang lain yang berhak owner ubah. Semua standar di plugin ini tetap berlaku, tetapi diterapkan bertahap ke game yang ada.

**Hanya untuk game horor 16 tahun ke atas.** Game anak, atau game yang bukan horor, ditolak: katakan bahwa plugin ini khusus horor dan sarankan `rombak` milik plugin `roblox-autopilot`. Jangan mengubah game anak menjadi horor, karena pemain dan ratingnya tidak cocok lagi. Game horor yang terdaftar di Kids & Select: tanyakan dulu, karena keluar dari sana memutus pemain mudanya.

Sebelum langkah 1, lewati "Gerbang `ide` dan `rombak`" di skill `game-director`.

1. **Amankan.**
   - **Buat cadangan lengkap dulu**, sesuai skill `cadangan`. Sebelum cadangannya terbukti bisa dibuka, `rombak` tidak mengubah apa pun, termasuk menjalankan `git init`.
   - Pandu owner menyimpan salinan place sebagai experience DEV baru. Game asli tidak disentuh.
   - Kalau kodenya hanya ada di Studio, pindahkan ke `src/` di Git dan commit keadaan awal sebelum mengubah apa pun. Kalau sudah punya repo, ikuti susunannya dan kerjakan di branch baru. Pekerjaan owner yang belum di-commit tidak dibuang, di-stash, atau ikut di-commit tanpa bertanya.
   - Setelah cadangan terbukti, tambahkan dokumen yang belum ada dan daftarkan ke dashboard: `python "${CLAUDE_PLUGIN_ROOT}/templat/siapkan.py" . --nama "<judul>" --hanya-dokumen`. Berkas yang sudah ada tidak ditimpa. Aturan `.gitignore`, Git LFS, izin, dan CLAUDE.md dari templat diusulkan dulu ke owner, karena repo lama bisa punya aturan sendiri.
   - Salinan DEV tidak membawa data pemain, dan pass serta produknya punya ID lain. Catat semua ID lama.
2. **Tanya.** Dengan `superpowers:brainstorming`, tanyakan ratingnya lebih dulu (`ide-a.md`), lalu singkat: apa yang owner suka, apa yang mengganggu, keluhan pemain, hasil yang diharapkan, dan bagian yang tidak boleh diubah. Jangan menanyakan hal yang bisa dibaca dari game atau analytics.
3. **Bedah.** Bagi per bidang ke subagent yang hanya membaca dan menulis laporan (`tim-agent.md` milik `game-director`). Baca kode, map, UI, shop, struktur data, dan aset, lalu mainkan game-nya. Periksa skrip dari luar yang bisa membawa pintu belakang, dan aset yang izinnya tidak jelas.
4. **Rapor.** Beri skor dengan bukti untuk cerita dan bab, ritme takut, monster yang adil, titik simpan, main sendirian dan bersama, alur dari masuk sampai akhir bab (menurut `alur-bermain.md` milik `game-director`), tampilan, HUD, pilihan nyaman, shop, performa, celah cheat, kerapian kode, serta isi dan rating. Seramnya tidak dinilai agent: ambil dari penguji. Bandingkan dengan data pemain kalau ada. Celah cheat, kehilangan data, dan pelanggaran batas di `batas-dan-rating` disebut paling atas.
5. **Pilah.** Tiap bagian diberi satu label: pertahankan, perbaiki, ganti, atau buang, beserta alasannya. Ganti hanya kalau memperbaikinya lebih mahal atau hasilnya tetap kurang. Bagian Kit dasar dipasang satu per satu, bukan sekaligus.
6. **Pilih arah.** Tampilkan tiga tingkat di `docs/studio/pilihan/tingkat.html`, yang dibuka lewat dashboard, dengan gambar sebelum dan sesudah, isi pekerjaan, risiko, dan rekomendasi director:

| Tingkat | Yang berubah | Cocok kalau |
| --- | --- | --- |
| Poles | Tampilan, HUD, suara, cahaya, pilihan nyaman, dan performa | Game sudah menegangkan, tetapi terlihat kurang bagus |
| Rombak | Poles, ditambah monster, titik simpan, ritme bab, dan shop | Pemain datang, tetapi cepat pergi |
| Bangun ulang | Cerita dan monster baru, dengan tempat dan aset terbaik dipertahankan | Dasarnya memang belum menakutkan |

7. **Rancang dan bangun.** Setelah owner memilih, buat rancangan menyeluruh seperti langkah C, tetapi hanya untuk bagian yang berubah. Setelah disetujui, lanjut dengan `buat`, termasuk gerbang uji seramnya untuk 10-15 menit pertama yang baru. Game tetap bisa dimainkan di akhir setiap tugas.
8. **Pindahkan.** `rilis` memperbarui experience LIVE yang lama, supaya alamat, data, pass, dan jumlah kunjungannya tetap. Kerjakan saat pemain sedikit, minta owner memulai ulang server, lalu pantau error dan data.

**Yang selalu dijaga**

- **Data pemain lama.** Progres dan barang tetap ada, terutama yang dibeli dengan Robux. Data lama dibaca lalu disalin ke format baru, sedangkan data aslinya tidak dihapus. Uji dengan contoh data berbentuk lama: pemain baru, pemain lama, pemilik pass, data kosong, dan data rusak.
- **Barang atau pass yang dihapus** diganti dengan yang setara atau lebih baik, dan pemiliknya diberi tahu di dalam game.
- **Bagian yang disukai pemain** tidak diubah tanpa persetujuan owner. Perubahan besar dijelaskan ke pemain lewat layar "What's new" yang singkat.
- **R6:** game lama tidak otomatis dikunci ke R15. Jelaskan dampaknya pada animasi, item, dan pemain, lalu owner yang memutuskan. Modul kamera dan gerakan tangan di kit dibuat untuk R15.
- **Game yang sudah terbit** tidak dijadikan privat untuk tes. Uji lengkap dilakukan di DEV, dan cara kembali ke versi lama sudah dicoba di sana sebelum rilis, termasuk data yang tersimpan setelah versi baru berjalan.
- **Setelah rilis**, bandingkan angka sebelum dan sesudah. Kalau memburuk, usulkan perbaikan atau kembali ke versi lama.

Simpan hasil tiap langkah segera, supaya `rombak` yang terhenti bisa dilanjutkan tanpa mengulang pertanyaan.
