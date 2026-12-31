# Kit dasar

Bagian yang selalu dibutuhkan dibuat sekali di plugin. Game baru menyalin kit ini lalu mengganti gaya dan isinya, jadi token dipakai untuk hal yang membuat game itu unik.

> **Status:** versi 1.1.2 terbukti di Studio pada 31 Desember 2026 dengan satu dan dua pemain, dan sebagian di server Roblox asli. Tambahan versi 1.2.0 terbukti di Studio dengan satu pemain. Yang belum diuji ada di akhir bagian "Bukti di Studio". Owner Panel dijelaskan di [PANEL.md](PANEL.md).

## Memasang di game

```text
python "<PLUGIN>/kit/pasang.py" "<folder game>"
```

| Perintah | Gunanya |
| --- | --- |
| tanpa opsi | Pasang, atau perbarui ke versi kit di plugin |
| `--tema` | Buat ulang `First/Theme.luau` setelah `art-source/theme/theme.json` berubah |
| `--paksa` | Timpa juga berkas kit yang sudah diubah di game itu. Commit dulu |

Hanya untuk folder dari templat plugin. Game lama yang masuk lewat `rombak` memindahkan bagian kit satu per satu, dan `pasang.py` menolaknya.

Pemasangan berhenti tanpa mengubah apa pun kalau ada berkas kit yang diubah di game. Versinya dicatat di STATUS.md (`Versi kit`) dan `docs/studio/kit.json`. Setelah memasang, buat folder `Server`, `Shared`, `Client`, dan `First` di Studio, lalu sambungkan satu per satu dengan Script Sync. Langkahnya di `skills/game-director/references/persiapan.md`.

## Siapa memiliki berkas mana

| Milik | Berkas | Saat kit diperbarui |
| --- | --- | --- |
| Kit | Semua di folder `Kit/`, `First/Loading.client`, `First/LoadingScreen` | Diganti |
| Game | `Server/Main.server`, `Server/Products`, `Shared/GameConfig`, `Shared/Ids`, `Client/Main.client`, `First/LoadingLook` | Tidak disentuh |
| Dibuat dari `theme.json` | `First/Theme` | Dibuat ulang |

Modul Lobby dan Room belum ada. Spesifikasinya di [LOBBY.md](LOBBY.md), dikerjakan di tahap 5.

Kalau game butuh hal yang tidak bisa dilakukan dari berkas milik game, ubah kit di plugin, bukan salinannya.

## Yang diisi tiap game

- `GameConfig`: judul, data tambahan pemain dan migrasinya, barang, aksi dan tombolnya, area, musik, suara, efek, dan `panel` (lihat PANEL.md).
- `Ids`: semua id untuk DEV dan LIVE, termasuk `owner` dan `animations` (animasi R6 yang diunggah). Tanpa `owner`, tidak ada yang bisa membuka Owner Panel. `LIVE_GAME` menentukan mana yang dipakai. Isi 0 atau "" untuk yang belum ada. Kit melewatinya tanpa error.
- `Products`: apa yang diberikan tiap produk Robux. Pemberian mengubah data saja dan tidak boleh menunggu.
- `LoadingLook`: judul, gambar, dan tips layar loading.

## Modul server (`Server/Kit`)

| Modul | Dipakai untuk |
| --- | --- |
| `PlayerData` | `get`, `change`, `save`, dan `eraseAsync` saat Roblox meminta data satu pemain dihapus. Tempat lain yang menyimpan data pemain mendaftar lewat `alsoErase` |
| `Purchases`, `Receipts` | Produk diberikan sekali dan baru dikonfirmasi setelah tersimpan. `hasPass` untuk pass |
| `Economy` | `earn`, `buy`, `owns`. Harga dan jumlah hanya ada di server |
| `Remotes` | `on(nama, { rate, burst, args }, handler)`. Semua pesan dari pemain lewat sini. Jangan membuat RemoteEvent sendiri |
| `Interact` | `prompt`, `click`, `touch`, `canReach`. Pengganti `Triggered`, `MouseClick`, dan `Touched` |
| `MoveCheck` | Pemeriksa gerak. Game yang memindahkan atau mempercepat pemain wajib memakai `teleport` dan `boost`, kalau tidak pemain dikembalikan |
| `Suspicion` | Mencatat kecurigaan. `isHeld` menahan hadiah sementara. Tidak pernah mem-ban, dan kick mati sampai owner menyalakannya di `GameConfig.kickCheaters` |
| `Travel` | `goAsync` memindahkan pemain ke map lain di balik transisi |
| `Rejoin` | `keep` dan `take` untuk isi ronde pemain yang terputus, 180 detik, server yang sama |
| `Analytics` | `event`, `firstSteps`, `coins`. Tidak mengirim apa pun dari Studio |

