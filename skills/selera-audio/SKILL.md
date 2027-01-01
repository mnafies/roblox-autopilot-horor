---
name: selera-audio
description: Selera suara horor. Suasana, suara monster, kejutan, musik, variasi SFX, mixing, LUFS, loop mulus, prioritas.
user-invocable: false
---

# Selera audio

Ucapan tokoh dan efek suara alami dibuat dengan alat `suara` bawaan plugin. Musik, suasana, pelapisan, dan penyamaan volume dikerjakan di SoundCraft. Semuanya diputar dengan Audio API. Cara memakai alat `suara` ada di [alat-suara](references/alat-suara.md), dibaca sebelum membuat ucapan atau efek pertama. Pemasangan di Roblox ada di `roblox-audio`. Kapan suara dipakai untuk menakuti, keempat keadaan suara monster, dan kapan harus sunyi ada di `suara-cahaya-kamera.md` milik skill `horor`. Sumber, kekuatan bukti, dan angka yang masih tebakan ada di [bukti](references/bukti.md).

## Suasana dan musik

- **Suasana dulu, musik belakangan.** Tiap daerah punya satu lapis dasar (udara, listrik, angin) dan beberapa bunyi kecil yang muncul acak dari tempat yang masuk akal.
- Satu motif pendek milik cerita, misalnya lagu kotak musik, yang kembali dengan bentuk berbeda: utuh, terpotong, lalu lengkap di akhir.
- Musik jarang. Kebanyakan waktu hanya suasana. Musik ruang aman selalu sama, supaya pemain langsung merasa lega.
- Loop 1-2 menit. Setelah sekitar tiga putaran, turunkan ke senyap atau hilangkan melodinya.

## Lapisan musik

- Mulai dengan dua lapisan: tenang dan dikejar. Semua lapisan punya tempo, nada dasar, dan panjang yang sama, dan enak didengar sendiri maupun bersama.
- Pudar 2-3 detik. Tunggu 1-3 detik di keadaan baru sebelum berpindah, supaya tidak bolak-balik.
- Mulai semua lapisan sekaligus dengan jam mixer, lalu ubah hanya volume `AudioFader`-nya. Tunggu semuanya siap (`IsReady`) dulu:

  ```luau
  local t = SoundService:GetMixerTime() + 0.1
  calm:Play(t)
  intense:Play(t)
  ```

- Jam mixer berbeda di tiap perangkat, jadi tidak bisa menyamakan musik antarpemain.

## Efek suara

- Aksi yang sering terdengar punya minimal 4 variasi dengan volume yang sama. Yang terakhir diputar tidak langsung diulang.
- Acak nada sekitar 5% dan volume 1-2 dB.
- **Bunyi benda nyata** (pintu tua, engsel berkarat, kayu, rantai, air, kaca) dibuat dengan `suara`, dari penjelasan yang rinci. Bunyi buatan, seperti nada tanda bahaya dan menu, dibuat di SoundCraft.
- Susun tiap suara dari serangan, badan, dan ekor. Variasikan per lapisan supaya hasilnya jauh lebih banyak daripada jumlah berkasnya.
- Suara jalan aman, bahaya, dan benda yang bisa dipakai bisa dibedakan tanpa melihat layar.
- Langkah kaki, pintu, dan napas direkam atau dibuat paling rapi, karena paling sering terdengar dan memberi tahu pemain seberapa berisik dirinya.

## Suara tokoh

Ucapan dan narasi ada dalam bahasa Inggris dan Indonesia. Pemain mendengar bahasa pilihannya, dan teksnya selalu ada di layar.

