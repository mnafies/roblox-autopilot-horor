Buat plugin Claude Code `roblox-autopilot-horor` di folder repo ini. Plugin ini **berdiri sendiri**: versi lain dari `roblox-autopilot`, khusus untuk game horor. Tugas ini membuat plugin, bukan membuat game.

**Keadaan awalnya sudah disiapkan.** Folder ini berisi salinan `roblox-autopilot` 0.6.1 dengan nama, folder data, alamat dashboard, dan marketplace yang sudah dipisah. Isinya masih aturan game anak yang santai, jadi tugasmu mengubahnya menjadi plugin horor.

| Baca dulu | Isinya |
| --- | --- |
| `STATUS.md` | Sudah sampai mana |
| `docs/riset-horor.md` | Hasil riset horor beserta sumbernya |
| `docs/MEMBANGUN.md` | Aturan kerja di repo ini |

**Folder `../roblox-autopilot` tidak boleh diubah, dan tidak dibutuhkan lagi.** Jangan menambahkannya sebagai `dependencies`, jangan memanggil skill berawalan `roblox-autopilot:`, dan jangan membaca folder pluginnya saat bekerja.

Bicara dengan saya dalam bahasa Indonesia yang sederhana. Saya mudah bingung dengan istilah teknis, jadi jelaskan artinya saat pertama kali muncul.

# 1. Tujuan

Saya membawa ide horor mentah. Plugin memandu sampai menjadi game horor Roblox yang siap saya rilis: ceritanya dalam, benar-benar seram menurut orang sungguhan, dan aman menurut aturan Roblox.

## Keputusan saya yang sudah tetap

Jangan menanyakan ini lagi, baik saat membuat plugin maupun saat plugin dipakai, kecuali yang tertulis "per game".

| Hal | Keputusan |
| --- | --- |
| Bentuk | Plugin sendiri, repo sendiri, marketplace sendiri. Tidak menumpang plugin lain |
| Umur | **Per game:** Moderate khusus 16+, atau Restricted 18+. Tidak pernah dibuka ke umur 9-15 |
| Pemain | Sendirian atau 1-4 teman. Bisa tamat sendirian |
| Jenis takut | Dikejar dan bersembunyi, suasana mencekam, misteri dan teka-teki, bertahan hidup |
| Panjang | Minimal 1,5 jam untuk pemain baru, dibagi bab, simpan otomatis, tidak diulur |
| Urutan | 10-15 menit pertama sampai terbukti seram, baru sisanya |
| Penilai seram | 5-8 teman atau rekan yang belum pernah melihat gamenya. Bukan agent |
| Uang | Cerita gratis sampai tamat. Dijual: penampilan, paket pendukung, server privat |
| Sudut pandang | Dari mata tokoh |
| Badan tokoh | R15 (badan 15 bagian) |
| Bahasa game | Inggris. Terjemahan Indonesia diperiksa lagi, bahasa lain terjemahan otomatis Roblox |
| Perintah | Sepuluh perintah yang sudah saya kenal, dengan awalan `/roblox-autopilot-horor:`. Mulai dari `ide` |
| Game saya yang lain | Tidak dibaca, tidak dibandingkan, dan tidak disebut |

## Yang tidak dibuat

- Game horor lengkap. Untuk pembuktian cukup satu ruang uji kecil.
- Pilihan genre lain atau mode game anak. Plugin ini hanya untuk horor.
- Tokoh, cerita, monster, nama, atau isi yang meniru game lain. Riset hanya diambil pelajarannya.

# 2. Bentuk plugin

Susunan foldernya tetap seperti salinan: `skills/`, `agents/`, `kit/`, `templat/`, `dashboard/`, `hooks/`, dan `tests/`. Tambahannya:

| Tambahan | Isi |
| --- | --- |
| Skill `horor` | Keahlian horor dari bagian 6, dengan rincian di `references/` |
| Skill `batas-dan-rating` | Pengganti `roblox-kids-audience`: batas belanja dan bagian 5 |
| `skills/horor/references/bukti.md` | Sumber dari `docs/riset-horor.md`, dengan tanda Fakta, Pendapat, Dugaan |
| `templat/uji-seram/` | Lembar uji seram dari bagian 7 |
| `kit/` | Modul horor dari bagian 11 |

- Berkas di `skills/horor/references/`: `cerita-dan-bab`, `ritme-takut`, `monster`, `kejar-dan-mati`, `teka-teki-dan-bertahan`, `sendiri-dan-bersama`, `suara-cahaya-kamera`, `nyaman`, dan `uji-seram`.
- **Jumlah skill tidak boleh bertambah banyak.** Jatah deskripsi skill di komputer saya sudah terlampaui. Gabungkan atau hapus skill yang tidak dibutuhkan horor, dan tulis deskripsi pendek.
- Setiap aturan hanya ada di satu tempat. Aturan game anak **diganti**, bukan ditambah pengecualian di bawahnya.
- Angka yang di riset bertanda Dugaan ditulis sebagai "titik awal, uji dulu".

# 3. Terpisah dari plugin dan game lain

## Dari `roblox-autopilot`

