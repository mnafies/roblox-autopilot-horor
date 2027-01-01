# Produksi: perintah `buat`

- `buat`: kerjakan kelima tahap produksi di bawah ini berurutan. Kabari owner saat prototipe bisa dicoba di HP dan PC, lalu lanjut ke tahap 2 tanpa menunggu. Kalau owner memberi masukan, kerjakan itu lebih dulu sebelum menambah isi. **Setelah tahap 2 lulus uji agent, berhenti di gerbang uji seram** dan jangan membuat bab berikutnya.
- **Tahap produksi dan syarat lulusnya.** "Akhir tahap" di mana pun berarti akhir salah satu tahap ini. Buktinya dicatat di STATUS.md sebelum lanjut:

| Tahap | Istilah studio | Lulus kalau |
| --- | --- | --- |
| 1. Prototipe | Prototype | Beberapa ruang polos, satu monster, suara asli, sembunyi, simpan dan ulang, sendirian dan berdua. Monster terbukti tidak curang, tidak ada kebuntuan, HP lancar, dan rantai alat terbukti |
| 2. Contoh jadi | Vertical slice | **10-15 menit pertama** dengan mutu rilis: tampilan, HUD, suara, efek, layar loading, dan pilihan nyaman. Semua uji agent lulus, lalu **gerbang uji seram** lulus |
| 3. Fitur lengkap | Alpha | Semua sistem termasuk lobby, dan kerangka semua bab bisa dimainkan sampai tamat, sendirian dan berempat, tanpa buntu. Setelah ini tidak ada fitur baru |
| 4. Isi lengkap | Beta | Bab dikerjakan satu per satu sampai bermutu rilis. Tiap bab lulus "Isi wajib setiap bab" dan dicoba orang yang belum melihat bab itu |
| 5. Calon rilis | Release candidate | Keseimbangan, performa, terjemahan, dan bahan toko. Memenuhi semua syarat siap review |

- Mutu dibuktikan di tahap 2, lalu menjadi patokan untuk sisanya. Tahap yang belum lulus tidak dilewati. Ini pemeriksaan agent sendiri, bukan tempat menunggu owner, kecuali gerbang uji seram.
- **Gerbang uji seram** dikerjakan menurut `uji-seram.md` milik skill `horor`: siapkan bahannya, lalu akhiri giliran dengan satu langkah pertama untuk owner. Sambil menunggu hanya boleh memperbaiki bug di 10-15 menit itu dan bahan ujinya. `buat` yang dipanggil lagi sebelum lulus menampilkan keadaan ujinya dan membantu mencari penguji.
- Setelah 10-15 menit pertama jadi, lihat halaman Preview kuesioner rating bersama owner (`rating.md` milik `batas-dan-rating`). Hasil yang tidak sesuai tujuan berarti berhenti dan memberi pilihan.
- **Owner bisa mencoba di HP kapan saja.** HP memakai versi yang sudah di-publish, bukan yang hanya disimpan. Jalankan `terbitkan.py` (bagian "Mengirim versi uji" di [persiapan](persiapan.md)) setelah tugas yang terlihat pemain lulus tes, sebelum memberi tahu owner bahwa ada yang bisa dicoba, dan di akhir tiap tahap. Versi yang belum lulus tes tidak dikirim. Tulis nomor versi dan tautannya di STATUS.md.
- `buat` juga dipakai untuk melanjutkan pekerjaan setelah kuota habis atau sesi ditutup. Kalau rancangan belum disetujui, `buat` menolak dan menyebutkan apa yang kurang.

## Kit dasar