- **Sedikit dan pendek.** Satu ucapan paling lama sekitar 6 detik, satu pikiran. Isinya hal yang tidak bisa dilihat: ingatan, keraguan, suara dari balik pintu. Jangan menjelaskan yang sudah terlihat.
- **Nadanya lemas dan ketakutan, tidak pernah ceria.** Semua tokoh terdengar kehabisan tenaga: pelan, gemetar, napas pendek, sering berhenti di tengah kalimat. Berlaku untuk kedua bahasa, juga untuk radio, pesan rekaman, kenangan, dan tokoh yang ramah. Tidak ada tawa riang, sapaan bersemangat, atau nada iklan. Lega pun terdengar lelah. Tulis nadanya di samping tiap ucapan, dan tulis ulang kalimat yang hanya cocok diucapkan dengan gembira.
- **Lemas bukan berarti rekamannya pelan.** Direkam atau dibuat dengan volume normal. Bisikan yang dikeraskan belakangan membawa desis.
- **Orang Indonesia, bukan Melayu.** Ucapan Indonesia ditulis dengan bahasa sehari-hari: denger, matiin, bukain, nggak. Kata baku seperti "dengar" dan "matikan" sama dengan bahasa Melayu, dan logatnya ikut terdengar ke sana. Teks di layar sama dengan yang diucapkan.
- **Tidak menutupi monster.** Ucapan ditaruh di saat tenang. Waktu dikejar, kit menahannya sampai selesai, kecuali yang ditandai `urgent` (satu atau dua kata).
- **Dari tempatnya.** Radio, telepon, dan suara di balik pintu berasal dari bendanya. Hanya pikiran tokoh yang terdengar di kepala.
- **Sumbernya dipilih owner:** alat `suara` (disarankan, gratis dan boleh komersial), orang yang merekam sendiri, atau pengisi suara yang dibayar. Simpan bukti izinnya di `art-source/suara/`. Untuk alat `suara`, buktinya `SUMBER.jsonl` yang ditulisnya sendiri. Suara orang sungguhan tidak pernah ditiru, dan anak tidak diminta mengisi suara.
- **Suara sementara** (`draft`) dibacakan Roblox, hanya dalam bahasa Inggris, karena Roblox belum punya suara Indonesia. Dipakai untuk mengatur waktunya, dan tidak ikut rilis. Selama rekaman Indonesia belum ada, pemain Indonesia mendengar yang Inggris dengan teks Indonesia.
- **Rekaman orang:** ruang sunyi, mulut sekitar sejengkal dari mikrofon, tiga kali tiap kalimat. Lalu di SoundCraft: potong sunyi di awal dan akhir, buang dengung, samakan kerasnya antarkalimat dan antarbahasa (beda paling banyak 1 LU), ekspor mono 48 kHz. Gema ruang dan efek radio sama di kedua bahasa.
- Catat tiap ucapan di tabel AUDIO.md. `seconds` di `GameConfig.lines` diisi panjang rekaman yang **terlama**, supaya satu kelompok tetap serempak.
- Roblox membatasi unggahan audio: 2.000 berkas per 30 hari kalau identitas akun sudah diverifikasi, 100 kalau belum. Hitung dulu sebelum mengunggah.

## Mixing

- Seluruh game sekitar **-18 LUFS** (rentang -16 sampai -20, supaya ada ruang untuk sunyi dan puncak), puncak tidak lebih dari **-1 dBTP**, diukur dari rekaman permainan yang panjang. Pastikan dulu apakah puncak yang dilaporkan SoundCraft itu true peak. Kalau hanya puncak sampel, sisakan jarak lebih.
- Urutan jelas: info penting dan aksi pemain, lalu suara monster, lalu suasana, lalu musik. Musik turun sedikit saat ada kejadian besar lewat `AudioCompressor` dengan `Sidechain`.
- Speaker HP hampir tidak mengeluarkan bas. Isi utama ada di 500 Hz-4 kHz, dan bas diberi harmonik supaya tetap terasa.
- Tetap utuh dalam mono. Tidak ada petunjuk penting yang hanya ada di satu sisi.
- `AudioLimiter` dipasang paling akhir sebagai pengaman.

## Loop mulus

- Potong saat kedua kanal melewati nol. Ekspor FLAC atau WAV 48 kHz, bukan MP3, karena MP3 menambah jeda.
- Ulangi dengan `Looping` atau `LoopRegion`, bukan dengan melompatkan `TimePosition`.
- Roblox mengubah format semua unggahan, jadi dengarkan sambungannya lagi di Studio setelah diunggah.

## Prioritas suara

- Urutan: musik dan info penting, suara pemain sendiri, lalu suara dunia yang jauh.
- Batasi jumlah suara bersamaan dan suara sejenis. Buang suara sekali main yang berlebih, dan jeda loop yang jauh.
- Tentukan jarak dengar tiap `AudioEmitter` sendiri, karena bawaannya sampai 10.000 stud.

## Suara kejutan

Suara keras mendadak hanya untuk kejutan yang tertulis di daftar kejutan GERAK.md.

- **Batas puncaknya:** loudness sesaat (short-term) paling tinggi -10 LUFS, dan paling jauh 10 LU di atas suasana sebelumnya (titik awal). Puncak tetap di bawah -1 dBTP. Kaget datang dari sunyi sebelumnya, bukan dari volume.
- Bagian kerasnya paling lama 0,7 detik, lalu cepat turun. Tidak ada nada tinggi yang menusuk telinga di atas 5 kHz.
- Lewat bus sendiri, supaya mengikuti **Scare volume** dan pilihan **Jump scares**. Setiap kejutan punya dua berkas: penuh, dan lembut yang naik dalam sekitar 0,6 detik.
- Ukur keduanya, lalu catat angkanya di AUDIO.md. Limiter hanya pengaman, jadi lunakkan di berkas aslinya.

Volume musik, efek, suasana, suara tokoh, dan kejutan terpisah, masing-masing bisa dibisukan.

## Sebelum diterima

- Ukur volume, clipping, dan loop, lalu catat angkanya di AUDIO.md.
- Dengarkan di dalam game bersama efeknya, bukan hanya di SoundCraft.
- Semua suara penting tetap terdengar di speaker HP dengan volume setengah.
- Tandai "belum didengar manusia" sampai owner mendengarkannya.