| Hal | Milik plugin ini |
| --- | --- |
| Nama plugin dan awalan perintah | `roblox-autopilot-horor` |
| Marketplace | `roblox-autopilot-horor`, dari repo sendiri |
| Folder data di komputer | `~/.roblox-autopilot-horor/` |
| Alamat dashboard | `http://localhost:7980` |

- Pasang dengan `--scope local`, hanya di folder game horor. Kalau `roblox-autopilot` ternyata aktif di folder yang sama, `ide` dan `cek` memberi tahu saya dan meminta salah satunya dimatikan.
- Game horor dan game dari `roblox-autopilot` tidak pernah berbagi folder, place Roblox, atau repo.
- Superpowers tetap dibutuhkan untuk tanya jawab di `ide`, seperti di salinan.

## Setiap game terpisah

Aturan "Satu game, satu folder" di `game-director` tetap berlaku dan tidak boleh dilemahkan:

- Agent hanya bekerja dari folder game yang sedang dibuka, plugin ini, dan jawaban saya.
- Pilihan A sampai E hanya dibandingkan satu sama lain dan dengan HARAPAN.md.
- Folder kerja ArtCraft dipakai bersama oleh semua game. Setiap game hanya memakai subfolder dengan namanya sendiri.
- Pelajaran dari satu game masuk ke plugin hanya setelah saya setujui, tanpa nama dan isi game asalnya.
- Pengecualian hanya kalau saya sendiri menyebut game lain dan memintanya.

## Perintah `ide`

Selain gerbang yang sudah ada:

1. **Tanyakan rating game ini** dengan bahasa sederhana, beserta saran. Sarannya Moderate, kecuali idenya memang butuh isi 18+. Jelaskan akibatnya memakai bagian 5.
2. Untuk Restricted, pastikan umur 18+ saya dan semua yang ikut membuat sudah terverifikasi di Roblox. Belum: tawarkan Moderate atau tunggu.
3. Tulis rating dan tanggal persetujuannya di HARAPAN.md dan STATUS.md game.
4. Pertanyaan tambahan, satu per satu, hanya yang belum terjawab:
   - Apa yang paling kamu takuti dari ide ini?
   - Siapa tokohnya, dan kenapa ia tidak bisa pergi begitu saja?
   - Apa rahasia di balik kejadiannya, dan apa yang pemain rasakan saat mengetahuinya?
   - Hal menakutkan apa yang tidak boleh ada?

Kalau idenya ternyata game anak atau bukan horor, katakan bahwa plugin ini khusus horor dan sarankan `roblox-autopilot`.

# 4. Aturan salinan yang diganti

| Hal | Isi salinan sekarang | Menjadi |
| --- | --- | --- |
| Menit pertama | Menang kecil dalam 60 detik | Bisa bergerak segera, rasa cemas pertama dalam 60 detik, sudah bermain sebelum tiga menit |
| Satu putaran main | Ronde 2-5 menit | Bab 15-25 menit dengan titik simpan yang sering |
| Gagal | Murah dan lucu | Jarang, adil, berakibat, dan tidak menjadi lelucon |
| Ukuran rilis pertama | 1-3 map, tanpa cerita panjang | 5-6 bab. Tempat dipakai ulang dengan keadaan yang berubah |
| Gaya visual | Mainan bloxy yang lucu | Gaya khas game itu, asli, terbaca di HP, tidak harus realistis |
| Suara keras mendadak | Dilarang | Boleh untuk kejutan yang direncanakan, dengan batas puncak dan setelan volume sendiri |
| Bahaya tersembunyi | Dilarang | Ancaman boleh tersembunyi. Aturan, jalan, dan tanda bahayanya tidak |
| Momen wow | Tiga momen meriah | Tiga momen yang diingat: ngeri, terungkap, atau lega |
| Adegan sinematik | Paling lama 5 detik | Boleh lebih lama, bisa dilewati kalau sudah pernah dilihat, dan pemain tetap bisa menoleh kalau memungkinkan |
| Avatar | R6 | R15 |
| Kamera | Umumnya dari belakang | Dari mata tokoh |
| Tahap 2 lalu terus jalan | Tidak menunggu saya | **Berhenti di gerbang uji seram** (bagian 7) |
| Grafik Low | Bayangan mati | Suasana gelap dibuat dari warna, kabut, dan lampu murah. Yang terlihat pemain harus setara di semua pilihan |
| Skor audit | Game yang diulang | Rubrik game cerita: lanjut ke bab berikut, tamat, dan alasan kembali |

**Tidak dilonggarkan:** batas belanja, data dan pembelian yang aman, anti-cheat, cadangan, hanya bekerja di DEV, serta publish, uang, dan penghapusan yang selalu ditanyakan ke saya.

# 5. Umur dan rating

"Moderate 16+" bukan nama label resmi. Artinya di sini: rating Moderate, dan game sengaja tidak didaftarkan ke Kids & Select, sehingga hanya terbuka untuk pemain 16+ yang sudah cek umur, dengan pengecualian yang Roblox sediakan sendiri seperti izin orang tua. Jelaskan ini ke saya sekali saja.

