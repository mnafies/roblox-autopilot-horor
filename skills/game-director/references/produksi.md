# Produksi: perintah `buat`

- `buat`: kerjakan kelima tahap produksi di bawah ini berurutan. Kabari owner saat prototipe bisa dicoba di HP dan PC, lalu lanjut tanpa menunggu. Selama owner belum memberi masukan, dahulukan pekerjaan yang tetap terpakai walaupun core loop berubah, misalnya kit, tema, UI, audio, dan aset utama. Kalau owner memberi masukan, kerjakan itu lebih dulu sebelum menambah konten. Kalau setelah dua putaran perbaikan prototipe tetap tidak seru, berhenti menambah isi dan usulkan core loop baru.
- **Tahap produksi dan syarat lulusnya.** "Akhir tahap" di mana pun berarti akhir salah satu tahap ini. Buktinya dicatat di STATUS.md sebelum lanjut:

| Tahap | Istilah studio | Lulus kalau |
| --- | --- | --- |
| 1. Prototipe | Prototype | Core loop selesai dimainkan dengan bentuk polos. Animasi R6, performa, dan rantai alat terbukti |
| 2. Contoh jadi | Vertical slice | Lima menit pertama sudah berkualitas rilis: tampilan, HUD, suara, efek, dan layar loading |
| 3. Fitur lengkap | Alpha | Semua fitur wajib berfungsi, walaupun isinya belum penuh. Setelah ini tidak ada fitur baru |
| 4. Isi lengkap | Beta | Semua map, aset, dan teks masuk. Setelah ini hanya perbaikan, keseimbangan, dan performa |
| 5. Calon rilis | Release candidate | Memenuhi semua syarat siap review |

- Mutu dibuktikan di tahap 2, lalu menjadi patokan untuk sisanya. Tahap yang belum lulus tidak dilewati. Ini pemeriksaan agent sendiri, bukan tempat menunggu owner.
- **Mencoba di HP butuh satu klik dari owner.** Game di HP memakai versi yang sudah di-publish, sedangkan agent hanya menyimpan. Minta owner memilih File > Publish to Roblox untuk DEV, dengan DEV tetap privat, lalu jelaskan cara membukanya di HP.
- `buat` juga dipakai untuk melanjutkan pekerjaan setelah kuota habis atau sesi ditutup. Kalau rancangan belum disetujui, `buat` menolak dan menyebutkan apa yang kurang.

## Kit dasar

- **Pasang di awal tahap Prototipe**, sebelum menulis kode apa pun: baca `<PLUGIN>/kit/SPEK.md`, lalu jalankan `python "<PLUGIN>/kit/pasang.py" .` dari folder game. Versinya tercatat sendiri di STATUS.md. Lalu sambungkan ke Studio menurut "Menyambungkan Script Sync" di [persiapan](persiapan.md).
- **Alur bermain:** ikuti [alur-bermain](alur-bermain.md). Di tahap Prototipe, core loop bisa dimainkan sendirian tanpa menunggu. Lobby dan room boleh menyusul di tahap 2, lengkap dengan keadaan khususnya.
- Data, pembelian, remote, prompt, sentuhan, teleport, HUD, tombol, suara, dan efek memakai modul kit. Jangan membuat versi kedua di game.
- Isi game ditulis di berkas milik game. Kalau berkas kit perlu diubah, usulkan perubahannya di plugin.
- Setelah arah visual dipilih dan `theme.json` diganti, jalankan `pasang.py . --tema`, dan perbaiki peringatan kontrasnya.

## Putaran kerja tiap tugas

1. **Ambil** tugas teratas yang tidak terhambat dan pindahkan ke Sedang dikerjakan. Hanya satu tugas di sana.
2. **Kerjakan** dalam peran yang cocok. Pecah kalau hasilnya tidak bisa dilihat sebagai satu hal.
3. **Tes sekali** terhadap "Selesai jika". Perubahan cara main dicoba di Studio.
4. **QA** hanya untuk data, pembelian, remote, teks pemain, dan akhir tahap: kirim nomor tugas dan "Selesai jika" ke agent `roblox-qa`, lalu simpan laporannya apa adanya sebagai `docs/studio/bukti/<nomor tugas>/qa-1.md`. Perbaiki temuan Berat lebih dulu.
5. **Catat:** pindahkan ke Selesai dengan bukti, perbarui STATUS.md, simpan place, commit.
6. **Ulangi.**

| Keadaan | Lakukan |
| --- | --- |
| Rincian yang tidak disebut di rancangan | Pilih yang cocok dengan rancangan. Catat di KEPUTUSAN.md sebagai "usulan director" kalau owner akan menyadarinya |
| Aset di daftar yang disetujui sudah siap | Periksa, unggah ke DEV, catat |
| Butuh aset di luar daftar | Pakai ulang yang ada. Kalau tidak bisa, masukkan ke laporan untuk titik berhenti berikutnya |
| Semua sisa tugas terhambat | Berhenti dan minta semua yang dibutuhkan dalam satu pesan |
| Owner membawa ide baru setelah rancangan disetujui | Tulis di BACKLOG.md bagian Menunggu dengan label "nanti", dan sebutkan apa yang akan tertunda. Kalau diminta sekarang, tanyakan apa yang digantikan |

Akhir tiap tahap: ukur performa (`performa-game`), jalankan QA, buat titik kembali (`cadangan`), lalu catat angka dan buktinya di STATUS.md.

## Setelah rilis

- **Belajar dari tiap game.** Setelah rilis, tulis satu halaman di `docs/studio/PELAJARAN.md`: apa yang berhasil, apa yang boros, dan apa yang harus diubah. Usulkan perbaikan plugin dari sana, dan ubah plugin hanya setelah owner setuju.
