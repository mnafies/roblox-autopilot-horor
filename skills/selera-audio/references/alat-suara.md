# Alat `suara`: ucapan tokoh dan efek suara

MCP bawaan plugin. Berjalan di komputer owner, gratis, tanpa internet dan tanpa akun. Kalau `cek` menjawab belum siap, ikuti `cek-mcp.md` milik skill `alat-mcp`.

Kamu tidak bisa mendengar. Angka dari alat ini hanya menyaring yang jelas rusak. Alami, seram, dan logatnya dinilai owner.

## Ucapan tokoh

Untuk produksi gunakan [sinema](sinema.md). Bagian ini khusus audisi lemas lewat MCP lama. Untuk contoh wajib sertakan izin_sintetis true setelah memastikan acuan sintetis disetujui dan berizin.

1. **Rancang suaranya sekali.** `ucapan` dengan `tokoh` dalam bahasa Inggris (umur, jenis kelamin, ciri suara), `bahasa: id`, dan `jumlah: 3`. Kalimatnya ucapan tokoh itu yang sebenarnya, bukan kalimat uji. Jangan meniru orang sungguhan.
2. **Owner memilih dengan mendengar.** Buang dulu yang `cocok`-nya di bawah 0,85 atau nadanya tidak sesuai orangnya (pria biasanya 90-170 Hz, perempuan 170-270 Hz). Beri tahu letak berkasnya, dan sebutkan kalau belum pernah didengar manusia.
3. **Kunci suaranya.** Berkas pilihan owner menjadi `contoh` untuk semua ucapan tokoh itu, di kedua bahasa. Jangan merancang ulang dengan `tokoh`, karena orangnya akan berubah.
4. **Buat semua ucapan.** Baca `periksa` di setiap hasil. Kata yang salah, atau nada yang jauh dari contoh, diulang dengan `benih` lain, paling banyak tiga kali. Setelah itu ubah kalimatnya.

Yang sudah ditanam di alatnya, jadi tidak perlu ditulis lagi: lemas, ketakutan, napas pendek, logat Jakarta untuk bahasa Indonesia, membuang desis, memotong sunyi di ujung, dan menyamakan kerasnya. Arahan ceria dan berbisik ditolak.

| Ingin | Caranya |
| --- | --- |
| Lebih lemas | `lemah: parah`. Ini sudah bawaan kalau memakai `contoh` |
| Tidak terburu-buru | `kata_per_detik` sekitar 1,3-1,5. Di atas 1,9 terdengar tidak lemas. Ucapan `urgent` saat dikejar boleh lebih cepat |
| Jeda dan gagap | Tulis di kalimatnya: `Aku... a-aku... denger dia lagi...` |
| Terdengar orang Indonesia | Bahasa sehari-hari. Ikuti `saran` kalau muncul |
| Lebih dari 6 detik | Bagi menjadi dua ucapan |
| Suara radio atau telepon | Buat yang bersih dulu, lalu beri efeknya di SoundCraft atau Audio API |

## Efek suara

`efek` dengan penjelasan bahasa Inggris yang rinci: **benda, bahan, gerak, urutan kejadian, jarak, lalu ruangannya**. Satu kejadian per berkas.

> A rusty iron latch scrapes and clunks open, then an old wooden door creaks slowly on corroded hinges, harsh grinding rust, high squeal dropping to a low groan, close-up, quiet empty house

- Empat variasi untuk bunyi yang sering terdengar: `jumlah: 4`.
- `keras_tiap_seperempat_detik_dB` menunjukkan kapan bunyinya mulai dan memuncak. Cocokkan dengan geraknya di Studio.
- Bunyi yang puncaknya tidak jelas, atau terdengar berlapis-lapis, dipecah menjadi beberapa berkas lalu digabung di SoundCraft.
- Loop dan suasana panjang diselesaikan di SoundCraft, karena alat ini tidak membuat sambungan mulus.

## Waktu dan antrean

Terukur di GTX 1060 6 GB: satu ucapan sekitar 1 menit, satu efek 3-5 menit. Bisa beberapa kali lebih lama kalau Blender atau Studio sedang memakai kartu grafis.

- Jawaban yang berisi `pekerjaan` berarti belum selesai. Kerjakan tugas lain, lalu panggil `hasil`. Jangan mengirim ulang.
- Semua permintaan antre satu per satu, termasuk dari sesi lain. Kirim per kelompok saat tidak sedang merender atau merekam.
- "Dihentikan: memori" berarti komputernya penuh. Jangan menutup aplikasi owner sendiri. Kerjakan hal lain dan coba lagi nanti.

## Setelah jadi

Simpan di `art-source/suara/`. Alat ini menulis `SUMBER.jsonl` di sebelahnya: model, kalimat, arahan, benih, dan lisensi, sehingga setiap suara bisa dibuat ulang. Ukur LUFS dan samakan di SoundCraft, catat di AUDIO.md dan `ASSETS.md`, lalu minta izin sebelum unggah. Statusnya baru `didengar owner` setelah owner mendengarnya.