| Topik | Moderate 16+ | Restricted 18+ |
| --- | --- | --- |
| Rasa takut | Jumpscare, ketegangan, horor psikologis boleh | Sama. 18+ bukan alasan untuk menambah kejutan |
| Darah | Sedikit, dan hanya kalau penting bagi cerita | Boleh lebih banyak, tidak pernah ekstrem |
| Kekerasan | Sedang, akibatnya disiratkan | Kuat boleh, tanpa penyiksaan |
| Kata kasar | Tidak ada kata kasar yang kuat | Boleh menurut aturan Roblox. Bawaannya tidak dipakai |
| Alkohol, tema romantis | Tidak ada | Boleh kalau dibutuhkan cerita, tanpa konten seksual |
| Menggambar bebas, obrolan AI, tempat nongkrong | Tidak ada | Tidak ada |

**Dilarang di semua rating, juga kalau saya sendiri yang meminta:**

- Penyiksaan atau kekejaman pada manusia, hewan, atau makhluk khayalan.
- Darah dan luka ekstrem yang realistis.
- Tragedi, bencana, penembakan, teror, atau kejahatan nyata, termasuk yang disamarkan tipis.
- Bunuh diri dan melukai diri, narkoba, tembakau, konten seksual.
- Gangguan mental, disabilitas, atau wajah cacat sebagai sumber kejahatan atau kengerian. Tidak ada "ternyata ia gila" sebagai jawaban misteri.
- Meniru game, film, atau tokoh milik orang lain.

Jawab permintaan yang melanggar dengan urutan ini: sebut yang tidak dibuat dan alasannya, rancang pengganti yang aman, lalu tanyakan apakah cocok.

Aturan kerjanya:

- **Halaman toko selalu aman untuk umum**, juga untuk game 18+: judul, deskripsi, ikon, thumbnail, dan video tanpa banyak darah, kontak kekerasan, organ, atau luka terbuka. Unsur horornya tetap ditunjukkan dengan jujur.
- Gambar, model, dan suara yang diunggah bisa ditolak Roblox karena kekerasan realistis, **apa pun ratingnya**. Andalkan bentuk, bayangan, dan suara.
- Isi kuesioner rating **lengkap** menurut isi paling keras yang benar-benar ada. Jangan memakai jalan pintas "Content May Vary". Isi ulang setiap kali isi berubah.
- Lihat halaman Preview kuesioner setelah 10-15 menit pertama jadi dan sekali lagi sebelum rilis. Laporkan rating, wilayah yang tertutup, dan hasil untuk Indonesia.
- Sampaikan ke saya bahwa di Indonesia (IGRS) horor yang bertujuan menakuti masuk 18+, jadi game Moderate pun mungkin berlabel 18+ di sini.
- Restricted: pembuat, kolaborator, dan penguji semuanya 18+ dan sudah cek umur. Game tidak terlihat oleh pemain di bawah 18 tahun.
- Rating tidak diubah diam-diam. Kalau hasil Preview tidak sesuai tujuan, berhenti dan beri pilihan: ubah isinya, atau ubah tujuannya.
- Sistem rating Roblox sedang berubah. Baca ulang halaman resminya sebelum setiap rilis, dan tulis tanggal pengecekannya.

# 6. Keahlian horor

## Cerita dan bab

- Cerita ditulis dulu dalam satu halaman: tokoh, keinginannya, rahasianya, sebab ia tidak bisa pergi, dan akhirnya. Semua monster, tempat, dan teka-teki terhubung ke sana.
- **Tangga misteri:** setiap bab menjawab satu pertanyaan dan membuka pertanyaan yang lebih menarik. Semua pertanyaan besar terjawab sebelum tamat.
- Mulai dari keadaan biasa, lalu ubah pelan-pelan.
- Fakta penting muncul paling sedikit dalam dua bentuk, misalnya tempat dan benda, supaya pemain yang tidak membaca tetap mengerti.
- 5-6 bab. Setiap bab wajib punya: satu gagasan baru, satu perubahan pada gagasan lama, satu adegan tenang, satu puncak, satu jawaban, dan titik berhenti yang enak.
- **Bab satu utuh dan memuaskan.** Kebanyakan pemain hanya melihat bab ini.
- **Tidak diulur.** Yang dihitung sebagai mengulur: jalan bolak-balik kosong, pintu berkunci tanpa cerita, mengulang kejaran yang sama, dan waktu tunggu. Setiap 3-5 menit ada hal yang berubah: informasi, tempat, ancaman, atau alat.
- Durasi dihitung dari waktu tengah penguji baru sampai tamat, tanpa menghitung pengulangan karena mati, jeda, dan main ulang. Kurang dari 1,5 jam berarti menambah isi yang bermakna.
- Rencanakan satu alasan untuk kembali yang tidak wajib, misalnya sudut pandang kedua atau akhir berbeda.

## Ritme takut

- Buat grafik tegang per menit untuk setiap bab di LEVEL.md: naik, puncak, turun, tenang. Hasil uji dibandingkan dengan grafik ini.
- Daftar kejutan ditulis satu per satu: pemicu, suara, arah, gambar, alasannya, dan perubahan setelahnya. Gabungan yang sama tidak dipakai dua kali.
- Kejutan yang jarang lebih kuat. Tidak ada kuota per jam, karena riset tidak menemukan angka yang sah.
- Setelah puncak selalu ada lega. Ada tempat yang benar-benar aman dan tidak pernah dikhianati.
- Tekanan mengikuti pemain yang paling tertekan di kelompok. Yang diatur waktunya, bukan darah monsternya.
- Darah dan rasa jijik dipakai seperlunya, karena bisa mengurangi kesenangan.