- **Pasang di awal tahap Prototipe**, sebelum menulis kode apa pun: baca `<PLUGIN>/kit/SPEK.md`, lalu jalankan `python "<PLUGIN>/kit/pasang.py" .` dari folder game. Versinya tercatat sendiri di STATUS.md. Lalu buat game DEV dan sambungkan ke Studio menurut "Membuat game DEV" dan "Menyambungkan Script Sync" di [persiapan](persiapan.md).
- **Alur bermain:** ikuti [alur-bermain](alur-bermain.md). Tahap 1 dan 2 dimainkan langsung di server uji place cerita. Lobby menyusul di tahap 3, lengkap dengan keadaan khususnya.
- **Bab, titik simpan, monster, senter, sembunyi, jatuh, kejutan, dan kamera** memakai modul horor di kit. Isi ceritanya di berkas milik game.
- Data, pembelian, remote, prompt, sentuhan, teleport, HUD, tombol, suara, dan efek memakai modul kit. Jangan membuat versi kedua di game.
- Isi game ditulis di berkas milik game. Kalau berkas kit perlu diubah, usulkan perubahannya di plugin.
- **Teks dan suara tokoh** mengikuti [produksi sinema](../../selera-audio/references/sinema.md). Jalankan `pasang.py . --teks` untuk perubahan cerita.csv pada UI, dunia dan dialog lama. Uji alur suara lengkap di tahap 2 dan ulangi per bab.
- Setelah arah visual dipilih dan `theme.json` diganti, jalankan `pasang.py . --tema`, dan perbaiki peringatan kontrasnya.

## Putaran kerja tiap tugas

Setiap tugas dikerjakan dan diperiksa subagent. Cara membaginya, lembar tugasnya, dan yang boleh bersamaan ada di [tim-agent](tim-agent.md).

1. **Ambil** tugas teratas yang tidak terhambat dan pindahkan ke Sedang dikerjakan. Paling banyak tiga di sana, tanpa alat atau berkas yang sama. Pecah kalau hasilnya tidak bisa dilihat sebagai satu hal.
2. **Tulis lembar tugasnya** di `docs/studio/tugas/<nomor tugas>.md`.
3. **Pembuat** (`roblox-pembuat`) mengerjakan dan mengetes sekali terhadap "Selesai jika". Perubahan cara main dicoba di Studio.
4. **Pemeriksa:** `roblox-qa` untuk data, pembelian, remote, monster, titik simpan, teks yang sudah tampil di game, dan akhir tahap. `roblox-peninjau` untuk yang lain. Temuan Berat dan Sedang kembali ke pembuatnya.
5. **Catat:** pindahkan ke Selesai dengan bukti, perbarui STATUS.md, lalu commit. Place disimpan pembuatnya sebelum melapor.
6. **Ulangi.**

| Keadaan | Lakukan |
| --- | --- |
| Rincian yang tidak disebut di rancangan | Pilih yang cocok dengan rancangan. Catat di KEPUTUSAN.md sebagai "usulan director" kalau owner akan menyadarinya |
| Aset di daftar yang disetujui sudah siap | Periksa, unggah ke DEV, catat ID-nya, lalu buat tugas pemasangannya |
| Butuh aset di luar daftar | Pakai ulang yang ada. Kalau tidak bisa, masukkan ke laporan untuk titik berhenti berikutnya |
| Semua sisa tugas terhambat | Berhenti dan minta semua yang dibutuhkan dalam satu pesan |
| Owner membawa ide baru setelah rancangan disetujui | Tulis di BACKLOG.md bagian Menunggu dengan label "nanti", dan sebutkan apa yang akan tertunda. Kalau diminta sekarang, tanyakan apa yang digantikan |

Akhir tiap tahap: ukur performa (`performa-game`), jalankan QA, buat titik kembali (`cadangan`), lalu catat angka dan buktinya di STATUS.md.

## Setelah rilis

- **Belajar dari tiap game.** Setelah rilis, tulis satu halaman di `docs/studio/PELAJARAN.md`: apa yang berhasil, apa yang boros, dan apa yang harus diubah. Usulkan perbaikan plugin dari sana, dan ubah plugin hanya setelah owner setuju.