## Modul client (`Client/Kit`)

| Modul | Dipakai untuk |
| --- | --- |
| `Hud` | `goal`, `clock`, `missions`, `say`, `ask`, dan `add` untuk bagian milik game (`TopLeft`, `TopMiddle`, `BottomMiddle`) |
| `Controls` | `on(aksi, handler)`. Tombol berasal dari `GameConfig.actions`, bisa diganti pemain |
| `Settings`, `Menu`, `TouchEdit` | Setelan per jenis perangkat, halamannya, dan mengatur tombol sentuh |
| `Audio` | `play`, `music`, `mood`. Area: part bertag `KitArea` dengan attribute `Area` |
| `Effects` | `play(nama, tempat)`, `shake`, `buzz`. Isian `sheet` di `GameConfig.effects` memutar lembar animasi dari EffectCraft (4x4 atau 8x8, digambar putih, diwarnai `color`) |
| `Moves` | `play(nama, { Hit = fungsi })` memutar animasi dari `Ids.animations` di karakter sendiri dan memanggil fungsinya tepat di penanda itu. Penanda tetap dipanggil sekali kalau animasinya dihentikan atau belum ada |
| `Graphics` | Low, Medium, High. Tag `KitDecor` (attribute `Detail` 1-3), `KitGlow`, `KitParticles` |
| `Gestures` | Gesture R6 dari `Shared/Kit/Poses`, tanpa animasi yang diunggah |
| `Social` | Undang teman dan mode foto. Tempat foto: part bertag `KitPhotoSpot` |
| `Transition` | Pintu penutup layar saat pindah map dan hidup lagi |
| `Ui` | Tombol, saklar, pilihan, dan langkah dengan warna tema |

`Client/Main.client` memanggil `Kit.start()`, menyalakan bagian game, lalu `Kit.ready()`. Kalau dunia perlu menunggu sesuatu, berikan fungsinya: `Kit.ready(tunggu)`.

## Keputusan

- Gambar dimuat sebagai objek (`ImageLabel`, `ParticleEmitter`), bukan alamat saja. Dengan alamat saja, ledakan pertama tidak terlihat, yang kedua buram, dan ikon pertama telat setengah detik. Ini hanya ketahuan dari rekaman video.
- Lembar efek digambar di belakang tokoh (`ZOffset` -1,5) dan tanpa cahaya tambahan (`LightEmission` 0), supaya pemain tetap terlihat dan warnanya tetap warna tema di depan langit terang.
- Di layar sempit, daftar misi menepi selama kartu `TopMiddle` ada.

