# Alur bermain: dari masuk game sampai main lagi

Berlaku untuk semua jenis game. Langkah B memakai bagian 1, langkah C dan produksi memakai semuanya. Cara membuatnya di Luau ada di `roblox-teleport-matchmaking` dan `round-system.md` milik `roblox-game-systems`. Angka di sini titik mulai, lalu disetel dari uji.

## 1. Pilih alur yang paling sederhana

Jawab berurutan, dan berhenti di "ya" pertama:

1. Bisakah pemain ikut bermain kapan saja, atau bisakah seluruh server memainkan ronde yang sama? **Langsung main.**
2. Apakah beberapa kelompok kecil harus bermain terpisah pada saat yang sama, dan semua arenanya muat di satu server? **Lobby dan room di server yang sama.**
3. Apakah satu pertandingan memang butuh server sendiri? **Lobby, lalu room pindah server.**

| Alur | Cocok untuk | Harganya |
| --- | --- | --- |
| Langsung main di satu dunia | Menjelajah, tycoon, simulator, obby, roleplay, co-op bebas, dan ronde bersama untuk satu server | Paling murah. Tidak ada room dan tidak ada menu pilih room |
| Lobby dan room di server yang sama | Tim kecil dengan ronde pendek, tiap tim di arenanya sendiri | Layar room, dan beban semua arena sekaligus di HP murah |
| Lobby, lalu room pindah server | Satu pertandingan hampir memenuhi server, map atau fisikanya terlalu berat untuk beberapa salinan, atau hasilnya harus terlindung dari orang yang masuk di tengah | Semua harga di atas, ditambah dua place, waktu pindah, dan kemungkinan gagal pindah |

- **Muat** berarti: jumlah room dikali pemain tiap room tidak melebihi pemain per server, dan semua arena yang aktif masuk jatah di `performa-game`. Hitung juga kalau semua orang bermain sendirian, karena arena habis lebih cepat dari kursinya. Tulis kedua hitungannya.
- **Tulis alasannya dalam 1-2 kalimat:** kenapa alur ini cocok, dan kenapa yang lebih sederhana tidak cukup. "Game lain juga begitu", "supaya terlihat ramai", dan "siapa tahu nanti perlu" bukan alasan.
- Shop, tempat bergaya, dan tempat berkumpul bukan alasan membuat lobby. Taruh di dunianya.
- Ronde bersama tidak butuh lobby: di antara ronde, pemain tetap di dunia yang sama dengan sesuatu yang bisa dilakukan, dan ronde berikutnya mulai sendiri.
- Tiap pilihan di langkah B boleh punya alur berbeda. Jangan membedakannya hanya supaya terlihat beragam.
- Kalau ragu di antara dua alur, ambil yang lebih sederhana, lalu tulis tanda kapan perlu naik.

## 2. Pemain tidak pernah terjebak menunggu

Berlaku untuk ketiga alur. Setiap keadaan menunggu punya empat hal:

1. Apa yang ditunggu, misalnya "2/4 players".
2. Sisa waktu yang benar.
3. Sesuatu yang bisa dilakukan sambil menunggu, di dalam dunia, bukan layar kosong.
4. Tombol keluar.

Saat waktunya habis selalu terjadi sesuatu sendiri: mulai, pindah, atau kembali. "Waiting for players..." tanpa batas waktu berarti gagal. Karena itu setiap mode bisa dimainkan sendirian, dengan ukuran yang disesuaikan, bot, atau latihan.

## 3. Alur lengkap untuk game dengan room

| Langkah | Yang dilihat dan dilakukan pemain | Aturannya |
| --- | --- | --- |
| 1. Masuk lobby | Karakter berdiri di lobby kecil. Quick Play langsung terlihat | Pemain yang baru pertama kali datang langsung masuk ronde pertama yang mudah, di server itu juga. Lobby baru dilihat sesudahnya |
| 2. Quick Play | Satu tekan, tanpa pertanyaan | Dipilih server: room teman atau party yang masih muat, lalu room terbuka yang paling penuh tetapi masih muat, lalu room baru. Selesai dalam 2 detik |
| 3. Buat room | Nama, siapa yang boleh masuk (Everyone atau Friends), map, dan mode | Semuanya sudah terisi, jadi "Create" bisa langsung ditekan |
| 4. Pilih room | Daftar: nama, gambar map, jumlah pemain, dan keadaannya. Room teman di atas | Yang tampil dulu hanya room yang masih bisa dimasuki |
| 5. Undang teman | Jendela undangan resmi Roblox, dari dalam room. Aturannya di `teman-dan-dunia` | Teman yang datang langsung masuk room itu. Room diperiksa lagi di server, karena undangan bisa sudah basi. Party ikut bersama |
| 6. Pilih map atau mode | Host memilih, atau semua memberi suara 10 detik | Tentukan salah satu cara. Kalau tidak ada yang memilih, yang dipakai map berikutnya |
| 7. Siap | Tombol Ready. Tanda siap tiap pemain berupa ikon, bukan hanya warna | Mulai kalau semua siap, atau sendiri 30 detik setelah jumlah minimum terpenuhi. Satu orang yang diam tidak menahan yang lain |
| 8. Hitung mundur | 3-5 detik, angka besar | Arena dan map dimuat selama ini. Di alur ketiga, data disimpan lalu seluruh room pindah bersama |
| 9. Main | Semua mulai bersama | Pemain yang belum selesai memuat ditunggu paling lama 20 detik, lalu menyusul |
| 10. Hasil | Perayaan untuk semua, paling lama 10 detik, bisa dilewati | Hadiah sudah tersimpan sebelum layar ini |
| 11. Main lagi atau kembali | "Play Again" paling menonjol, lalu "Change Map" dan "Lobby" | Play Again memakai room yang sama. Yang tidak memilih dalam 15 detik kembali ke lobby |

