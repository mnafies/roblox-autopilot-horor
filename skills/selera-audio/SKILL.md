---
name: selera-audio
description: Selera musik dan efek suara. Tema, lapisan, variasi SFX, mixing, LUFS, loop mulus, prioritas suara.
user-invocable: false
---

# Selera audio

Semua dibuat di SoundCraft dan diputar dengan Audio API. Pemasangan di Roblox ada di `roblox-audio`. Sumber, kekuatan bukti, dan angka yang masih tebakan ada di [bukti](references/bukti.md).

## Tema musik

- Satu motif pendek yang mudah disenandungkan, lalu divariasikan untuk menu, permainan, tegang, dan menang.
- Loop 1-2 menit. Setelah sekitar tiga putaran, turunkan ke senyap atau hilangkan melodinya. Lagu yang sama tidak diputar dua kali berturut-turut.
- Musik kemenangan dan barang istimewa berupa potongan 2-5 detik dengan nada dasar yang sama, di atas musik yang sedang berjalan.

## Lapisan musik

- Mulai dengan dua lapisan: tenang dan seru. Semua lapisan punya tempo, nada dasar, dan panjang yang sama, dan enak didengar sendiri maupun bersama.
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
- Acak nada sekitar 5% dan volume 1-2 dB. Untuk combo, naikkan satu semitone (x1,06) tiap langkah.
- Susun tiap suara dari serangan, badan, dan ekor. Variasikan per lapisan supaya hasilnya jauh lebih banyak daripada jumlah berkasnya.
- Suara hadiah, bahaya, dan tombol bisa dibedakan tanpa melihat layar.

## Mixing

- Seluruh game sekitar **-17 LUFS** (rentang -16 sampai -18), puncak tidak lebih dari **-1 dBTP**, diukur dari rekaman permainan yang panjang. Pastikan dulu apakah puncak yang dilaporkan SoundCraft itu true peak. Kalau hanya puncak sampel, sisakan jarak lebih.
- Urutan jelas: info penting dan aksi pemain, lalu musik, lalu suasana. Musik turun sedikit saat ada kejadian besar lewat `AudioCompressor` dengan `Sidechain`.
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

## Nyaman untuk anak

- Tidak ada suara keras mendadak. Lunakkan serangannya di berkas aslinya, karena limiter hanya membatasi puncak.
- Volume musik dan efek terpisah, dengan pilihan bisu.

## Sebelum diterima

- Ukur volume, clipping, dan loop, lalu catat angkanya di AUDIO.md.
- Dengarkan di dalam game bersama efeknya, bukan hanya di SoundCraft.
- Tandai "belum didengar manusia" sampai owner mendengarkannya.
