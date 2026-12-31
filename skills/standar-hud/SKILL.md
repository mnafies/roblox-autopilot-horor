---
name: standar-hud
description: HUD, menu, setelan, info tombol, bahasa, layar loading, transisi, simpan dan sambung ulang.
user-invocable: false
---

# Standar HUD: rapi, informatif, bisa disesuaikan

**Rapi di layar, kaya di setelan.** Layar bermain hanya menampilkan yang dibutuhkan saat itu. Pilihan lengkapnya ada di setelan, bukan ditumpuk di layar.

Buat satu kit HUD yang bisa dipakai ulang di plugin, berisi semua komponen di bagian ini. Tiap game memakai kit yang sama dan hanya mengganti gaya, ikon, dan isinya. Desainnya berupa komponen FigCraft dengan ikon dari VectorCraft, dan kodenya berupa modul Luau dengan nama komponen yang sama. Ikuti rantai kerja UI di skill `alat-mcp`.

| Saat mengerjakan | Baca |
| --- | --- |
| Info tombol, penyesuaian pemain, dan semua perangkat | [tombol-dan-penyesuaian](references/tombol-dan-penyesuaian.md) |
| Warna, kontras, dan huruf | [warna-dan-huruf](references/warna-dan-huruf.md) |
| Layar loading, transisi, simpan, dan sambung ulang | [loading-dan-sambung](references/loading-dan-sambung.md) |

**Susunan layar**

| Tempat | Isi |
| --- | --- |
| Kiri atas | Kosong, milik tombol Roblox. Info game mulai di sebelahnya |
| Tengah atas | Tujuan sekarang, waktu, atau skor ronde |
| Kanan atas | Mata uang, lalu tombol menu yang bisa dilipat |
| Kiri tengah | Misi singkat, paling banyak tiga baris |
| Tengah | Selalu bersih. Hanya pesan singkat dan petunjuk di dekat benda |
| Kiri bawah | Kosong di HP untuk stik gerak. Di PC boleh untuk status |
| Tengah bawah | Barang atau kemampuan yang dipakai |
| Kanan bawah | Tombol aksi di HP, terjangkau jempol. Info tombol di PC dan gamepad |

- Paling banyak **enam kelompok info** tampil bersamaan saat bermain. Lebih dari itu dilipat, dipindah ke menu, atau muncul hanya saat dibutuhkan.
- Info muncul saat relevan, lalu memudar. Contohnya, darah hanya tampil saat berkurang.
- Ikon dulu, lalu angka, lalu teks pendek. Info penting terbaca dalam sekali lirik.
- Satu ukuran jarak, satu jenis sudut, satu set ikon, dan paling banyak dua jenis huruf, sesuai ART.md.
- Pesan masuk antrean, tidak bertumpuk. Pesan penting didahulukan.
- Shop cukup satu tombol yang tenang. Tidak berkedip dan tidak menutupi permainan.

**Lulus kalau**

- [ ] Rapi dan terbaca di HP kecil, HP bertakik, tablet, laptop, layar lebar, dan TV
- [ ] Semua aksi inti bisa dilakukan dengan sentuhan, keyboard, dan gamepad
- [ ] Ikon tombol benar setelah pindah perangkat dan setelah tombol diganti
- [ ] Tidak ada yang bertumpuk pada teks terbesar, bahasa terpanjang, dan gaya Detailed
- [ ] Semua penyesuaian tetap ada setelah keluar dan masuk lagi, dan Reset bekerja
- [ ] Dari satu tangkapan layar, orang baru bisa menyebutkan tujuannya dan tombol yang harus ditekan

Tata letak boleh diuji di emulator Studio. Kenyamanan jempol dan keterbacaan harus dicoba di HP asli owner.

## Bahasa

- Teks sumber dalam bahasa Inggris yang pendek. Pakai terjemahan otomatis Roblox, dan sebutkan setelan yang harus owner klik di Creator Dashboard.
- Tulisan memakai teks UI, bukan gambar, supaya bisa diterjemahkan. Beri ruang lebih, karena bahasa lain bisa jauh lebih panjang.
- Kunci nama game, nama tokoh, dan istilah khusus supaya tidak diterjemahkan. Cek tampilan dalam bahasa Indonesia, Spanyol, Jerman, dan Jepang.

## Setelan dan kenyamanan

- Isi tab setelan: volume musik dan efek terpisah, Low/Medium/High, getaran, guncangan kamera, dan kecepatan kamera. Semua tersimpan.
- Warna tidak pernah menjadi satu-satunya tanda. Tambahkan bentuk, ikon, atau pola untuk pemain buta warna.
- Hormati setelan ukuran teks, transparansi, dan Reduce Motion milik pemain.
