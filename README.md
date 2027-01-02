# roblox-autopilot-horor

Plugin Claude Code dan Codex lokal khusus untuk membuat **game horor Roblox**, dari ide mentah sampai siap kamu review, lengkap dengan bahan peluncurannya. Kamu membawa ide, memilih, menyetujui, mencoba, dan merilis ke umum. Sisanya dikerjakan agent.

> **Status versi 0.8.0** di cabang pengembangan. Kit 1.6.0 dan produksi dialog masih perlu uji playback di DEV, HP fisik dan beberapa pemain. Baca [hasil dan batas uji](docs/SINEMA.md) sebelum memakai versi ini.

Hanya untuk horor dengan umur 16+ (Roblox menyebutnya "Restricted" mulai 18+). Plugin ini berdiri sendiri, dan tidak membaca game atau plugin lain.

| Yang membedakannya | Artinya untuk kamu |
| --- | --- |
| Cerita 5-6 bab, sendirian atau sampai 4 orang | Satu lobby kecil, lalu satu server untuk tiap kelompok |
| Gerbang uji seram | Produksi **berhenti** setelah bab pertama. Lanjut hanya kalau orang yang belum tahu gamenya benar-benar takut. Kamu yang mengajak mereka, agent yang menghitung |
| Tim agent | Satu director membagi pekerjaan. Setiap tugas dibuat satu agent, lalu diperiksa agent lain yang tidak ikut membuatnya |
| Monster yang jujur | Tidak pernah tahu tempat pemain yang tidak ia lihat atau dengar, dan selalu memberi tanda sebelum menyerang |
| Pilihan nyaman | Kejutan, kedip, guncangan, dan teks bisa diatur sebelum mulai |
| Dua bahasa | Pemain memilih Inggris atau Indonesia di awal. Suara dan takarir dapat diganti terpisah |
| Akting suara | Produksi lokal dua bahasa, beberapa take per kalimat, uji dengar dan ekspor ke kit |
| Batas belanja | Tidak ada shop di dalam cerita, tidak ada judi, dan tidak ada diskon palsu |

## Memakai dua platform

Untuk dashboard 0.8.0 gunakan [checkout pusat kendali](docs/PUSAT.md). Baca [panduan Windows Claude Code dan Codex](docs/LINTAS.md) untuk memasang cabang pengembangan, membuka game 0.6.0, dan berpindah sesi dengan aman. Langkah marketplace dan perintah slash berikut berlaku untuk Claude Code.

## Yang harus ada dulu di Claude Code

1. **Claude Code**, Git, dan `gh` yang sudah login ke akun yang punya akses ke repo ini (`gh auth login`, lalu `gh auth setup-git`).
2. **Superpowers.** Wajib. Di dalam Claude Code, ketik:

   ```text
   /plugin install superpowers@claude-plugins-official
   ```

3. **Python 3.9 atau lebih baru**, dengan perintah `python`, untuk dashboard, folder game baru, cadangan, dan skor audit. **Git LFS**, untuk berkas seni.
4. **Sebelas MCP** di bagian bawah halaman ini. Yang kedua belas, `suara`, ikut terpasang bersama plugin.

## Pasang, perbarui, copot

Baca [pengukuran dan anggaran](docs/EFISIENSI.md) untuk memakai batas proyek dan pemulihan tugas produksi.

Untuk mencoba cabang pengembangan gunakan [cara lokal](docs/SINEMA.md). Perintah berikut memasang versi marketplace.

Buat satu folder kosong untuk game horormu, dan buka terminal di sana. Salin dua baris ini:

```text
claude plugin marketplace add mnafies/roblox-autopilot-horor --scope local
claude plugin install roblox-autopilot-horor@roblox-autopilot-horor --scope local
```

Plugin hanya aktif di folder itu. Lalu:

1. Ketik `claude` di folder itu, dan setujui pertanyaan apakah foldernya kamu percaya. Sebelum disetujui, Claude Code mengabaikan daftar izinnya.
2. Ketik `/roblox-autopilot-horor:cek`. Agent memeriksa alat yang kurang, dan menyebutkan cara memasangnya.
3. Ketik `/roblox-autopilot-horor:ide`, lalu ceritakan idemu dengan bahasa biasa.