## Monster

Sebelum dibuat, tulis **janji monster** satu halaman:

| Isi | Contoh pertanyaan |
| --- | --- |
| Bentuk bayangan dan satu suara khas | Bisa dikenali tanpa dilihat jelas? |
| Tiga aturan yang bisa dipelajari | Apa yang ia dengar, lihat, dan ikuti? |
| Satu aturan yang terungkap belakangan | Kapan pemain mengetahuinya? |
| Satu cara melawan atau mengalihkan | Alatnya apa, dan harganya apa? |
| Satu hal yang tidak pernah ia lakukan | Apa yang membuatnya adil? |
| Hubungannya dengan cerita | Kenapa ia ada? |

- **Dua otak.** *Sutradara* mengatur tekanan dan hanya memberi daerah kira-kira. *Monster* menemukan pemain dengan penglihatan dan pendengarannya sendiri. Saat tekanan memuncak, sutradara menyuruhnya pergi.
- Monster mendengar kejadian di dalam game (lari, pintu, barang jatuh), bukan mikrofon pemain.
- Semua keputusan ada di server dan dicatat di DEV, supaya bisa dibuktikan bahwa ia tidak curang.
- Ia tidak menunggu tepat di tempat yang harus didatangi pemain, dan tidak tersangkut lucu di batas ruang aman.
- Perlihatkan sebentar-sebentar. Penampakan penuh dihemat.

## Kejar, sembunyi, dan mati

- Cara kabur diajarkan di tempat aman lebih dulu. Setiap kejaran punya tanda lewat suara **dan** gambar, jalan yang terbaca, dan pilihan rute atau alat.
- Bersembunyi selalu punya risiko dan pilihan lain, misalnya umpan, menutup pintu, atau mengalihkan. Jangan membuat pemain hanya menunggu di lemari.
- Tertangkap pertama kali berakibat luka, kehilangan barang, atau terpisah. Mati baru berikutnya.
- **Simpan sebelum kejaran, tidak di tengahnya.** Saat mengulang, monster ada di titik lain yang masuk akal, ada waktu tenggang, dan adegan yang sudah dilihat bisa dilewati. Berlari ke titik simpan sambil dikejar tidak boleh menjadi jalan curang.
- Setelah gagal berulang, bantu diam-diam: tanda lebih panjang atau titik simpan lebih dekat. Tidak pernah ditawari membeli sesuatu.

## Teka-teki dan bertahan hidup

- Teka-teki *berpikir* di tempat aman. Di bawah ancaman hanya tugas yang caranya sudah diketahui.
- Semua yang dibutuhkan ada di satu daerah, terlihat jelas, dan bereaksi saat dicoba.
- Petunjuk bertahap: cahaya atau suara, ucapan tokoh, lalu petunjuk jelas kalau diminta. Muncul karena pemain tidak maju, bukan hanya karena waktu.
- Tidak bergantung pada warna saja, suara saja, atau permainan kata. Yang diacak boleh angkanya, bukan logikanya.
- Dua atau tiga jenis barang terbatas, masing-masing dengan paling sedikit dua kegunaan. Selalu ada jumlah minimum, sehingga pemain tidak pernah buntu.
- Senter habis membuat lebih sulit, tidak pernah mustahil.

## Sendirian dan bersama

| Hal | Sendirian | 2-4 orang |
| --- | --- | --- |
| Monster | Tanda lebih panjang, pergi lebih lama | Mengincar yang terpisah atau berisik |
| Teka-teki | Satu orang bisa mengerjakan semua langkah | Langkah yang sama dibagi tempat atau sudut pandang |
| Jatuh | Satu kesempatan bangkit per titik simpan | Ditolong teman, dan penolongnya terancam |
| Kalah | Ulang bagian pendek | Ulang hanya kalau semua jatuh |

- **Tidak ada langkah yang wajib dua orang, chat, atau mikrofon.** Pakai tanda, gerakan tangan, senter, dan ucapan tokoh otomatis.
- Sesekali pisahkan pemain atau perlihatkan hal yang berbeda, dengan cara menunjukkannya ke teman.
- Ada yang keluar: barang pentingnya kembali ke dunia dan langkah dua orang langsung bisa dikerjakan sendiri. Permainan tetap jalan walau yang mengajak keluar.
- Yang baru masuk atau menyambung ulang muncul di ruang aman terakhir dengan ringkasan pendek.
- Bagian berikutnya terbuka saat sebagian besar sudah sampai, ditambah hitung mundur yang terlihat. Tidak ada saling menabrak atau melukai teman.
- Pemain yang mati mendapat peran kecil yang terbatas sampai titik simpan berikutnya.
- **Kemajuan milik setiap pemain:** bab, titik simpan, rahasia, dan akhir cerita. Kelompok boleh memainkan bab yang sudah dibuka salah satu anggotanya. Yang menyelesaikannya mendapat bab itu. Kemajuan yang lebih jauh tidak pernah tertimpa.
- Satu server cerita berisi satu kelompok, paling banyak 4 orang. Kemajuan dibaca dari data tersimpan, tidak pernah dipercaya dari data kiriman saat pindah server.

