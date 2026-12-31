# Bukti dan angka audio

Dikumpulkan 2026-12-31. Kekuatan: **S** standar resmi, **R** dokumentasi atau staf Roblox, **P** praktik umum, **O** pendapat. Belum ada yang diuji di Studio.

| Aturan | Kekuatan | Sumber |
| --- | --- | --- |
| Satu motif dipakai di 13+ lagu Undertale | O | [Undertale](https://www.gamedeveloper.com/audio/an-examination-of-leitmotifs-and-their-use-to-shape-narrative-in-undertale---part-1-of-2) |
| Loop 1-2 menit, 3-5 kali terasa berulang | O | [Rethinking the loop](https://www.gamedeveloper.com/audio/rethinking-the-audio-loop-in-games) |
| Potongan 2-5 detik, dua lapisan cukup, pudar 2 detik | O | [Abratabia](https://www.abratabia.com/web-game-audio/dynamic-game-music.php) |
| Lapisan sama tempo, nada, dan panjang | P | [Mojokid](https://mojokid.com/adaptive-music-in-games/) |
| `Play(atTime)` tepat terhadap `GetMixerTime()` | R | [AudioPlayer](https://create.roblox.com/docs/reference/engine/classes/AudioPlayer.md), [SoundService](https://create.roblox.com/docs/reference/engine/classes/SoundService.md), [utas staf](https://devforum.roblox.com/t/some-looped-audios-make-a-repeating-popping-noise/4751982) |
| 4 variasi per permukaan, nada 5% | O | [Lowbit](https://lowbitlab.github.io/footstep-sounds/) |
| Combo naik satu semitone | O | [Pitch shifting](https://www.gamedeveloper.com/audio/the-power-of-pitch-shifting) |
| 4 bagian x 3 versi = 81 hasil | P | [Procedural design](https://www.asoundeffect.com/procedural-game-sound-design) |
| -18 ±2 LUFS, -1 dBTP, diukur 30 menit atau lebih | S (Sony, 2013) | [ASWG-R001](http://gameaudiopodcast.com/ASWG-R001.pdf) |
| -16 ±2 LUFS untuk game HP | P (2015) | [GANG](https://www.audiogang.org/wp-content/uploads/2015/04/IESD-Mix-Ref-Levels-v03.02.pdf) |
| -23 LUFS untuk siaran, bukan patokan game HP | S | [EBU R 128](https://tech.ebu.ch/docs/r/r128-2014.pdf) |
| `Sidechain`: attack 0,0001-0,5 detik, release 0,01-5 detik, rasio 1-50 | R | [AudioCompressor](https://create.roblox.com/docs/reference/engine/classes/AudioCompressor.md) |
| Turun 6-12 dB terasa lembut, attack 10 ms, release 200 ms atau 500-1500 ms | O (alat siaran) | [Vindral](https://composer-docs.vindral.com/operators/operators-sidechain-ducking.html) |
| 500 Hz-4 kHz membawa mix di speaker HP | P | [Sound on Sound](https://www.soundonsound.com/techniques/mixing-mobile) |
| Sediakan pilihan mono | P | [Xbox XAG 105](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/105) |
| Potong di titik nol, hindari MP3 | O | [Perfect loops](https://devforum.roblox.com/t/creating-perfect-audio-loops/2849057) |
| Jarak bawaan emitter 4-10.000 stud | R | [AudioEmitter](https://create.roblox.com/docs/reference/engine/classes/AudioEmitter.md) |
| Urutan prioritas suara | P | [Splice](https://splice.com/blog/dynamic-game-audio-mix/) |
| 80 dB maksimal 40 jam seminggu | S | [WHO](https://www.who.int/news-room/questions-and-answers/item/deafness-and-hearing-loss-safe-listening), [AIHA](https://www.aiha.org/news/250313-new-standard-sets-sound-level-guidelines-for-video-game-consoles) |
| Volume terpisah per jenis suara | S | [WHO-ITU](https://www.who.int/news/item/28-02-2025-new-who-and-itu-standard-aims-to-prevent-hearing-loss-among-gamers) |
| `Sound`, `SoundGroup`, `SoundEffect` tidak dianjurkan lagi | R | [Audio objects](https://create.roblox.com/docs/audio/objects.md) |

**Batas unggah** ([Audio assets](https://create.roblox.com/docs/audio/assets.md), 18-12-2026): MP3, OGG, WAV, atau FLAC, di bawah 20 MB dan 7 menit, sampai 48 kHz. Jatah 30 hari: 2.000 kalau identitas terverifikasi, 100 kalau tidak. Unggahan awalnya privat. WAV stereo 48 kHz 24-bit mencapai 20 MB di sekitar 70 detik, jadi pakai FLAC untuk musik.

## Tebakan awal, setel dengan telinga

- Motif 4-8 nada. Suasana tidak memakai tempo yang terasa, supaya pemain tidak bisa menghitung kapan sesuatu terjadi.
- Terhadap efek utama: musik -6 sampai -9 dB, suasana -12 sampai -18 dB.
- Musik turun 3-6 dB saat efek besar. Volume acak 1-2 dB.
- 16-24 suara bersamaan di HP, 2-4 per jenis.
- -18 LUFS memenuhi dua anjuran di atas dan menyisakan ruang untuk kejutan. Itu pilihan, bukan standar.

## Belum bisa dipastikan

- Roblox tidak mendokumentasikan batas jumlah suara, prioritas suara, atau jeda tambahan setelah unggah.
- Isi lengkap standar ITU H.872 tidak bisa dibuka.