Kalau `roblox-autopilot` juga aktif di folder yang sama, `cek` dan `ide` meminta salah satunya dimatikan. Satu folder hanya untuk satu game.

**Sekali saja setelah memasang**, izinkan agent membaca berkas panduan plugin, supaya tidak bertanya terus. Di dalam Claude Code ketik `/permissions`, pilih Allow, lalu tambahkan aturan ini di setelan pengguna:

```text
Read(~/.claude/plugins/cache/roblox-autopilot-horor/**)
```

Jangan memakai `--scope project`. Cara itu membuat `.claude/settings.json` lebih dulu, sehingga daftar izin dari templat game tidak terpasang dan agent bertanya terus.

Perbarui, lalu buka sesi baru:

```text
claude plugin marketplace update roblox-autopilot-horor
claude plugin update roblox-autopilot-horor@roblox-autopilot-horor
```

Copot, dari terminal di folder itu:

```text
claude plugin uninstall roblox-autopilot-horor@roblox-autopilot-horor --scope local
```

**Hati-hati:** `claude plugin marketplace remove roblox-autopilot-horor` mencopot plugin dari semua folder, walaupun diberi `--scope local`. Jalankan hanya kalau plugin tidak dipakai lagi di folder mana pun.

Daftar game, dashboard, dan alat suara (sekitar 8,7 GB) ada di folder `.roblox-autopilot-horor` milik pengguna, dan tidak ikut tercopot. Matikan dashboard dulu kalau mau menghapusnya. Kalau hanya ingin mengosongkan disk, hapus folder `suara` di dalamnya.

## Sepuluh perintah

Buka Claude Code di folder game, lalu ketik salah satu. Kalimat biasa juga dikenali, misalnya "lanjutkan game-nya".

| Perintah | Kapan dipakai |
| --- | --- |
| `/roblox-autopilot-horor:ide` | Mulai game baru dari ide mentah, di folder kosong |
| `/roblox-autopilot-horor:buat` | Membangun game setelah rancangan kamu setujui, atau melanjutkan yang terputus |
| `/roblox-autopilot-horor:revisi` | Mengubah sesuatu setelah kamu mencobanya |
| `/roblox-autopilot-horor:rilis` | Memandu kamu memasang bahan dan publish |
| `/roblox-autopilot-horor:update` | Merencanakan isi baru untuk game yang sudah terbit |
| `/roblox-autopilot-horor:rombak` | Memperbaiki game yang sudah ada |
| `/roblox-autopilot-horor:dashboard` | Membuka halaman kemajuan di browser |
| `/roblox-autopilot-horor:status` | Melihat sudah sampai mana |
| `/roblox-autopilot-horor:cek` | Memeriksa alat, izin, dan setelan |
| `/roblox-autopilot-horor:uji` | Menguji bug, cheat, performa, HUD, shop, monster, isi, dan rating |

Urutan biasa: `cek`, `ide`, `buat`, `revisi`, `rilis`, `update`.

## Dashboard

**[Autopilot Studio · panduan Windows dan ponsel](docs/PUSAT.md)** mencakup 19 halaman proyek, kendali penjadwal, penilaian dialog, batas izin dan mode pantau privat. Mulai dari panduan ini untuk cabang feature/studio-command-center.

