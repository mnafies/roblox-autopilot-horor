# Alur bermain: dari masuk game sampai akhir bab

Semua game memakai satu alur: **lobby kecil, lalu satu server cerita untuk satu kelompok, 1-4 orang.** Langkah C dan produksi memakai semua bagian di bawah. Aturan main bersama di dalam cerita ada di `sendiri-dan-bersama.md` milik skill `horor`, dan cara teleportnya di `roblox-teleport-matchmaking`. Angka di sini titik awal, lalu disetel dari uji.

| Tempat | Isinya | Pemain per server |
| --- | --- | --- |
| Lobby (place awal) | Tempat kecil dengan suasana game itu, kelompok, pilihan bab, dan shop | Paling banyak 20 |
| Cerita | Semua bab. Peta bab dimuat bergantian, jadi lanjut bab tidak perlu pindah server | Tepat satu kelompok, paling banyak 4 |

**Tahap 1 dan 2 belum membutuhkan lobby.** Kelompok cukup bermain di server uji place cerita. Lobby selesai sebelum tahap 3 berakhir.

## 1. Pemain tidak pernah terjebak menunggu

Setiap keadaan menunggu punya empat hal:

1. Apa yang ditunggu, misalnya "2/4 ready".
2. Sisa waktu yang benar.
3. Sesuatu yang bisa dilakukan sambil menunggu, di dalam dunia, bukan layar kosong.
4. Tombol keluar.

Saat waktunya habis selalu terjadi sesuatu sendiri: mulai, pindah, atau kembali. "Waiting for players..." tanpa batas waktu berarti gagal. Seluruh game bisa dimainkan sendirian.

## 2. Alur lengkap

| Langkah | Yang dilihat dan dilakukan pemain | Aturannya |
| --- | --- | --- |
| 1. Masuk lobby | Pertama kali saja: memilih English atau Bahasa Indonesia di layar loading, untuk teks dan suara. Lalu berdiri di lobby. Satu tombol besar: "Start Story" untuk yang baru, "Continue" untuk yang sudah punya titik simpan | Pemain baru yang sendirian menekan satu tombol, dan sudah bergerak di bab satu dalam 30 detik |
| 2. Kelompok | "Invite Friends" dan "Find Group" lebih kecil di bawahnya | Kelompok baru bersifat Friends. "Find Group" memilih kelompok terbuka yang paling penuh tetapi masih muat, di bab yang sudah pemain buka. Party ikut bersama |
| 3. Bab | Sudah terisi: titik simpan terjauh kelompok itu. Bab lain yang terbuka bisa dipilih | Yang bisa dipilih: bab yang sudah dibuka salah satu anggota. Server yang memeriksa dari data tersimpan |
| 4. Mode Cerita | Saklar milik kelompok, terlihat oleh semua sebelum mulai | Diubah oleh pemimpin. Mengubahnya membatalkan tanda siap |
| 5. Siap | Tombol Ready. Tanda siap tiap pemain berupa ikon, bukan hanya warna | Sendirian: langsung mulai. Bersama: mulai kalau semua siap, atau sendiri 30 detik setelah orang pertama siap |
| 6. Pindah | Layar loading bersuasana cerita, dengan peringatan isi dan pilihan nyaman untuk yang pertama kali | Data disimpan dulu, lalu seluruh kelompok pindah bersama |
| 7. Main | Semua mulai bersama di titik simpan | Yang belum selesai memuat ditunggu paling lama 20 detik, lalu menyusul ke ruang aman |
| 8. Akhir bab | Satu jawaban cerita, nama bab berikutnya, lalu "Continue" dan "Back to Lobby" | Kemajuan tersimpan sebelum layar ini. Yang memilih lanjut memulai bab berikutnya tanpa pindah server. Yang tidak memilih dalam 30 detik kembali ke lobby. Tidak ada tawaran belanja |
| 9. Tamat | Akhir cerita, lalu satu alasan kembali yang tidak wajib | Baru sesudah ini shop boleh tampil lagi |

## 3. Keadaan khusus

Tiap baris punya layar, kalimat pendek dalam bahasa Inggris dan Indonesia, dan batas waktunya sendiri.

| Keadaan | Yang terjadi | Paling lama |
| --- | --- | --- |
| Sendirian | Tidak pernah menunggu siapa pun, dan tidak diingatkan untuk mengajak teman | Langsung |
| Kelompok penuh | Server yang memutuskan kursi, supaya dua orang tidak mendapat kursi terakhir yang sama. "This group is full", dengan "Find Another" sudah terpilih | Langsung |
| Tidak ada kelompok terbuka | Kelompoknya sendiri menjadi terbuka, supaya pencari berikutnya menemukannya: "No open groups yet. Yours is open now", dengan "Start Story" sudah terpilih | Langsung |
| Pemimpin keluar | Anggota yang paling lama di kelompok menjadi pemimpin. Tanda siap dan hitungan tidak diulang. Kelompok tanpa anggota dihapus | Langsung |
| Teman menyusul ke server cerita | Teman itu muncul di lobby, lalu ditawari "Join <nama>" kalau kelompoknya masih muat. Muncul di ruang aman terakhir | 10 detik |
| Koneksi putus | Kursinya disimpan, dan kelompok melanjutkan tanpa dia. Di lobby: satu tombol "Rejoin". Kalau kelompoknya sudah selesai, titik simpannya sendiri tetap ada | 180 detik |
| Gagal pindah server | Tetap di lobby, dengan kelompok dan tanda siap yang sama, sambil dicoba lagi. Lewat batasnya: "Couldn't start the story", dengan "Try Again" dan "Stay" | 30 detik |
| Hanya sebagian yang tiba | Cerita mulai dengan yang sudah tiba. Yang tertinggal menyusul | 20 detik |
| Server cerita akan ditutup | Titik simpan ditulis, semua kembali ke lobby dengan "Continue" yang benar | 30 detik |