- `ProcessReceipt` dipakai, dan pemberian ditandai di data yang sama dengan isinya. Jadi tidak ada keadaan "sudah dibayar tetapi belum tersimpan" yang dianggap selesai.
- Pemeriksa gerak memakai jatah jarak yang terisi sesuai kecepatan pemain. Koneksi yang macet lalu melompat maju memakai jatah yang terkumpul, jadi pemain jujur tidak terkena. Hadiah sesudah lompatan menunggu sampai pemain tidak lagi mendahului kecepatannya. Pemeriksa ini mati kalau `Workspace.AuthorityMode` adalah `Server`.
- Pemain jujur pernah kehilangan koin di koneksi terburuk (19 dari 20, lalu 119 dari 120). Penyebabnya tiga: sentuhan tiba saat tokoh sudah lebih dari 8 studs melewati koinnya, server hanya ingat langkah terakhir, dan kadang sentuhan tiba 0,1 sampai 0,2 detik sebelum gerakannya. Sekarang server menyimpan jejak 1,5 detik terakhir (`MoveCheck.passed`), dan `Interact.touch` melihat lagi selama 1 detik kalau sentuhannya datang lebih dulu dari dekat. Jejak itu mengikuti pemain paling cepat secepat berjalan, jadi lompat lalu balik hampir tidak menggesernya, dan tembok di antaranya membatalkannya.
- Uji serangan menghitung barang yang lolos aturan gerak (`taken.reached`), bukan hadiah yang dibayar. Pemain yang sudah dicurigai tidak dibayar apa pun, dan itu pernah menutupi celah: hasil "0 koin" di versi 1.0.0 sebagian berasal dari sana.
- Tabel lemah (`__mode`) dengan kunci objek Roblox dilarang di kit. Luau bisa membuang isinya selagi objeknya masih ada, dan itu pernah membuat lampu di High hampir padam. Server memakai `PerPlayer`. `tests/test_kit.py` menjaganya.
- Gambar tombol dibuat sendiri (`Ui.key`), karena `InputActionLabel` tidak menampilkan apa pun saat dicoba.
- Setelan disimpan terpisah untuk HP, PC, dan konsol.
- Layar loading membuka sendiri setelah 75 detik tanpa kemajuan, supaya satu kerusakan tidak mengunci pemain di luar.
- Data disimpan dengan ProfileStore, disalin tanpa perubahan (`THIRD_PARTY.md`).

## Menguji kit

```text
python -m unittest tests/test_kit.py        pemasangnya
python tests/cek_luau.py <folder alat>      jenis, nama API, dan aturan yang tidak butuh Studio
python kit/uji/rakit.py <folder uji>       merakit kit dan game uji untuk Script Sync
```

Folder alat berisi tiga unduhan resmi yang tidak ikut plugin: `luau` dari github.com/luau-lang/luau (0.751), `luau-lsp` dari github.com/JohnnyMorganz/luau-lsp (1.71.0), dan `globalTypes.d.luau` dari luau-lsp.pages.dev.

Studio menolak mengambil kode dari alamat lokal, jadi folder uji disambungkan ke place uji dengan Script Sync: buat dulu folder Server, Shared, Client, dan First di Studio, pilih keempatnya sekaligus, lalu Keep Disk. Sekaligus hanya bisa di sini, karena keempatnya ada di satu folder uji. Di folder game, sambungkan satu per satu.

`kit/uji/game` adalah game uji: dunia kecil, koin, peti di balik tembok, dan 3.000 semak supaya loading punya pekerjaan. Semuanya dibuat saat game berjalan. Agent bertanya lewat `ServerStorage.KitTest` dan `ReplicatedStorage.KitTestClient`. Hanya dipakai di place uji, tidak pernah di game sungguhan.

## Bukti di Studio

Diuji 31 Desember 2026 di place Autopilot Test, lewat Play di Studio dengan satu pemain. Belum pernah dicoba di HP atau konsol asli, dan belum dengan beberapa pemain.

### Ditemukan owner di server asli: kotak pesan setinggi layar

Sampai kit 1.1.0, setiap pesan di atas layar (sambutan, pengumuman, hasil tindakan) memanjang sampai bawah layar. Owner melihatnya waktu pertama masuk ke place yang dipublish. Uji di Studio hanya memeriksa teks pesannya, bukan ukurannya, jadi cacat ini lolos padahal ada juga di Studio.

Penyebab: ikon setinggi 100% kotaknya, sedangkan tinggi kotak mengikuti isinya. Di layar setinggi 778 piksel kotaknya menjadi 748. Setelah tinggi ikon mengikuti hurufnya (1.1.1): 43 piksel untuk satu baris, 67 untuk tiga baris. Pertanyaan uji `layout` mengukur kotak ini dan mencari pola yang sama di semua tampilan (0 ditemukan), dan menangkap cacat lama waktu dikembalikan.

Owner juga melihat Q (Dash), F (Lamp), dan daftar misi yang tidak melakukan apa-apa. Itu isi game uji, bukan kit: tombolnya hanya dihitung dan angka misinya pajangan. Sekarang semuanya sungguhan. Dash maju 16 studs (`MoveCheck.boost`), dan 10 Dash dengan jeda jaringan 200 ms tidak pernah ditarik mundur, skor 0. Koin yang dilewati saat Dash masuk sesaat kemudian. Ke-13 tab panel dan enam halaman setelan diukur satu per satu: tidak ada kotak yang lebih tinggi dari isinya, teks terpotong, atau tombol di bawah 40 piksel.

