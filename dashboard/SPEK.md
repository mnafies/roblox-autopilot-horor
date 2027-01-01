# Dashboard

| Berkas | Isi |
| --- | --- |
| `dashboard.py` | Perintah dan server. Jalankan tanpa argumen untuk melihat caranya |
| `baca.py` | Membaca satu proyek menjadi data. Tidak pernah menulis, dan semua pembacaan lewat `Proyek.aman` |
| `web/` | Halamannya, termasuk pustaka yang sudah dibundel |
| `pustaka/` | Sumber dan cara membuat ulang bundel itu |
| `../hooks/catat.py` | Mencatat kejadian terakhir dan saat agent menunggu |

Tesnya `tests/test_dashboard.py`, dan `tests/peramban.cjs` untuk browser sungguhan dengan isi dari `tests/proyek_uji.py`.

## Cara kerjanya

- **Semua milik pengguna ada di `~/.roblox-autopilot-horor/`:** `proyek.json`, `setelan.json` (port), `aktivitas/`, `dashboard.log`, `Buka Dashboard.cmd`, dan `aplikasi/`. Server berjalan dari salinan di `aplikasi/`, jadi pintasannya tetap jalan setelah plugin diperbarui. `buka` memperbarui salinan itu, lalu mengganti server lama kalau isinya berbeda.
- **Catatan aktivitas di folder pengguna, bukan di proyek**, supaya game lama yang hanya dibaca tidak mendapat berkas baru. Isinya hanya jenis kejadian, nama alat, dan waktunya.
- **Dua alamat, satu port.** `localhost` untuk dashboard, `127.0.0.1/p/<kunci>/` untuk prototipe HTML. Bagi browser itu dua situs berbeda, jadi prototipe tidak bisa memanggil dashboard. Jangan menyatukannya.
- **Halaman bertanya tiap 2 detik** apakah ada berkas yang berubah, lalu menggambar ulang tanpa memuat ulang. Tidak ada token yang dipakai.

## Aturannya

`dashboard` membuka pusat kendali proyek di browser owner, dari server kecil di komputer sendiri. Bahasanya Indonesia. Owner tidak perlu tahu letak berkas untuk menemukan apa pun.

| Halaman | Isi |
| --- | --- |
| Semua game | Kartu tiap proyek: ikon, tahap, rating, bab, keadaan uji seram, progres, dan yang menunggu owner. Klik untuk masuk |
| Ringkasan | **Yang ditunggu dari owner** di paling atas, lalu tahap sekarang beserta rating, bab, dan uji seram, tugas yang sedang dikerjakan, hasil terbaru, hambatan, dan waktu aktivitas terakhir |
| Progres | Papan tugas: menunggu, dikerjakan, selesai, terhambat. Tiap tugas menampilkan bukti dan commit-nya. Ada garis waktu tahap |
| Pilihan dan rancangan | Halaman pilihan A-E dan galeri yang disetujui, dengan UI yang bisa diklik |
| Dokumen | Semua dokumen `docs/studio/` yang nyaman dibaca, dengan daftar isi, pencarian, dan lokasi berkasnya |
| Aset | Galeri gambar, ikon, efek, animasi, musik, suara, dan model 3D yang bisa diputar. Bisa disaring menurut jenis, status, dan alat pembuatnya |
| Hasil | Tangkapan layar dan klip game per tahap, dengan perbandingan rancangan dan hasil jadi berdampingan |
| Kualitas | Tiap putaran uji seram: putusan, lembar untuk dicetak, dan jawabannya. Lalu temuan QA menurut beratnya, uji cheat, FPS dan memori per tahap, serta skor audit dan batas belanja |
| Peluncuran | Bahan marketing, tombol salin teks, dan daftar centang PASANG.md |
| Setelah rilis | Data pemain terakhir yang tersimpan, usulan update, dan rencana isi |
| Riwayat | Keputusan, perubahan, commit, dan daftar cadangan, dalam bahasa yang mudah dimengerti |

**Yang bisa owner lakukan di sana**

- Mencari di semua dokumen, aset, dan tugas dari satu kotak pencarian.
- Memberi catatan pada layar, aset, atau tugas tertentu. Catatan masuk ke CATATAN.md dengan nomor dan statusnya, lalu dikerjakan oleh `revisi`.
- Menyalin perintah berikutnya dengan satu klik, dan membuka lokasi berkas di File Explorer.
- Mencentang langkah pemasangan di PASANG.md.
- Persetujuan 1, 2, dan 3 tetap owner jawab di Claude Code. Dashboard hanya menunjukkan apa yang menunggu dan kalimat jawabannya. Halaman ini juga tidak bisa menjalankan agent, publish, atau menghapus.

**Cara kerjanya**

- **Berkas proyek adalah satu-satunya sumber.** Dashboard membaca STATUS.md, BACKLOG.md, dokumen lain, `art-source/`, `peluncuran/`, dan Git secara langsung. Agent tidak menulis laporan kedua untuk dashboard. Templat dokumen memakai susunan tetap supaya bisa dibaca, dan berkas yang tidak terbaca ditampilkan apa adanya dengan peringatan, bukan disembunyikan.
- **Memantau tidak memakai token.** Halaman memperbarui diri saat berkas berubah. Hook plugin mencatat aktivitas terakhir dan saat agent menunggu owner, ke berkas yang tidak masuk Git.
- **Uji seram hanya dibaca.** Putusannya diambil dari hitungan `gerbang.py` di PLAYTEST.md. Dashboard tidak menghitung sendiri, dan tidak punya tombol untuk meluluskan.
- **Jujur:** tampilkan "aktivitas terakhir 5 menit lalu", bukan menebak bahwa agent masih bekerja. Persentase dihitung dari tugas selesai yang punya bukti. Yang belum diuji diberi tanda jelas.
- Halaman pilihan di langkah B, tingkat rombak, dan galeri langkah C dibuka lewat dashboard, tetapi berkasnya tetap bisa dibuka sendiri.
- Daftar proyek disimpan di folder pengguna, di luar plugin. `ide` dan `rombak` mendaftarkan proyek baru. Game lama yang punya `docs/studio/` bisa ditampilkan dalam mode baca saja.
- Satu skrip dengan Node atau Python bawaan dan tanpa paket yang harus dipasang. Pustaka tampilan, misalnya untuk Markdown dan model 3D, disertakan di plugin dengan lisensinya, supaya jalan tanpa internet.
- Kalau dipanggil lagi, buka halaman yang sudah berjalan, jangan membuat server kedua. **Port bawaannya 7980**, jadi alamatnya selalu `http://localhost:7980` dan bisa owner simpan sebagai bookmark. Kalau port itu dipakai aplikasi lain, pakai port kosong berikutnya dan sebutkan alamatnya dengan jelas. Port bisa diganti di setelan. Server tetap hidup setelah sesi ditutup, dan ada tombol untuk mematikannya. Sediakan juga pintasan yang bisa diklik dua kali tanpa Claude Code, dan pastikan tetap jalan setelah plugin diperbarui.
- **Aman:** hanya bisa dibuka dari komputer ini (`127.0.0.1`), hanya membaca folder proyek yang terdaftar, dan menolak permintaan dari situs lain. Berkas rahasia seperti `.env`, kunci, dan cookie tidak pernah ditampilkan. Prototipe HTML dijalankan terpisah supaya tidak bisa mengubah apa pun. Yang boleh ditulis hanya CATATAN.md dan centang PASANG.md.
- Tampilannya rapi dan tenang: yang penting besar, rinciannya bisa dibuka. Ada mode terang dan gelap, dan tetap cepat dengan ratusan aset.