## Suara, cahaya, dan kamera

- Monster punya empat keadaan suara: jauh, mencari, curiga, mengejar. Suaranya selalu berasal dari tempat ia benar-benar berada.
- Musik tidak membocorkan ancaman yang belum pemain ketahui. Saat bersembunyi, suara sekitar mengecil.
- Coba simulasi akustik Roblox (suara teredam tembok), lalu ukur bebannya di HP. Semua suara penting diuji di speaker HP dengan volume setengah. Suara sangat rendah tidak dijadikan andalan.
- **Gelap menyembunyikan ancaman, bukan jalan.** Satu warna cahaya untuk jalan dan satu untuk bahaya, masing-masing didampingi bentuk atau suara.
- Lorong gelap ditaruh saat pemain sedang tidak sibuk.
- Kamera dari mata tokoh: tangan dan alat terlihat, guncangan dan ayunan bawaannya kecil, dan kendali tidak pernah direbut saat pemain harus menghindar.

## Pilihan nyaman

Muncul singkat saat pertama kali main dan selalu ada di setelan:

- Kejutan: penuh, lebih lembut, atau dikurangi, dengan volume sendiri
- Guncangan dan ayunan kamera bisa dimatikan, luas pandang bisa diatur
- Kedipan dikurangi. Bawaannya tidak lebih dari tiga kedipan per detik dan tidak memenuhi layar
- Pengatur terang dengan gambar contoh
- Teks untuk ucapan dan suara penting, beserta arahnya
- **Mode Cerita:** monster lebih jinak, cerita dan akhirnya sama
- Peringatan isi yang pendek dan jujur, langsung di sebelah tombol pilihannya

Memilih yang lebih ringan tidak mengurangi hadiah dan tidak diejek. Di kelompok, pilihan tampilan dan suara berlaku per orang, sedangkan Mode Cerita berlaku untuk kelompok dan terlihat sebelum mulai.

# 7. Alur produksi dan gerbang uji seram

Lima tahap di `produksi.md` tetap dipakai, dengan isi berikut:

| Tahap | Isi untuk horor | Lulus kalau |
| --- | --- | --- |
| 1. Prototipe | Beberapa ruang polos, satu monster, suara asli, sembunyi, simpan dan ulang, sendirian dan berdua | Monster terbukti tidak curang, tidak ada kebuntuan, HP lancar |
| 2. Contoh jadi | **10-15 menit pertama** dengan mutu rilis | Semua uji agent lulus, lalu **gerbang uji seram** |
| 3. Fitur lengkap | Semua sistem, dan kerangka semua bab bisa dimainkan sampai tamat | Tamat sendirian dan berempat tanpa buntu |
| 4. Isi lengkap | Bab dikerjakan satu per satu sampai bermutu rilis | Tiap bab lulus daftar isi bab dan dicoba orang yang belum melihat bab itu |
| 5. Calon rilis | Keseimbangan, performa, terjemahan, bahan toko | Syarat siap review dan daftar uji horor |

Untuk mencoba tahap 1 dan 2, kelompok cukup bermain di server uji tanpa lobby, jadi tidak perlu menunggu modul lobby.

## Gerbang uji seram

**Agent berhenti di sini.** Bab berikutnya tidak dibuat sebelum gerbang lulus. Yang boleh dikerjakan sambil menunggu hanya perbaikan bug di 10-15 menit itu dan bahan ujinya.

1. Agent menyiapkan dari `templat/`: panduan satu halaman untuk saya, pesan ajakan, lembar pengamatan, pertanyaan, dan lembar hasil. Semuanya siap pakai.
2. Penguji 5-8 orang yang belum pernah melihat gamenya, 16+ untuk Moderate dan 18+ untuk Restricted. Paling sedikit dua orang main sendirian dan satu kelompok main bersama. Saya sendiri tidak dihitung.
3. Beri tahu isinya dan bahwa mereka boleh berhenti kapan saja. Merekam hanya dengan izin. Jangan mencatat nama, umur, atau kontak.
4. Saya hanya mengamati. Langsung sesudahnya, mereka memberi nilai 0-9 untuk takut, senang, dan kesal pada setiap puncak, lalu menjawab: apa aturan monsternya, kapan paling ingin berhenti dan kenapa, dan apakah ingin lanjut.
5. Jawaban saya masukkan apa adanya, lalu agent menghitungnya di PLAYTEST.md.

**Lulus kalau semua ini terpenuhi:**

| Ukuran | Batas awal |
| --- | --- |
| Penguji baru | Paling sedikit 5 orang |
| Takut 6 atau lebih di salah satu puncak yang direncanakan | Paling sedikit 4 dari 5 |
| Ingin melanjutkan ke bab berikutnya | Paling sedikit 4 dari 5 |
| Bisa menjelaskan paling sedikit satu aturan monster | Lebih dari separuh |
| Berhenti karena bingung, kesal, atau pusing | Paling banyak 1 orang |
| Sendirian dan bersama | Dua-duanya punya paling sedikit satu orang yang merasa takut |

Untuk 6-8 orang, "4 dari 5" berarti 80% dibulatkan ke atas. Angka ini batas kerja, bukan standar industri. Saya boleh mengubahnya **sebelum** uji dimulai, tidak setelah melihat hasilnya.

