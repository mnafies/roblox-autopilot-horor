---
name: standar-hud
description: HUD, menu, setelan, pilihan nyaman, info tombol, bahasa, layar loading, transisi, simpan dan sambung ulang.
user-invocable: false
---

# Standar HUD: rapi, informatif, bisa disesuaikan

**Hampir kosong di layar, kaya di setelan.** Makin sedikit yang tampil, makin terasa pemain berada di sana. Layar bermain hanya menampilkan yang dibutuhkan saat itu. Pilihan lengkapnya ada di setelan, bukan ditumpuk di layar.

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
| Tengah atas | Tujuan sekarang, muncul saat berubah atau diminta, lalu memudar |
| Kanan atas | Satu tombol menu |
| Kiri tengah | Kosong. Di lobby: anggota kelompok |
| Tengah | Selalu bersih. Hanya titik bidik kecil dan petunjuk di dekat benda |
| Bawah tengah, di atas barang | Teks ucapan dan suara penting, dengan panah arah |
| Kiri bawah | Kosong di HP untuk stik gerak. Di PC boleh untuk status |
| Tengah bawah | Barang atau kemampuan yang dipakai |
| Kanan bawah | Tombol aksi di HP, terjangkau jempol. Info tombol di PC dan gamepad |

- Paling banyak **tiga kelompok info** tampil bersamaan di dalam cerita, dan enam di lobby. Lebih dari itu dilipat, dipindah ke menu, atau muncul hanya saat dibutuhkan.
- Info muncul saat relevan, lalu memudar. Keadaan tokoh ditunjukkan lebih dulu lewat napas, tangan, dan senter yang meredup.
- Ikon dulu, lalu angka, lalu teks pendek. Info penting terbaca dalam sekali lirik.
- Satu ukuran jarak, satu jenis sudut, satu set ikon, dan paling banyak dua jenis huruf, sesuai ART.md.
- Pesan masuk antrean, tidak bertumpuk. Pesan penting didahulukan.
- **Tidak ada tombol, tawaran, atau mata uang shop di dalam cerita.** Tombol shop hanya ada di lobby, tenang, dan tidak berkedip.
- HUD tidak membocorkan ancaman yang belum pemain ketahui.

**Lulus kalau**

- [ ] Rapi dan terbaca di HP kecil, HP bertakik, tablet, laptop, layar lebar, dan TV
- [ ] Semua aksi inti bisa dilakukan dengan sentuhan, keyboard, dan gamepad
- [ ] Ikon tombol benar setelah pindah perangkat dan setelah tombol diganti
- [ ] Tidak ada yang bertumpuk pada teks terbesar, bahasa terpanjang, dan gaya Detailed
- [ ] Semua penyesuaian tetap ada setelah keluar dan masuk lagi, dan Reset bekerja
- [ ] HUD disembunyikan, dan pemain masih tahu harus ke mana
- [ ] Dari satu tangkapan layar, orang baru bisa menyebutkan tujuannya dan tombol yang harus ditekan

Tata letak boleh diuji di emulator Studio. Kenyamanan jempol dan keterbacaan harus dicoba di HP asli owner.

## Bahasa

- **Dua bahasa penuh: Inggris dan Indonesia.** Pemain memilih sekali di layar paling awal, dan teks beserta suara tokoh ikut pilihan itu. Di tab Comfort bahasa suara dan takarir bisa diganti terpisah dari menu. Kit yang mengerjakannya (`kit/SPEK.md`, bagian "Bahasa dan narasi").
- Di kode, teks ditulis dalam bahasa Inggris sederhana. Bahasa lain memakai terjemahan otomatis Roblox, dan setelan yang harus owner klik di Creator Dashboard disebutkan.
- **Bahasa Indonesianya ditulis, bukan diterjemahkan.** Tulis apa yang akan dikatakan orang Indonesia di keadaan itu, lalu baca keras-keras. Tiap tokoh punya cara bicara sendiri di kedua bahasa. Kalimat yang terdengar seperti terjemahan ditulis ulang, juga kalau artinya sudah benar.
- **Semua teks cerita masuk tabel terjemahan sejak awal**, jangan menunggu tertangkap saat dimainkan. Satu berkas `art-source/teks/cerita.csv` dengan kolom `Key`, `Source`, `Context`, `Example`, dan `id` (bahasa Indonesia). Catatan untuk penerjemah ditulis di `Example`: siapa yang bicara, kepada siapa, dan nadanya. `Context` dibiarkan kosong, karena Roblox memakainya untuk alamat objek di game. Setiap kali berkasnya berubah, jalankan `pasang.py . --teks`.
- Surat, papan, dan catatan di dunia game memakai teks asli, bukan gambar. Beri ruang lebih, karena bahasa lain bisa jauh lebih panjang.
- Nama game, nama tokoh, dan istilah khusus tidak diterjemahkan.
- Aturan suara tokoh ada di `selera-audio`, bagian "Suara tokoh".
- **Bahasa Indonesia diperiksa lagi sebelum rilis:** mainkan sampai tamat dalam bahasa Indonesia sampai `Language.missing` kosong, lalu owner membaca dan menyetujui kalimatnya. Pastikan tidak membocorkan jawaban teka-teki dan tetap muat di HP. Bahasa lain dibiarkan otomatis.
- Cek tampilan dalam bahasa Indonesia, Spanyol, Jerman, dan Jepang.

## Setelan dan kenyamanan

- Pilihan nyaman, bawaannya, dan aturannya ada di `nyaman.md` milik skill `horor`. Tampil di tab **Comfort**, dan sekali di awal bersama pilihan grafis.
- Isi tab lain: volume musik, efek, suasana, dan kejutan terpisah, Low/Medium/High, getaran, dan kecepatan kamera. Semua tersimpan.
- Warna tidak pernah menjadi satu-satunya tanda. Tambahkan bentuk, ikon, atau pola untuk pemain buta warna.
- Hormati setelan ukuran teks, transparansi, dan Reduce Motion milik pemain.