Di alur ketiga, langkah 1-7 terjadi di server lobby, dan langkah 8-10 pindah ke server pertandingan. "Play Again" dimainkan di server pertandingan yang sama, tanpa pindah lagi. Yang memilih lobby dipindahkan bersama-sama. Rilis pertama cukup menampilkan room di server lobby yang sama. Antrean lintas server baru dibuat kalau data menunjukkan perlu.

## 4. Keadaan khusus

Tiap baris punya layar, kalimat pendek dalam bahasa Inggris, dan batas waktunya sendiri. Baris tentang room dilewati untuk alur pertama. Yang lain tetap berlaku.

| Keadaan | Yang terjadi | Paling lama |
| --- | --- | --- |
| Room sepi | Ditawari pindah bersama ke room lain dengan mode yang sama. Kalau tidak ada atau tidak mau, mulai dengan yang ada, dan kesulitannya mengikuti jumlah pemain | 30 detik |
| Sendirian | "Start Solo" bisa ditekan sejak awal. Lewat batasnya, ronde mulai sendiri. Orang yang datang kemudian boleh menyusul kalau modenya mengizinkan | 15 detik |
| Room penuh | Server yang memutuskan kursi, supaya dua orang tidak mendapat kursi terakhir yang sama. "This room is full", dengan "Find Another" sudah terpilih. Rombongan yang tidak muat pindah bersama, tidak dipecah tanpa bertanya | Langsung |
| Semua arena terpakai | Quick Play mengisi kursi kosong di room yang sudah berjalan. Kalau tidak ada, pemain bermain atau berlatih di lobby dan otomatis mendapat arena pertama yang kosong, sesuai urutan datang. Room Friends dibatasi jumlahnya, supaya tidak menghabiskan arena | Sisa satu ronde |
| Host keluar | Anggota yang paling lama di room menjadi host, dan semua diberi tahu. Tanda siap dan hitungan tidak diulang. Host yang diam tidak menahan apa pun. Room tanpa pemain dihapus bersama arenanya | Langsung |
| Koneksi putus | Kursinya disimpan, dan tim melanjutkan tanpa dia. Saat kembali: satu tombol "Rejoin". Kalau rondenya sudah selesai, hadiahnya tetap diterima dan ia kembali ke lobby | 180 detik |
| Datang saat ronde berjalan | Mode santai: langsung ikut di tempat aman. Mode lain: menonton dengan sisa waktu yang terlihat, ditawari Quick Play ke room lain, dan otomatis ikut ronde berikutnya | Sisa satu ronde |
| Gagal pindah server | Tetap di room, dengan kursi dan tanda siap yang sama, sambil dicoba lagi. Lewat batasnya: "Couldn't start the match", dengan "Try Again" dan "Lobby" | 30 detik |
| Hanya sebagian yang tiba | Pertandingan mulai dengan yang sudah tiba. Yang tertinggal bisa menyusul selama masih berjalan | 20 detik |

- Host hanya memilih map, mode, dan memulai lebih cepat. Host tidak bisa mengeluarkan pemain, supaya tidak dipakai mengucilkan. Yang ingin tertutup memakai room Friends.
- Room Friends diperiksa di server, bukan hanya disembunyikan dari daftar.

## 5. Layar dan tombol

- **Quick Play paling menonjol:** paling besar, satu-satunya yang berwarna utama, di jangkauan jempol kanan di HP, dan sudah terpilih saat memakai gamepad. "Create Room" dan "Browse Rooms" lebih kecil dan tenang.
- **Nama room dari pilihan siap pakai:** dua kata dari dunia game itu, misalnya "Sunny Teapot". Perangkat hanya mengirim nomornya, dan server yang menyusun katanya. Tidak ada kotak ketik di seluruh alur, termasuk untuk mencari room atau memasukkan kode.
- Semua langkah bisa diselesaikan dengan sentuhan saja, keyboard dan mouse saja, atau gamepad saja. Ukuran, area aman, dan tombol kembali mengikuti `standar-hud`.
- Tempat berdiri di lobby, misalnya bantalan untuk masuk room, boleh menjadi tambahan. Tombolnya tetap ada.
- Semua langkah jalan tanpa chat. Tidak ada tawaran shop saat menunggu, hitung mundur, atau di layar hasil.