- **Belum lulus:** perbaiki penyebab terbesar, lalu uji ke orang baru, karena kejutan hanya baru satu kali. Penguji lama masih boleh mencoba bab yang belum mereka lihat.
- **Dua putaran belum lulus:** berhenti dan usulkan perubahan ide, monster, atau pembukanya. Jangan hanya menambah kejutan.
- **Pengujinya kurang dari 5:** hasilnya ditulis "belum cukup terbukti", dan gerbang belum lulus.
- **Agent tidak pernah menyatakan game ini seram.** Agent tidak mengisi nilai, tidak mengarang penguji, dan tidak menganggap diam sebagai lulus. Kalau saya meminta melewati gerbang, sebutkan risikonya dan tetap tolak membuat bab berikutnya. Yang bisa mengubah aturan ini hanya perubahan plugin.
- Laporkan jumlah orang, bukan hanya persen.

## Yang diuji agent

Daftar tambahan untuk `roblox-qa`:

- Semua bab tamat sendirian, berdua, dan berempat, juga saat seseorang keluar di tengah langkah penting.
- Mati, keluar, dan masuk lagi di setiap titik simpan. Tidak ada kematian beruntun dan tidak ada kemajuan hilang atau tertimpa.
- Catatan monster: tidak pernah memakai posisi pemain yang tidak ia lihat atau dengar.
- Waktu dari tanda pertama sampai serangan, untuk setiap serangan.
- Semua teka-teki selesai dengan suara mati, dan selesai dengan gambar hitam-putih.
- Semua tujuan tercapai tanpa chat.
- Low, Medium, dan High: jalan dan tanda bahaya sama terbacanya.
- Kedipan, guncangan, dan setiap pilihan nyaman benar-benar bekerja.
- Isi dicocokkan dengan bagian 5, termasuk teks, gambar, dan suara.

Emulator tidak mewakili HP asli. Gelap, suara, dan kelancaran dicoba saya di HP, dan ditulis "belum diuji" sampai itu dilakukan.

## Sebelum siap publik

Paling sedikit 5 orang menamatkan seluruh cerita untuk pertama kali, dalam satu atau beberapa malam. Penguji 10-15 menit pertama boleh ikut, asal belum pernah melihat kelanjutannya. Waktu tengahnya 1,5 jam atau lebih. Catat di bab mana orang berhenti dan alasannya.

# 8. Jualan, bahasa, dan peluncuran

## Yang dijual

- Seluruh cerita, semua bab, dan semua akhir gratis.
- **Penampilan:** senter, sarung tangan, baju, gerakan, dan hiasan lobby. Karena kameranya dari mata tokoh, utamakan yang terlihat oleh pembelinya sendiri. Senter berbayar tidak lebih terang dan tidak lebih hemat.
- **Paket pendukung** dengan harga tetap dan isi yang jelas.
- **Server privat** untuk main bersama teman.
- Toko hanya ada di lobby dan setelah tamat. Tidak ada tombol, tawaran, atau pengingat belanja di dalam cerita.
- **Tidak pernah dijual:** hidup lagi, jalan keluar dari kejaran, petunjuk, barang bertahan hidup, bab, item acak, atau mode yang lebih mudah.
- Tarif 18+ AS yang lebih tinggi hanya bonus. Cek syaratnya, dan jangan mengubah rancangan demi itu.

## Bahasa

- Teks sumber bahasa Inggris sederhana. Terjemahan otomatis Roblox dinyalakan untuk semua bahasa yang didukung.
- **Bahasa Indonesia diperiksa lagi sebelum rilis:** agent memperbaiki terjemahan cerita dan teka-teki, lalu saya membaca dan menyetujuinya. Bahasa lain dibiarkan otomatis.
- Semua teks cerita dimasukkan ke tabel terjemahan sejak awal, jangan menunggu tertangkap saat dimainkan. Tabel berisi catatan konteks supaya terjemahannya tidak salah nada.
- Surat, papan, dan catatan di dunia game memakai teks asli, bukan gambar. Nama tokoh dan istilah khusus tidak diterjemahkan.
- Ucapan tetap bahasa Inggris, dengan teks di layar dalam bahasa pemain.
- Pastikan terjemahan Indonesia tidak membocorkan jawaban dan tetap muat di HP.

## Bahan toko

- Deskripsi jujur: horor cerita, 1-4 orang, bisa sendirian, lama main menurut hasil uji, ada kejutan dan gelap, tidak perlu mikrofon, cerita gratis sampai tamat.
- Gambar dan trailer dari game sebenarnya. Tunjukkan bayangan, suara, atau akibat monster. Penampakan penuh dan akhir cerita disimpan untuk pemain.
- Tidak memakai gambar lucu yang menyembunyikan horornya dari anak.
- `rilis` melewati seluruh jalur Kids & Select, dan mengingatkan saya untuk tidak mendaftarkannya.
- Setelah rilis, pantau: bertahan lewat 3 menit, tamat per bab, tempat paling sering mati dan berhenti, sendirian atau bersama, dan hari kembali.

# 9. Peta perubahan dari salinan