### 1. Data dan pembelian: terbukti

- Setelah keluar dan masuk lagi, koin, barang, jumlah kunjungan, dan setelan tetap ada.
- Struk yang sama dikirim 4 kali bersamaan, 2 kali lagi, dan 2 kali setelah masuk lagi: isinya diberikan sekali. Pemberian yang gagal di tengah tidak meninggalkan apa pun dan dijawab `NotProcessedYet`. Struknya buatan, karena produk Robux asli belum ada.

### 2. Cheat dan koneksi lambat: terbukti

| Serangan | Hasil |
| --- | --- |
| 14 pesan dengan nilai palsu | Semua ditolak, tidak ada data berubah |
| 500 pesan beli sekaligus | Satu topi dibeli dengan harga biasa, sisanya ditolak |
| Teleport 55 sampai 87 studs, bolak-balik atau menetap | Dikembalikan, 0 koin lolos |
| Lompat 21 studs ke koin lalu balik, ping sekitar 400 ms | Tunggu 0,2 dan 0,45 detik di koin: 0 dari 28. Tunggu 0,8 detik: 1 dari 14, jauh di bawah hasil berjalan biasa |
| Lompat melewati seluruh deret koin lalu balik, sentuhan semua koin dipalsukan terus-menerus | Koin di deret itu lolos sedikit demi sedikit, paling jauh 18 studs dari tempat pemain saat diberikan, tidak lebih cepat daripada berjalan. Setelah 8 tanda kecurigaan, hadiahnya ditahan |
| Menembus tembok: sekali lompat, langkah kecil, dengan dan tanpa lag | Selalu kembali ke sisi asal |
| Kecepatan 60 selama 3 detik | Maju 8 studs, bukan 180 |
| Terbang | Dikembalikan ke tanah setelah sekitar 3 detik |
| Membuka peti dari jauh | Tidak diberi |

Pemain jujur di rute yang sama: ping 0, 380 ms (3G), dan sekitar 650 ms dengan koneksi dan perangkat yang macet 0,7 sampai 0,8 detik berkala. Tidak pernah ditarik mundur, dan skor kecurigaan tidak bertambah. Pada koneksi terburuk (ping sekitar 400 ms, tidak stabil), 240 dari 240 koin yang dilewati masuk: 12 putaran biasa, dan 12 putaran dengan perangkat macet 0,75 detik sebanyak 50 kali.

Batasnya: lompatan pendek, kurang dari sekitar satu detik jalan, lalu diam di sana diterima, karena tidak bisa dibedakan dari koneksi lambat. Pelakunya tidak untung, karena rata-ratanya tetap secepat berjalan.

### 3. HUD, tombol, dan pindah perangkat: terbukti

- Gaya Simple, Normal, dan Detailed dilihat di layar.
- Tombol diganti lewat halaman Controls dengan klik dan tombol sungguhan, di keyboard dan gamepad. Tombol yang dipakai Roblox ditolak, tombol yang sudah terpakai ditanya dulu, dan pilihan tetap ada setelah masuk lagi.
- Saat bermain, gamepad disambungkan lalu dicabut (Controller Emulator bawaan Studio). Gambar tombol langsung berganti dan aksinya jalan. Menu, roda gesture, dan mode foto bisa dipakai dengan gamepad saja.
- iPhone 13 di simulator: tombol sentuh, menu, serta menggeser dan membesarkan tombol.

### 4. Loading dan grafis: terbukti

- Rekaman video dan hitungan per frame: dunia tidak pernah terlihat sebelum pintunya terbuka, dan di baliknya dunia, tokoh, dan HUD sudah lengkap.
- Tetap terbuka saat satu gambar gagal dimuat, satu langkah game rusak, dan satu langkah tidak pernah selesai (37 detik).
- Pindah map dan hidup lagi terjadi saat layar tertutup.

| | Low | Medium | High |
| --- | --- | --- | --- |
| Dekorasi | 1.000 | 2.000 | 3.000 |
| Bayangan | Bulat di bawah tokoh | Asli | Asli |
| Cahaya, Bloom, SunRays | 0 | Setengah | Penuh |