## 6. Masukkan ke rancangan

| Tempat | Isinya |
| --- | --- |
| `pilihan/index.html` | Alur tiap pilihan dan alasannya, dalam bahasa sehari-hari |
| GDD.md, "Alur bermain" | Alur yang dipilih, alasannya, dan hitungan muatnya |
| `fitur/alur-bermain.md` | Aturan, angka, dan semua keadaan khusus. Untuk alur pertama cukup setengah halaman |
| UIUX.md, "Alur menu" | Urutan layar dari loading sampai main lagi, dan tombol tiap langkah di ketiga perangkat |
| Galeri `rancangan/` | Satu nomor `R` untuk tiap langkah di bagian 3 dan tiap keadaan di bagian 4, dalam ukuran HP dan desktop. Prototipenya bisa diklik dari lobby sampai main lagi |
| LEVEL.md, "Denah" | Lobby: titik muncul yang menghadap ke tempat mulai, semuanya terjangkau dalam 5 detik berjalan, dan kegiatan kecil untuk yang menunggu. Arena: letak tiap salinan, tempat menyusul, dan tempat menonton. Untuk alur pertama: tempat berkumpul di antara ronde |
| TDD.md | Di server mana room disimpan, place yang dipakai, dan apa yang tersimpan sebelum pindah |
| RILIS.md, "Rencana tes" | Daftar uji di bagian 7 |
| BACKLOG.md | Tugas untuk alur normal dulu, lalu keadaan khusus. Keduanya sebelum isi tambahan |

## 7. Daftar uji

Salin baris yang berlaku ke RILIS.md, dan ganti angkanya dengan angka game itu. Baris 1-3 berlaku untuk semua alur.

| No | Uji | Lulus kalau |
| --- | --- | --- |
| 1 | Pemain baru, sendirian di server kosong | Bermain tanpa menunggu orang lain, dan menang kecil dalam 60 detik sejak layar terbuka |
| 2 | Datang saat ronde sedang berjalan | Ikut bermain, atau menonton dengan sisa waktu yang benar lalu ikut ronde berikutnya |
| 3 | Putus di tengah ronde, kembali sebelum dan sesudah batasnya | Kembali ke ronde, atau ke lobby dengan hadiah utuh. Tidak ada hadiah ganda |
| 4 | Quick Play saat tidak ada room, ada yang terbuka, dan semuanya penuh | Selalu masuk room dalam 2 detik |
| 5 | Dua orang menekan kursi terakhir bersamaan | Satu masuk, yang lain ditawari room lain |
| 6 | Tidak ada yang menekan Ready | Ronde mulai sendiri pada batasnya |
| 7 | Host keluar di tiap langkah: memilih, siap, hitung mundur, main, dan hasil | Host berpindah, dan alurnya tidak berhenti |
| 8 | Semua pemain keluar | Room dan arenanya terhapus, dan memori kembali |
| 9 | Undangan ke room yang terbuka, penuh, dan sudah tutup | Masuk room itu, atau pesan jelas dengan pilihan lain |
| 10 | Pindah server sengaja digagalkan untuk semua, lalu untuk satu orang | Tidak ada yang tertahan lebih dari batasnya. "Try Again" berhasil |
| 11 | Seluruh alur dengan sentuhan saja, keyboard saja, dan gamepad saja | Selesai dari lobby sampai main lagi, tanpa kotak ketik |
| 12 | Pesan palsu: nomor nama yang tidak ada, masuk room Friends orang lain, mulai tanpa menjadi host | Ditolak server, dan room tidak berubah |
| 13 | Semua room terisi, di Low dan High | Performa di dalam jatah `performa-game` |
| 14 | Semua arena terpakai pemain yang sendirian, lalu satu orang datang | Mendapat kursi atau kegiatan saat itu juga, dan arena dalam satu ronde |

Dua pemain atau lebih bisa dicoba di Studio. Undangan sungguhan dan pertemuan dua server butuh game yang bisa dimasuki akun lain. Kalau belum bisa, tulis di "Belum diuji".

## 8. Modulnya

Modul Lobby dan Room **belum ada** di Kit dasar. Spesifikasinya di `<PLUGIN>/kit/LOBBY.md`. Sebelum modul itu jadi, buat alurnya di berkas milik game dengan nama dan aturan dari spesifikasi itu, supaya nanti mudah dipindahkan. Katakan ke owner bahwa bagian ini belum teruji seperti bagian Kit lainnya. Untuk alur pertama, modul ini tidak dibutuhkan.