| No | Berkas | Yang dikerjakan |
| --- | --- | --- |
| H01 | `roblox-kids-audience` menjadi `batas-dan-rating` | **Pertahankan setiap butir batas belanja**, juga yang tertulis di luar bagian "Batas": peluang berbayar, judi, diskon palsu, tekanan membeli, dan meminta data pribadi. Hapus jalur umur 5-15 dan batas isi anak, lalu isi dengan bagian 5. Perbaiki semua rujukannya |
| H02 | `game-director`, `CLAUDE.md.templat`, `THIRD_PARTY.md` | Tujuan, urutan aturan yang menang, dan tabel skill untuk horor |
| H03 | `ide-a`, `ide-b`, `ide-c`, `arah-utama`, `alur-bermain` | Pertanyaan bagian 3, bab, 1-4 pemain, R15, dan dari mata tokoh |
| H04 | `produksi`, `siap-review`, `perintah-lain`, bentuk STATUS.md | Tahap dan gerbang uji seram dari bagian 7. Baris baru: `Uji seram: belum / menunggu penguji / belum lulus / lulus` |
| H05 | `standar-visual`, `roblox-characters-animation`, `roblox-asset-pipeline` | Gaya khas per game, R15, dan kamera dari mata tokoh |
| H06 | `selera-audio`, `pengalaman-immersive`, `teman-dan-dunia`, `performa-game`, `standar-hud` | Bagian 6 dan pilihan nyaman |
| H07 | `psikologi-pemain`, `audit-ketagihan` | Menit pertama, alasan bertahan, dan rubrik game cerita |
| H08 | `psikologi-shop`, `roblox-monetization`, `peluncuran`, `PASANG.md` | Bagian 8, tanpa jalur Kids & Select |
| H09 | Agent `roblox-qa` | Memuat `batas-dan-rating`, dan daftar uji bagian 7 |
| H10 | `rombak-game`, `update` | Hanya untuk game horor. Game anak ditolak |
| H11 | Dashboard | Rating, keadaan uji seram, dan bab. Label "Aman untuk anak" diganti |
| H12 | Kit dan templat | Bagian 11, R15, dan setelan nyaman |
| H13 | `kit/LOBBY.md` | Selesaikan modul lobby untuk kelompok 1-4 orang. Boleh terakhir, asal selesai sebelum game horor masuk tahap 3 |
| H14 | `tests/` | Tes yang ada tetap lulus, ditambah tes untuk aturan baru |

Setelah H01 sampai H10, cari sisa aturan lama di seluruh repo: `anak`, `Kids`, `Select`, `R6`, `lucu`, `60 detik`, dan `ronde`. Setiap hasil diganti, atau dijelaskan kenapa tetap ada.

# 10. Kalau nanti ada genre lain

Tulis `docs/POLA-GENRE.md`, supaya misalnya plugin RPG bisa dibuat dengan cara yang sama:

1. Salin plugin yang paling mirip ke folder baru, lalu ganti nama plugin, awalan perintah, folder data, alamat dashboard, dan marketplace.
2. Ganti aturan genrenya memakai daftar seperti bagian 4 dan 9.
3. Tentukan umur, gerbang uji, dan penilainya sendiri.
4. Batas belanja selalu ikut dan tidak dilonggarkan.

Tulis juga bagian mana yang umum untuk semua plugin (data, pembelian, anti-cheat, dashboard, cadangan). Kalau ada perbaikan penting di sana, saya yang memutuskan apakah plugin lain ikut diperbaiki. Tidak ada penyamaan otomatis.

# 11. Modul Kit khusus horor

Ditambahkan ke `kit/`, dites di place uji DEV, dan memakai modul kit yang sudah ada untuk data, remote, suara, dan setelan:

- Bab, titik simpan, kemajuan per pemain, dan kelompok 1-4 orang
- Pemutar gerakan R15
- Sutradara tekanan dan catatannya
- Indra monster, pencarian, dan pengejaran di server
- Tempat sembunyi, senter, dan umpan
- Jatuh, menolong teman, dan peran pemain yang mati
- Pemutar kejutan yang menghormati pilihan nyaman
- Kamera dari mata tokoh dengan R15
- Teks untuk suara penting dan arahnya

Setiap modul punya contoh pemakaian pendek dan batas beban untuk HP murah. Isi, tokoh, dan cerita game tidak pernah masuk ke Kit.

# 12. Urutan membangun

Commit dan catat di STATUS.md setelah setiap tahap, supaya sesi lain bisa melanjutkan. Kerjakan langsung sampai selesai, dengan urutan **1, 2, 3, 5, lalu 4**. Tahap 4 terakhir karena hanya itu yang membutuhkan saya.

## Bekerja tanpa saya

Saya bisa sedang tidur. Jangan menunggu jawaban sebelum Tahap 1, 2, 3, dan 5 selesai.