Bayangan asli kadang baru muncul beberapa detik setelah game terbuka. Dugaannya itu kerja mutu otomatis Roblox, belum dipastikan.

### 5. Konsol: terbukti

Sesi terakhir, dari masuk, bermain jujur, sampai semua serangan, hanya berisi satu baris info dari ProfileStore.

### 6. Aset dari alatnya sampai tampil (1.2.0): terbukti

Momen bintang di game uji memakai satu aset dari tiap alat, dan semuanya diunggah gratis:

| Aset | Alat | Bukti |
| --- | --- | --- |
| Ikon bintang | VectorCraft | Tajam di kartu dan partikel, warnanya dari tema |
| Kartu hadiah | FigCraft | Sama dengan desainnya di PC, HP mendatar, dan HP tegak |
| Bintang dan alasnya | Blender | Ukuran pas di samping tokoh R6 |
| Ledakan bintang 4x4 | EffectCraft | Terekam tajam pada pemakaian pertama |
| Gesture `StarCheer` | Blender | Diputar di tokoh R6 pemain, penanda `Hit` memicu ledakannya |
| Nada `StarGet` | SoundCraft | Terekam dari game: mulai bersama ledakan, puncak 0,58 sampai 0,66, lalu hening. Sudah didengar owner: cocok |

- Kelima bintang diambil: 125 koin, kartu penutup muncul, 23 dari 23 tes logika lulus, konsol hanya berisi baris info ProfileStore.
- Di iPhone 13 (simulator) bintang diambil dengan ketukan. Dua cacat ketahuan di sana dan sudah diperbaiki: kartu menimpa daftar misi, dan hurufnya terlalu kecil di HP tegak.
- **Tombol Q dan F di foto HP tegak bukan kesalahan kit.** HUD mengikuti `PreferredInput`, dan simulator tetap menerima keyboard dan perpindahan jendela dari komputer. Di iPhone 13 tegak: awalnya `Touch` dengan tombol sentuh. Setelah tombol E ditekan menjadi `KeyboardAndMouse` dan muncul Q dan F. Satu ketukan mengembalikan tombol sentuh. Sekali juga berpindah tanpa tombol ditekan, dan masukan terakhirnya `Focus` (jendela Studio). Bintang diambil dan Dash dijalankan dengan ketukan saja, dan tombol sentuhnya tetap tampil bersama kartu hadiah.
- **Satu warna:** `star500` diganti dari emas ke toska di FigCraft. Berkas temanya beda tepat satu baris. Di game, ikon, kartu, koin HUD, bintang 3D, dan ledakannya ikut berubah, lalu dikembalikan.

### Belum diuji

- Kartu di TV, dan momen bintang dengan "Reduce Motion" menyala.

- HP, tablet, dan konsol asli. Lebih dari dua pemain sekaligus.
- Produk dan pass Robux asli, dan data yang sedang dibuka di server lain.
- Musik dan suasana dengan aset sungguhan. Yang sudah sungguhan baru satu efek suara, jadi untuk musik yang terlihat hanya keputusan area dan lagunya.
- Kendaraan, tangga, lift, dan air pada pemeriksa gerak.
- Menjawab pertanyaan kecil seperti "Invite" dengan gamepad.
- `Rejoin` saat pemain terputus di tengah ronde, dan hasil foto yang disimpan.

## Aturan rincinya

| Bagian kit | Skill |
| --- | --- |
| Data, pembelian, hapus data pemain | `roblox-data-stores`, `roblox-monetization` |
| Anti-cheat | `anti-cheat`, `roblox-security` |
| Owner Panel, caranya di `kit/PANEL.md` | `owner-panel` |
| Suasana per area dan suara berlapis | `horor`, `selera-audio` |
| HUD, setelan, info tombol, input, loading, transisi, sambung ulang | `standar-hud` |
| Low, Medium, High | `performa-game` |
| Efek bertingkat dan gesture R6 | `standar-visual` |
| Undang teman dan foto bareng | `game-director` (`references/alur-bermain.md`) |
| Tema dari `theme.json` | `alat-mcp` |
| Berkas ID DEV dan LIVE | `peluncuran` |