[Pratinjau desktop dan seluler](docs/PUSAT.md#pratinjau)

`/roblox-autopilot-horor:dashboard` membuka semua game kamu di `http://localhost:7980`. Simpan sebagai bookmark. Halamannya memperbarui diri sendiri, tanpa memakai token.

- **Tanpa Claude Code:** klik dua kali `Buka Dashboard.cmd` di folder `.roblox-autopilot-horor`, di folder pengguna kamu. Minta "buat pintasan dashboard di Desktop" kalau mau ikonnya di sana.
- **Catatan** yang kamu tulis di sana masuk ke `CATATAN.md`, lalu dikerjakan agent saat kamu memanggil `revisi`.
- **Aman:** hanya bisa dibuka dari komputer ini, dan hanya membaca folder game yang terdaftar.
- **Mematikan:** tombol di kiri bawah. Kalau tidak, dashboard tetap hidup sampai komputer dimatikan.
- **Port 7980 terpakai aplikasi lain:** agent menyebutkan alamat penggantinya.

## Kapan kamu harus menjawab

| Saat | Yang diminta |
| --- | --- |
| Awal `ide` | Menjawab pertanyaan satu per satu, lalu membenarkan ringkasan harapanmu |
| Setelah itu | Menilai gambar konsep terbaik dan memberi koreksi |
| **Persetujuan 1** | Memilih satu pilihan game yang sudah lengkap dengan logo, UI, animasi, dan musik, serta ringkasan bab dan alur bermainnya |
| **Persetujuan 2** | Menyetujui rancangan menyeluruh, termasuk semua UI dan aset, dan arah akting suara |
| **Gerbang uji seram** | Mengajak beberapa orang yang belum tahu gamenya bermain bab pertama, lalu menyerahkan lembar isiannya. Di sini produksi berhenti dan menunggumu |
| **Persetujuan 3** | Mencoba game jadi di HP dan PC |
| Selama `rombak` | Memilih seberapa besar perubahannya |
| Kapan saja | Login, izin, uang atau Robux, merilis ke umum, dan menghapus karyamu |

Di luar itu agent bekerja sendiri. Hanya director yang bertanya kepadamu, dan agent lain bekerja di latar. Agent tidak pernah merilis ke umum, memakai Robux, atau memposting.

## Mencoba dari HP saat kamu pergi

Setelah rancangan kamu setujui, agent membuka Studio, membuat game uji yang **privat** di akunmu, menyambungkan kodenya, dan mengirim versi baru setiap ada yang bisa dicoba. Kamu membukanya di HP lewat tautan yang ia tulis, dengan akun Roblox yang sama. Orang lain tidak bisa masuk.

Sebelum pergi, hanya di Windows:

1. Login di Roblox Studio.
2. Matikan mode tidur dan kunci layar otomatis. Jangan mengunci layar, dan biarkan monitornya menyala (boleh diredupkan).
3. Biarkan mouse dan keyboard. Agent memakai mouse sungguhan, dan menunggu kalau komputernya sedang kamu pakai.

## Model dan effort yang disarankan

Titik mulai, belum diukur di proyek nyata. Cara kerja dengan tim agent memakai kuota lebih banyak daripada satu agent, karena setiap tugas juga diperiksa.

| Pekerjaan | Model | Effort |
| --- | --- | --- |
| `ide`, `rombak`, dan tahap Prototipe | Opus terbaru | high |
| Sisa `buat`, `revisi`, `uji`, `update` | Opus terbaru | medium, naikkan ke high kalau macet |
| `status`, `cek`, `dashboard`, `rilis` | Sonnet terbaru | medium |

Ganti dengan `/model` dan `/effort`.

## Sebelas MCP

Pasang aplikasinya dulu, buka, lalu daftarkan lewat Command Prompt (cmd). Jalankan `claude mcp list` untuk melihat yang sudah terdaftar. Setelah mendaftar, buka sesi baru dan ketik `/roblox-autopilot-horor:cek`.

| Nama MCP | Aplikasi | Dipakai untuk |
| --- | --- | --- |
| `Roblox_Studio` | Roblox Studio | Merakit, mencoba, dan merekam game |
| `blender` | Blender dengan add-on Blender MCP | Model 3D dan animasi R15 |
| `figcraft` | ArtCraft FigCraft | UI dan prototipe |
| `vectorcraft` | ArtCraft VectorCraft | Ikon, logo, badge |
| `photocraft` | ArtCraft PhotoCraft | Thumbnail dan ikon game |
| `effectcraft` | ArtCraft EffectCraft | Efek partikel dan gerak logo |
| `soundcraft` | ArtCraft SoundCraft | Musik dan efek suara |
| `filmcraft` | ArtCraft FilmCraft | Trailer |
| `solidcraft` | SolidCraft | Bentuk presisi |
| `materialcraft` | MaterialCraft | Material prosedural |
| `texturecraft` | TextureCraft | Tekstur khusus model |

**Roblox Studio.** Nyalakan server MCP di Studio, di setelan Assistant bagian MCP Servers, lalu:

```text
claude mcp add --scope user Roblox_Studio -- cmd.exe /c "%LOCALAPPDATA%\Roblox\mcp.bat"
```

**Blender.** Pasang Blender MCP beserta add-on-nya, nyalakan servernya di Blender, lalu daftarkan berkas `blender-mcp.exe` hasil pemasangan itu:

```text
claude mcp add --scope user blender -- "<folder pemasangan>\server\Scripts\blender-mcp.exe"
```

**Aplikasi Craft.** Polanya sama untuk semua. Ganti `<AGENTS>` dengan folder `ArtCraft\Agents` di Documents milikmu. Kalau Documents ada di OneDrive, pakai lokasi OneDrive-nya.

```text
claude mcp add --scope user figcraft -- "C:\Program Files\ArtCraft\FigCraft\figcraft-cli.exe" mcp --automation-read-root "<AGENTS>\FigCraft" --automation-write-root "<AGENTS>\FigCraft"
claude mcp add --scope user photocraft -- "C:\Program Files\ArtCraft\PhotoCraft\photocraft-cli.exe" mcp --automation-read-root "<AGENTS>\PhotoCraft" --automation-write-root "<AGENTS>\PhotoCraft"
claude mcp add --scope user soundcraft -- "C:\Program Files\ArtCraft\SoundCraft\soundcraft-cli.exe" mcp --automation-read-root "<AGENTS>\SoundCraft" --automation-write-root "<AGENTS>\SoundCraft"
claude mcp add --scope user effectcraft -- "C:\Program Files\ArtCraft\EffectCraft\effectcraft-cli.exe" mcp --automation-read-root "<AGENTS>\EffectCraft" --automation-write-root "<AGENTS>\EffectCraft"
claude mcp add --scope user materialcraft -- "C:\Program Files\MaterialCraft\materialcraft-cli.exe" mcp --automation-read-root "<AGENTS>\MaterialCraft" --automation-write-root "<AGENTS>\MaterialCraft"
claude mcp add --scope user texturecraft -- "C:\Program Files\TextureCraft\texturecraft-cli.exe" mcp --automation-read-root "<AGENTS>\TextureCraft" --automation-write-root "<AGENTS>\TextureCraft"
claude mcp add --scope user vectorcraft -- "C:\Program Files\ArtCraft\VectorCraft\vectorcraft-cli.exe" mcp
claude mcp add --scope user solidcraft -- "C:\Program Files\SolidCraft\solidcraft-cli.exe" mcp
claude mcp add --scope user filmcraft -- "C:\Program Files\ArtCraft\FilmCraft\filmcraft-cli.exe" --bridge 127.0.0.1:47610 mcp
```

**Suara (`suara`).** Tidak perlu didaftarkan. Saat pertama dibutuhkan, agent meminta izin mengunduh mesin dan modelnya sekali saja, sekitar 8,4 GB. Mesin lokal berjalan di komputermu tanpa internet. Butuh Windows 64-bit dan kartu grafis dengan memori sekitar 6 GB. Di GTX 1060, satu ucapan sekitar 1 menit dan satu efek 3-5 menit.

FilmCraft hanya menjawab kalau aplikasinya terbuka dengan akses kontrol untuk agent menyala. Baru dibutuhkan saat membuat trailer.

## Untuk yang mengembangkan plugin ini

- Cara membangun: [docs/MEMBANGUN.md](docs/MEMBANGUN.md). Yang belum selesai: [STATUS.md](STATUS.md).
- Rancangan dan risetnya: [prompt](docs/prompt-roblox-autopilot-horor.md) dan [riset](docs/riset-horor.md). Perubahannya: [CHANGELOG.md](CHANGELOG.md).
- Kit dasar, modul horor, dan lobby: [kit/SPEK.md](kit/SPEK.md) dan [kit/LOBBY.md](kit/LOBBY.md).
- Membuat plugin untuk genre lain: [docs/POLA-GENRE.md](docs/POLA-GENRE.md).
- Bahan dari luar dan lisensinya: [THIRD_PARTY.md](THIRD_PARTY.md).
- Sebelum push: `python tests/cek_isi.py`, `python -m unittest discover tests`, dan `claude plugin validate --strict .`. Setelah mengubah dashboard, jalankan juga `tests/peramban.cjs`.