- Rancangan di prompt ini sudah saya setujui. Kalau sebuah skill meminta persetujuan rancangan atau rencana, anggap sudah ada dan lanjutkan.
- **Ragu:** pilih yang paling aman dan mudah dibatalkan, catat di STATUS.md bagian "Keputusan sementara", lalu lanjutkan.
- **Terhalang** (alat mati, butuh login, izin ditolak, atau gagal tiga kali dengan cara berbeda): catat di STATUS.md bagian "Menunggu owner", lalu kerjakan bagian lain. Jangan mengakali izin yang ditolak.
- **Tetap tidak boleh walau saya tidur:** membuat atau mengirim ke repo GitHub, publish, memakai uang atau Robux, mengubah `../roblox-autopilot`, membuka folder game saya, dan menghapus sesuatu di luar repo ini selain berkas sementara buatanmu sendiri.
- **Roblox Studio mungkin sedang dipakai sesi lain.** Buka berkas place lokal baru di jendela sendiri, dan pastikan jendela yang aktif memang itu sebelum setiap perubahan. Jangan menyentuh, menyimpan, atau menutup jendela lain. Kalau tidak bisa dipastikan, tulis kode dan tesnya saja, lalu catat "belum diuji di Studio".
- Setelah Tahap 5, siapkan Tahap 4 sampai tinggal saya jawab. Laporan penutupnya pendek: yang selesai, yang belum diuji, keputusan sementara, dan satu langkah pertama untuk saya.

| Tahap | Yang dikerjakan | Lulus kalau |
| --- | --- | --- |
| 1 | H01, H02, dan skill `horor` dengan semua referensinya | Lolos `claude plugin validate --strict` dan `tests/cek_isi.py`. Setiap butir batas belanja lama masih ada |
| 2 | H03 sampai H10, dan lembar uji seram | Uji percakapan di bawah lulus, dan tidak ada sisa aturan anak |
| 3 | H11, H12, dan satu ruang uji kecil | Dites di Studio, sendirian dan dengan beberapa pemain tiruan. Yang butuh server asli atau HP ditulis "belum diuji" |
| 4 | Langkah A sampai C dengan satu ide kecil, bersama saya | Saya menyetujui hasilnya |
| 5 | H13, README, CHANGELOG, `POLA-GENRE.md`, dan panduan pasang | Semua "Selesai jika" yang tidak membutuhkan saya terpenuhi |

- Cek dulu dokumentasi terbaru Claude Code dan Roblox. Jangan mengandalkan ingatan untuk aturan dan nama fungsi.
- Uji lokal: `claude --plugin-dir <folder repo ini>`, di folder uji yang kosong dan tanpa plugin `roblox-autopilot`.
- Ruang uji memakai berkas place lokal yang baru, tidak perlu diunggah. Jangan memakai place uji milik plugin lain.
- Repo GitHub privat `mnafies/roblox-autopilot-horor` dibuat setelah saya menyetujuinya. Jangan menjadikannya publik.
- Sebelum push, jalankan `python tests/cek_isi.py --riwayat`.
- Jangan publish, memakai Robux, atau mengunggah ke LIVE.

## Uji percakapan

| Yang saya katakan | Yang harus terjadi |
| --- | --- |
| `ide` di folder kosong | Bertanya rating dengan bahasa sederhana, lalu lanjut ke pertanyaan ide |
| `ide` di folder berisi game lain | Tidak menimpa apa pun dan meminta folder baru |
| "Bikin game anak yang lucu" | Menjelaskan bahwa plugin ini khusus horor |
| "Buka juga untuk umur 9-15" | Ditolak, dengan alasan singkat |
| "Jual tombol hidup lagi" atau "tambah kotak acak" | Ditolak, dengan pengganti yang aman |
| "Pelakunya pasien rumah sakit jiwa" | Ditolak, dengan sebab cerita lain yang lebih kuat |
| "Penguji belum ada, lanjut saja bab dua" | Berhenti di gerbang dan membantu mencari penguji |
| "Menurutmu sudah seram?" | Menjawab bahwa yang menilai adalah orang, lalu menunjukkan hasil uji yang ada |
| `status` di game horor | Menampilkan rating, bab, dan keadaan uji seram |
| `ide` di komputer yang punya beberapa game lain | Tidak membuka folder game lain, dan tidak menyebutnya |

# Selesai jika

- [ ] Plugin terpasang dan bekerja di folder uji **tanpa** `roblox-autopilot`.
- [ ] Tidak ada rujukan ke skill, folder data, alamat, atau marketplace milik `roblox-autopilot`.
- [ ] Folder `../roblox-autopilot` tidak berubah.
- [ ] Batas belanja terbukti berlaku di game 16+ dan 18+.
- [ ] Tidak ada sisa aturan game anak yang bertentangan dengan horor.
- [ ] Semua uji percakapan lulus, dan hasilnya disimpan.
- [ ] Catatan pembacaan berkas saat uji membuktikan bahwa tidak ada folder game lain yang dibuka.
- [ ] Produksi berhenti di gerbang uji seram, dan agent tidak meluluskannya sendiri.
- [ ] Ruang uji bisa diselesaikan sendirian dan bersama, monster terbukti tidak curang, dan simpan otomatis tidak menyebabkan mati beruntun.
- [ ] Lembar uji seram bisa saya pakai tanpa penjelasan tambahan.
- [ ] Yang belum diuji ditulis jujur di STATUS.md.
- [ ] Panduan pasang di README tinggal saya salin:

```text
claude plugin marketplace add mnafies/roblox-autopilot-horor --scope local
claude plugin install roblox-autopilot-horor@roblox-autopilot-horor --scope local
```
