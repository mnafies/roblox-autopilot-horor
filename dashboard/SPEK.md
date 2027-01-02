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
- **Halaman bertanya tiap 3,5 detik** apakah ada berkas yang berubah, lalu menggambar ulang tanpa memuat ulang. Tidak ada token yang dipakai.

## Antarmuka dan kontrak

[Inventaris halaman, penggunaan dan batas](../docs/PUSAT.md) menjadi panduan pemakai. Modul pusat.py menyusun tampilan dari pembaca proyek, riwayat Git, registry handoff, metadata suara dan ledger. Pusat tidak menjalankan model, aplikasi Studio, editor atau publikasi. app.js mempertahankan fungsi dokumen, galeri dan media. studio.js memuat shell, komponen data, grafik dan halaman operasional. suara.js menangani audisi dan perbandingan. Semua aset antarmuka berasal dari folder web.

## Batas mutasi

- CATATAN.md memakai append. PASANG.md mencocokkan isi baris lalu mengganti berkas secara atomik. Kedua alur ini tetap memakai izin lokal biasa. Proyek baca saja menolak tulisan.
- Kendali tambahan memakai Origin localhost yang tepat, X-Kunci dan X-Owner dengan masa berlaku per proyek. Revisi optimistis mencegah pengulangan tab usang. SQLite menyatukan perubahan penjadwal dan log dalam satu transaksi. Tidak ada endpoint eksekusi perintah, reset Git atau persetujuan rilis.
- Penerusan privat hanya untuk proses pantau, yang tidak melayani API proyek, prototipe atau media. Tutup proses untuk mencabut akses. Hindari membagikan kode.
- tests/test_command_center.py menguji kontrak data dan mutasi. tests/test_dashboard.py mencakup HTTP dan monitor. tests/command_center.cjs memeriksa halaman, tema perangkat, ukuran viewport, kontrol dan aksesibilitas. Gunakan proyek contoh terpisah.
