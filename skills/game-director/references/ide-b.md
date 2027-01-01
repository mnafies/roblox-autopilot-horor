# Langkah B: pilih arah (persetujuan 1)

**Mulai hanya kalau baris "Dibenarkan owner pada" di `docs/studio/HARAPAN.md` sudah berisi tanggal.** Kalau masih "belum", kembali ke [langkah A](ide-a.md): lanjutkan pertanyaannya, atau kirim ringkasannya dan tunggu jawaban owner. Jangan menyiapkan arah, judul, atau gambar dulu.

Bahannya dikerjakan dan diperiksa subagent menurut [tim-agent](tim-agent.md). Tabel ciri khas, inti takut, dan percakapan dengan owner tetap dikerjakan director.

Buat 3-5 pilihan, diberi nama A sampai E, dalam dua putaran. Owner menjawab di akhir tiap putaran:

1. **Putaran gambar konsep:** satu gambar sederhana per pilihan, supaya owner bisa menilai arahnya dengan melihat.
2. **Putaran lengkap:** logo, UI, animasi, musik, dan isi lainnya, hanya untuk pilihan yang owner teruskan.

## Putaran 1: gambar konsep

1. **Isi tabel ciri khas** di `docs/studio/pilihan/ciri-khas.md`. Tiap pilihan punya dunia, palet, cahaya, dan bentuk khas sendiri:

   | Baris | Dunia | Palet: warna utama dan kodenya | Cahaya: waktu, langit, bayangan | Bentuk khas |
   | --- | --- | --- | --- | --- |

   - Barisnya hanya pilihan-pilihan ini. Game owner yang lain tidak dibaca dan tidak dibandingkan, sesuai "Satu game, satu folder" di `game-director/SKILL.md`.
   - Bandingkan tiap pilihan dengan pilihan lain, kolom demi kolom. Kalau ada kolom yang mirip, ganti ciri pilihan itu. Warna utama yang sama, waktu dan warna langit yang sama, atau bentuk yang sama dengan nama lain dihitung mirip.
2. **Tulis inti takut tiap pilihan** di bawah tabelnya: siapa tokohnya, apa rahasianya dalam satu kalimat, monster atau ancamannya beserta satu aturannya, dan satu momen yang akan diceritakan pemain. Dua pilihan dengan rahasia atau ancaman yang mirip berarti salah satunya diganti.
3. **Cocokkan dengan HARAPAN.md** menurut "Pencocokan harapan" di bawah, dan perbaiki pilihan yang tidak sesuai.
4. **Buat satu gambar konsep per pilihan** di Blender dari bentuk sederhana, atau di VectorCraft kalau Blender tidak bisa dipakai. Ukuran dan sudut pandangnya sama untuk semua pilihan: **dari mata tokoh**, dengan tangan dan alat yang ia pegang, di tempat, cahaya, dan bentuk khas pilihan itu, saat rasa cemasnya mulai terasa. Monsternya cukup berupa jejak, bayangan, atau akibatnya. Belum perlu detail, tetapi harus tetap terbaca dalam ukuran kecil.
5. **Lihat semua gambarnya berdampingan** dalam ukuran kecil. Kalau dua pilihan terlihat seperti satu game, atau ada yang tidak cocok dengan harapan, perbaiki dulu.
6. **Tunjukkan ke owner** di `docs/studio/pilihan/index.html`, dengan gambar-gambar itu berdampingan di bagian paling atas. Isi pesannya:
   - Tiap pilihan dijelaskan dalam 2-4 kalimat sehari-hari: apa yang terlihat, apa yang dilakukan pemain, dan apa bedanya dari yang lain. Tanpa kode warna dan istilah teknis. Tabelnya tetap di berkas kerja.
   - Inti takut tiap pilihan dalam satu kalimat, tanpa membocorkan akhirnya kalau owner ingin dikejutkan juga.
   - Satu daftar pendek "Sama di semua pilihan", berisi semua butir "Harus ada" dan "Tidak boleh ada" dari HARAPAN.md, juga yang terasa sudah jelas, misalnya tempat bermainnya.
   - Untuk pilihan kejutan, bagian yang menyimpang dan alasannya.
   - Katakan bahwa ini gambar kasar untuk memilih arah, bukan hasil akhir, dan namanya masih sementara.
   - Tanyakan mana yang diteruskan (semua, sebagian, atau satu) dan apa yang ingin diubah.
7. **Akhiri giliran dan tunggu jawabannya.** Catat di STATUS.md: "gambar konsep ditunjukkan, menunggu owner". Judul, logo, UI, animasi, dan musik belum dibuat. Tabel atau teks tidak bisa menggantikan gambarnya. Kalau tidak ada alat yang bisa menggambar, itu hambatan: katakan ke owner.