- Pemimpin hanya memilih bab, Mode Cerita, dan memulai lebih cepat. Pemimpin tidak bisa mengeluarkan pemain, supaya tidak dipakai mengucilkan.
- Kelompok Friends diperiksa di server, bukan hanya disembunyikan dari daftar.

## 4. Layar dan tombol

- **"Start Story" atau "Continue" paling menonjol:** paling besar, satu-satunya yang berwarna utama, di jangkauan jempol kanan di HP, dan sudah terpilih saat memakai gamepad.
- Tidak ada kotak ketik di seluruh alur, termasuk untuk mencari kelompok atau memasukkan kode. Kelompok dikenali dari nama pemimpinnya.
- Semua langkah bisa diselesaikan dengan sentuhan saja, keyboard dan mouse saja, atau gamepad saja, dan tanpa chat. Ukuran, area aman, dan tombol kembali mengikuti `standar-hud`.
- Lobby sudah memakai suasana cerita, tetapi tetap ruang aman: tidak ada kejutan di sana.
- Shop dimasuki dengan sengaja, tidak menempel di jalan ke "Start Story", dan tidak tampil saat menunggu.

## 5. Masukkan ke rancangan

| Tempat | Isinya |
| --- | --- |
| `pilihan/index.html` | Lobby sampai akhir bab tiap pilihan, satu baris dalam bahasa sehari-hari |
| `fitur/alur-bermain.md` | Angka dan semua keadaan khusus game itu |
| UIUX.md, "Alur menu" | Urutan layar dari loading sampai akhir bab, dan tombol tiap langkah di ketiga perangkat |
| Galeri `rancangan/` | Satu nomor `R` untuk tiap langkah di bagian 2 dan tiap keadaan di bagian 3, dalam ukuran HP dan desktop. Prototipenya bisa diklik dari lobby sampai akhir bab |
| LEVEL.md, "Denah" | Lobby: titik muncul yang menghadap ke tempat mulai, dan semuanya terjangkau dalam 5 detik berjalan |
| TDD.md | Place yang dipakai, di mana kelompok disimpan, dan apa yang tersimpan sebelum pindah |
| RILIS.md, "Rencana tes" | Daftar uji di bagian 6 |
| BACKLOG.md | Tugas untuk alur normal dulu, lalu keadaan khusus. Keduanya sebelum bab kedua dibuat |

## 6. Daftar uji

Salin ke RILIS.md, dan ganti angkanya dengan angka game itu.

| No | Uji | Lulus kalau |
| --- | --- | --- |
| 1 | Pemain baru, sendirian di server kosong | Bergerak di bab satu dalam 30 detik setelah satu tekan, merasa ada yang janggal dalam 60 detik berikutnya |
| 2 | Pemain lama menekan "Continue" | Muncul di titik simpan terakhirnya |
| 3 | Kelompok dengan kemajuan berbeda memainkan bab lama, lalu keluar | Yang tertinggal mendapat babnya. Kemajuan yang lebih jauh tidak berubah |
| 4 | Memilih bab yang belum dibuka siapa pun, lewat pesan palsu | Ditolak server |
| 5 | Dua orang menekan kursi terakhir bersamaan | Satu masuk, yang lain ditawari kelompok lain |
| 6 | Tidak ada yang menekan Ready, lalu satu orang menekan | Mulai sendiri 30 detik setelah orang pertama |
| 7 | Pemimpin keluar di tiap langkah: memilih, siap, pindah, main, dan akhir bab | Pemimpin berpindah, dan alurnya tidak berhenti |
| 8 | Semua pemain keluar | Kelompok terhapus, dan memori kembali |
| 9 | Undangan ke kelompok yang terbuka, penuh, dan sudah selesai | Masuk kelompok itu, atau pesan jelas dengan pilihan lain |
| 10 | Pindah server sengaja digagalkan untuk semua, lalu untuk satu orang | Tidak ada yang tertahan lebih dari batasnya. "Try Again" berhasil |
| 11 | Putus di tengah bab, kembali sebelum dan sesudah batasnya | Kembali ke ruang aman terakhir, atau ke lobby dengan titik simpan utuh |
| 12 | Seluruh alur dengan sentuhan saja, keyboard saja, dan gamepad saja | Selesai dari lobby sampai akhir bab, tanpa kotak ketik |
| 13 | Pesan palsu: masuk kelompok Friends orang lain, mulai tanpa menjadi pemimpin, titik simpan karangan | Ditolak server, dan kelompok tidak berubah |
| 14 | Akhir bab: satu lanjut, satu kembali, satu diam | Yang lanjut bermain, dua lainnya di lobby dengan bab itu tersimpan |

Beberapa pemain bisa dicoba di Studio. Undangan sungguhan dan pindah server butuh game yang bisa dimasuki akun lain. Kalau belum bisa, tulis di "Belum diuji".

## 7. Modulnya

Kelompok, pilihan bab, undangan, dan pindah server memakai modul Lobby di Kit dasar. Cara mengisinya dan yang sudah terbukti ada di `<PLUGIN>/kit/LOBBY.md`. Yang di sana tertulis di "Belum terbukti" disebutkan ke owner, dan dicoba bersama di DEV sebelum rilis.