Kalau owner meminta perubahan, perbarui tabel, pencocokan, dan gambarnya, lalu tunjukkan lagi. Kalau tidak ada yang cocok, tanyakan apa yang kurang, lalu buat arah baru. Setelah owner menjawab mana yang diteruskan, catat di STATUS.md dan KEPUTUSAN.md, lalu kerjakan putaran 2. Ini belum persetujuan 1.

## Pencocokan harapan

Dikerjakan sebelum usulan apa pun ditunjukkan ke owner, di kedua putaran, dan setiap kali isi pilihan berubah.

1. Kesepakatan yang muncul di percakapan setelah ringkasan disetujui ditulis dulu ke HARAPAN.md, supaya tidak hilang.
2. Isi `docs/studio/pilihan/cocok-harapan.md`: satu baris untuk **setiap** butir di HARAPAN.md, dan satu kolom untuk tiap pilihan. Isi selnya bagian konkret yang memenuhinya, misalnya "tas punggung lebar untuk satu orang". Kata "ya" atau "sesuai" saja dihitung kosong.
3. Sel yang kosong, kabur, atau bertentangan berarti pilihannya diperbaiki, bukan penjelasannya. Ulangi sampai semua sel terisi.
4. Pilihan kejutan juga memenuhi semua butir "Harus ada" dan "Tidak boleh ada". Yang boleh menyimpang hanya butir lain, dan penyimpangannya disebut terang ke owner.
5. Baca lagi teks dan gambar yang akan owner lihat. Isi tiap sel harus tampak di sana, bukan hanya di berkas ini.

## Putaran 2: pilihan lengkap (persetujuan 1)

Lengkapi halaman yang sama untuk pilihan yang owner teruskan. Bagian atas tetap berisi perbandingan berdampingan dengan gambarnya. Tiap pilihan bisa dibuka untuk melihat isinya, dengan susunan yang sama supaya mudah dibandingkan:

| Bagian | Yang ditampilkan |
| --- | --- |
| Judul | Satu judul utama dengan logo sederhana, dan dua judul cadangan |
| Gameplay inti | Satu kalimat, tiga pilar, core loop dalam tiga langkah, dan patokan di `arah-utama.md` yang diubah beserta alasannya |
| Cerita | Satu halaman cerita dan tangga misteri 5-6 bab menurut `cerita-dan-bab.md` milik skill `horor` |
| Ancaman | Janji monster satu halaman, dan beda rasanya saat sendirian dan bersama |
| Fitur | Daftar fitur utama: apa yang dilakukan pemain dan kenapa seru |
| Alur bermain | Dari lobby sampai akhir bab dalam satu baris menurut [alur-bermain](alur-bermain.md), dan yang terjadi saat pemain sendirian |
| Skenario | 10-15 menit pertama dalam 4-6 panel gambar, dengan grafik tegangnya |
| Adegan utama | Gambar konsep yang sudah dirapikan, dari mata tokoh, dengan suara suasana yang bisa diputar, serta tiga unsur andalannya |
| Aset utama | Satu sampai tiga aset andalan di samping avatar R15 |
| Art style | Warna, karakter, lingkungan, dan cahaya |
| Efek dan gerak | Satu dari tiga momen yang diingat, dan tiga gerakan tangan yang dipakai berkomunikasi, sebagai **animasi pendek yang bergerak** |
| Level | Denah sederhana tempat bab satu, dengan jalur pemain, jalur monster, dan ruang amannya |
| UI/UX | HUD, menu utama, pilihan nyaman, lobby, dan shop, **yang bisa diklik**, dalam ukuran HP, ditambah satu gambar HUD versi PC dan gamepad dengan info tombolnya |
| Audio | Suasana 15-30 detik, suara khas monster, dan dua efek suara inti **yang bisa diputar** |
| Pemain dan shop | Rating, kenapa pemain ingin lanjut ke bab berikutnya, satu alasan kembali setelah tamat, apa yang dijual, dan contoh harga |
| Teknis | Platform, gambaran arsitektur, beban di HP murah, celah cheat utama dan pencegahannya, alat dan kode pihak luar, risiko terbesar |
| Rencana produksi | Siapa, kapan, berapa, seperti dijelaskan di bawah |

**Usulan ini sudah dibuat dengan alat yang sama seperti produksi**, lewat MCP, bukan gambar seadanya:

| Yang owner lihat | Dibuat dengan |
| --- | --- |
| Logo judul dan ikon | VectorCraft |
| HUD, menu, dan shop yang bisa diklik | FigCraft, diekspor sebagai prototipe HTML |
| Adegan utama, aset utama, dan gerakan tangan R15 | Blender, dengan SolidCraft bila perlu |
| Momen yang diingat, bergerak | EffectCraft, digabung dengan render Blender |
| Suasana, suara monster, dan efek suara | SoundCraft, dengan bunyi benda nyata dari `suara` |
| Panel skenario, denah, dan perapian gambar | VectorCraft dan PhotoCraft |

- Tiap pilihan punya palet sendiri, dan semua alat memakainya, supaya UI, aset, dan efeknya terasa dari satu game.
- MaterialCraft, TextureCraft, dan FilmCraft baru dipakai setelah pilihan ditetapkan, kecuali kalau dibutuhkan untuk menunjukkan ciri khas pilihan itu.
- Semua digabung ke satu halaman HTML. Sebelum ditunjukkan ke owner, buka di browser, klik semua alur UI, putar semua audio, dan pastikan tidak ada yang rusak.
- Berkas sumbernya disimpan. Milik pilihan yang menang dilanjutkan di langkah C dan produksi, bukan dibuat ulang dari nol.

**Rencana produksi** menjawab tiga hal:

- **Siapa:** apa yang dikerjakan agent, dan apa yang harus owner lakukan sendiri.
- **Kapan:** urutan tahap dan hasil tiap tahap. Perkiraan waktu memakai kecepatan kerja agent, bukan tim manusia, dan sebutkan dasarnya. Kalau belum ada dasar, tulis kecil, sedang, atau besar. Jangan mengarang tanggal.
- **Berapa:** jumlah bab, tempat, aset, layar, dan suara, serta biaya Robux atau uang kalau ada.

Aturannya:

- Kedua aturan di atas, ciri khas dan pencocokan harapan, tetap berlaku untuk isi yang baru ditambahkan. Daftar "Sama di semua pilihan" juga tetap ada di halaman.
- Pilihan harus benar-benar berbeda dalam cara main, cerita, atau suasana, bukan hanya beda warna.
- Semua pilihan harus lolos batas di `batas-dan-rating` dan bisa diselesaikan. Semuanya harus sesuai HARAPAN.md, dibuktikan dengan pencocokan harapan. Jangan masukkan pilihan pengisi.
- Tidak ada pilihan yang meniru tokoh, cerita, atau monster milik game atau film lain.
- Semua pilihan adalah versi berbeda dari ide owner. Satu di antaranya, dan hanya satu, adalah **pilihan kejutan**: lebih berani dari ide awal owner, tetapi tetap mengejar rasa yang owner cari. Beri label "Kejutan", lalu sebutkan bagian mana yang menyimpang dari jawaban owner dan kenapa itu layak dicoba.
- **Judul ditetapkan di putaran 2**, bersama pilihan owner. Judul harus pendek, mudah diucapkan dan dicari, menunjukkan bahwa ini horor tanpa kata kasar, orisinal, dan belum dipakai game lain di Roblox. Cek dulu lewat pencarian. Setelah dipilih, jangan diganti-ganti.
- Director memberi satu rekomendasi beserta alasannya. Pilihan kejutan boleh direkomendasikan kalau memang paling kuat.
- Isinya singkat dan mengutamakan gambar. Tujuannya supaya owner bisa memilih, jadi dokumen lengkap baru ditulis untuk pilihan yang menang.
- Owner cukup menjawab "B", atau campuran seperti "B dengan UI dari D". Untuk campuran, tunjukkan dulu kalau ada bagian yang tidak cocok, beserta cara menyatukannya.
- Kalau owner hanya meneruskan satu pilihan di putaran 1, lengkapi satu itu saja, lalu minta persetujuannya.
- Kalau tidak ada yang cocok, tanyakan apa yang kurang, lalu buat pilihan baru mulai dari putaran 1.
- Yang tidak dipilih disimpan di `docs/studio/pilihan/` dan tidak dikerjakan lebih jauh.
- Pilihan di langkah B dibuat ringan: adegan dari potongan yang dipakai ulang, dan UI sebagai rancangan FigCraft yang bisa diklik, belum aset final. Denah dan panel skenario cukup berupa sketsa 2D. Prototipe yang bisa dimainkan di Studio hanya dibuat untuk pilihan yang menang.
- Halamannya `docs/studio/pilihan/index.html` sejak dibuat. Buka untuk owner lewat dashboard dengan `--halaman rancangan` (`perintah-lain.md`). Berkasnya tetap harus bisa dibuka sendiri. Setelah owner memilih, catat persetujuan 1 di STATUS.md dan KEPUTUSAN.md.
