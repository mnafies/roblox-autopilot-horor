# Kit dasar

Bagian yang selalu dibutuhkan dibuat sekali di plugin. Game baru menyalin kit ini lalu mengganti gaya dan isinya, jadi token dipakai untuk hal yang membuat game itu unik.

> **Status:** bagian dasar (versi 1.2.0) dibawa dari plugin asalnya, yang membuktikannya pada 31 Desember 2026 dengan tokoh R6. Modul horor (versi 1.3.0), lobby (versi 1.4.0), serta bahasa dan narasi (versi 1.5.0) terbukti di Studio dari repo ini pada 1 Januari 2027, sendirian dan dengan dua dan tiga pemain tiruan. Yang belum diuji ada di akhir bagian "Bukti di Studio". Owner Panel dijelaskan di [PANEL.md](PANEL.md).

## Memasang di game

```text
python "<PLUGIN>/kit/pasang.py" "<folder game>"
```

| Perintah | Gunanya |
| --- | --- |
| tanpa opsi | Pasang, atau perbarui ke versi kit di plugin |
| `--tema` | Buat ulang `First/Theme.luau` setelah `art-source/theme/theme.json` berubah |
| `--teks` | Buat ulang `Shared/Words.luau` setelah `art-source/teks/cerita.csv` berubah |
| `--paksa` | Timpa juga berkas kit yang sudah diubah di game itu. Commit dulu |

Hanya untuk folder dari templat plugin. Game lama yang masuk lewat `rombak` memindahkan bagian kit satu per satu, dan `pasang.py` menolaknya.

Pemasangan berhenti tanpa mengubah apa pun kalau ada berkas kit yang diubah di game. Versinya dicatat di STATUS.md (`Versi kit`) dan `docs/studio/kit.json`. Setelah memasang, buat folder `Server`, `Shared`, `Client`, dan `First` di Studio, lalu sambungkan satu per satu dengan Script Sync. Keduanya dikerjakan `kit/sambungkan.py`. Langkahnya di `skills/game-director/references/persiapan.md`.

## Siapa memiliki berkas mana

| Milik | Berkas | Saat kit diperbarui |
| --- | --- | --- |
| Kit | Semua di folder `Kit/`, `First/Loading.client`, `First/LoadingScreen` | Diganti |
| Game | `Server/Main.server`, `Server/Products`, `Shared/GameConfig`, `Shared/Ids`, `Client/Main.client`, `First/LoadingLook` | Tidak disentuh |
| Dibuat dari `theme.json` | `First/Theme` | Dibuat ulang |
| Dibuat dari `cerita.csv` | `Shared/Words` | Dibuat ulang |

Lobby, kelompok 1-4 orang, pindah ke server cerita, dan layar akhir bab dijelaskan di [LOBBY.md](LOBBY.md). Game tanpa nomor place lobby berjalan di satu place saja.

Kalau game butuh hal yang tidak bisa dilakukan dari berkas milik game, ubah kit di plugin, bukan salinannya.

## Yang diisi tiap game

- `GameConfig`: judul, data tambahan pemain dan migrasinya, barang, aksi dan tombolnya, area, musik, suara, efek, dan `panel` (lihat PANEL.md).
- `Ids`: semua id untuk DEV dan LIVE, termasuk `places` (lobby dan cerita), `owner`, dan `animations` (animasi R15 yang diunggah). Tanpa `owner`, tidak ada yang bisa membuka Owner Panel. `LIVE_GAME` menentukan mana yang dipakai. Isi 0 atau "" untuk yang belum ada. Kit melewatinya tanpa error.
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
| `Gestures` | Gesture R15 dari `Shared/Kit/Poses`, tanpa animasi yang diunggah |
| `Language` | Bahasa pemain untuk teks dan suara. Lihat "Bahasa dan narasi" |
| `Lobby` | Panel kelompok di lobby. Lihat [LOBBY.md](LOBBY.md) |
| `Social` | Undang teman dan mode foto. Tempat foto: part bertag `KitPhotoSpot` |
| `Transition` | Pintu penutup layar saat pindah map dan hidup lagi |
| `Ui` | Tombol, saklar, pilihan, dan langkah dengan warna tema |

`Client/Main.client` memanggil `Kit.start()`, menyalakan bagian game, lalu `Kit.ready()`. Kalau dunia perlu menunggu sesuatu, berikan fungsinya: `Kit.ready(tunggu)`.

## Bahasa dan narasi

Kit 1.6.0 memakai Language untuk menu. VoiceLanguage dan SubtitleLanguage kosong mengikuti menu, atau pilih English atau Indonesian secara terpisah untuk baris berikutnya. Reset mengembalikan kedua pilihan ke bahasa menu. Pemain ditanya sekali di layar paling awal, sebelum pilihan grafis, dan bisa menggantinya di tab Comfort. Yang tidak memilih dalam 15 detik memakai bahasa Roblox-nya, dan ditanya lagi lain kali.

**Teks.** Tulis teks di kode dalam bahasa Inggris seperti biasa. `Language` mengikuti semua label, tombol, dan prompt di layar dan di dunia, lalu menggantinya. Kalimat Indonesia milik kit ada di `Shared/Kit/KitWords`, dan milik game di kolom `id` pada `cerita.csv`, yang menang kalau keduanya ada.

- `Source` di `cerita.csv` sama persis dengan teks di kode. Bagian yang berubah ditulis dalam kurung: `Find {count} fuses` cocok dengan "Find 3 fuses". Isinya ikut dicari terjemahannya.
- Selama `cerita.csv` dan modul Dialogue kosong, game hanya berbahasa Inggris dan tidak ada pertanyaan bahasa.
- `Language.missing` berisi kalimat yang tampil tanpa terjemahan. Harus kosong sebelum siap review, selain nama.
- Teks yang tidak boleh berubah diberi attribute `KitKeep`. Owner Panel tetap bahasa Inggris.
- Bahasa selain keduanya tetap memakai terjemahan otomatis Roblox, dari teks Inggris.

**Suara tokoh.** Gunakan [sinema](../skills/selera-audio/references/sinema.md) untuk mengisi Dialogue dan GameConfig.lines. Format lama tetap terbaca seperti berikut.

```luau
lines = {
	Intro = { who = "Mother", text = "Do not open that door.", sounds = { English = "IntroEn", Indonesian = "IntroId" }, seconds = 3.2 },
}
```

```luau
task.wait(Narration.say("Intro", { at = radio.Position })) -- server: seluruh kelompok, dari radio
Narration.say("Thought", { to = player })                  -- satu pemain, di kepalanya
```

- Tiap pemain mendengar bahasanya sendiri, dan `say` menjawab lamanya menurut rekaman terpanjang. Ucapan yang sudah terdengar tidak diulang setelah tertangkap, kecuali `again = true`.
- Satu ucapan setiap kali. Musik dan suasana mengecil selama ada yang bicara.
- Saat monster mengejar, ucapan menunggu sampai 25 detik, dan yang terpotong diulang sekali dari awal. Yang ditandai `urgent` tetap diputar.
- Rekaman yang belum ada diganti bahasa lainnya, lalu suara sementara (`draft`, nomor suara Roblox, hanya Inggris), lalu teks saja.

## Modul horor

Ada di `Server/Kit/Story` dan `Client/Kit/Story`. Cerita, tokoh, monster, dan gambarnya tetap milik game. Aturan kenapa begini ada di skill `horor`. Di sini hanya cara memakainya.

**Menyalakannya.** Server yang hanya lobby tidak memanggil bagian `Story`. Contoh dengan lobby ada di [LOBBY.md](LOBBY.md).

```lua
-- Server/Main.server                          -- Client/Main.client
World.build()                                  Kit.start()
Kit.start()                                    Story.start()
Story.start()                                  Kit.ready()
Monster.spawn("Walker", model)                 Story.readyAsync() -- layar pilihan nyaman
task.spawn(Story.begin, bab, jumlahOrang)
```

Tokoh dimuat sebagai R15: `Players.CharacterAutoLoads = false`, lalu `player:LoadCharacterWithAvatarRulesAsync({ AvatarRules = { AvatarBodyRules = { AvatarType = Enum.GameAvatarType.R15 } } })`. Contoh lengkapnya `kit/uji/horor`.

**Yang diisi di `GameConfig`:** `story.chapters` (nama bab, titik simpan, tujuan), `supplies` (barang terbatas: `most` dan jumlah minimum `least`), `monsters`, `scares`, `warnings` (isi yang disebut di layar pertama), dan tombol `Run`, `Crouch`, `Lamp`, `Throw`, `Ping` di `actions`. Bentuknya dijelaskan di berkasnya. Nama titik simpan tidak pernah diganti setelah ada pemain yang menyimpannya.

**Yang ditandai di dunia (CollectionService):**

| Tag | Artinya |
| --- | --- |
| `KitPoint` + attribute `Point` | Titik simpan. Ditaruh sebelum kejaran, tidak di tengahnya. `Quiet = true`: game yang memanggil `Chapters.reach` |
| `KitSafe` | Part tanpa tabrakan yang mengisi ruang aman. Monster dan kejutan tidak pernah masuk |
| `KitHide` | Tempat sembunyi. Attachment bernama `Inside` menentukan letak dan arah badan di dalamnya |
| `KitKey` + attribute `Key` | Barang cerita. Kembali ke dunia saat pembawanya keluar |
| `KitMonsterSpot` | Tempat monster boleh mulai dan menunggu. Hanya di tempat yang ada jalannya: saat pintu terbuka, tambahkan titik di baliknya |
| `KitMustVisit` | Tempat yang wajib didatangi pemain. Monster tidak berdiam di dekatnya |
| `KitZone` | Daerah kira-kira untuk sutradara. Tanpa ini, dunia dibagi kotak 48 studs |

**Modulnya:**

| Modul server | Pemakaian pendek |
| --- | --- |
| `Chapters` | `Chapters.reach("Hall")`, `Chapters.finish()`, `Chapters.ending("Out")`, `Chapters.secret(player, "Foto")`. `Chapters.gate(part, 30, buka)` untuk pintu yang menunggu sebagian besar kelompok |
| `Monster` | `Monster.spawn(nama, model, tempat)`, `Monster.leave(monster, 30)`, `Monster.caught:Connect(...)`. Setiap keputusan ada di `Monster.log` |
| `Director` | Mengatur tenang, naik, puncak, lega. `Director.hold("adegan")` menahannya, `Director.hold(nil)` melepasnya. Grafiknya di `Director.graph` |
| `Noise` | `Noise.make(tempat, "Door", player)`. Jenis dan jauhnya di `SenseRules.LOUD`. Tidak pernah memakai mikrofon |
| `Narration` | `Narration.say("Intro")`, `Narration.stop()`. Lihat "Bahasa dan narasi" |
| `Scares` | `Scares.play("Slam", "alasannya")`. Ditolak kalau sudah pernah di bab itu atau pemainnya di ruang aman |
| `Hiding`, `Decoy`, `Lamp`, `Stance`, `Ping`, `Safe` | Jalan sendiri dari tag dan tombol. `Lamp.setOwned(true)` memberi senter dari cerita |
| `Supplies` | `Supplies.give(player, "Battery")`, `Supplies.groupHas("Door")`, `Supplies.spend("Door")` |
| `Downed` | `Downed.hurt(player)`: luka dulu, baru jatuh. `Downed.isUp`, `Downed.inPlay` |

| Modul client | Pemakaian pendek |
| --- | --- |
| `View` | Dari mata tokoh. `View.held = true` selama adegan game memegang kamera |
| `Bodies` | Menunduk, merangkak, dan memegang senter di atas animasi R15 biasa. `Bodies.lampModel = fungsi` untuk senter milik game |
| `Captions` | `Captions.say("langkah pelan", { at = tempat })`. Panah arahnya otomatis |
| `Scares` | `Scares.on("Slam", function(kind) ... end)` untuk gambar milik game. `kind`: pilihan pemain |
| `Comfort` | Layar pertama dan setelan nyaman. Terang layar diubah lewat `Comfort.setExposure`, bukan `Lighting.ExposureCompensation` |
| `Voices` | Suara empat keadaan monster dari `GameConfig.monsters`, selalu dari tempatnya yang sebenarnya |

**Yang perlu diketahui saat memakainya:**

- Menunduk menurunkan `Humanoid.HipHeight`, jadi lorong rendah bisa dilewati. Game tidak mengubah `HipHeight` atau `WalkSpeed` sendiri. Batas kecepatan lewat `Stance.limit`.
- Pemain yang masih membaca layar pertama belum bisa dilihat, didengar, atau dikejar (attribute `Here`). Menjauh 14 studs dari titik awal juga menandainya hadir.
- Mode Cerita menyala untuk kelompok kalau satu orang memintanya, dan semua melihat tandanya.
- Attribute yang boleh dibaca game: `Life` (Up, Hurt, Down, Out), `Hidden`, `LampOn`, `LampCharge`, `Breath` di pemain; `Mood` dan `Tell` di monster; `KitStoryMode` dan `KitGate` di `workspace`.

**Batas beban untuk HP murah.** Titik awal, uji dulu di HP asli. Otak dan indra monster seluruhnya di server, jadi HP hanya menggambar.

| Bagian | Batas |
| --- | --- |
| Monster | Paling banyak 2 yang bergerak bersamaan. Tiap monster berpikir 10 kali per detik, dan tiap kali menembakkan paling banyak tiga garis pandang per pemain di dalam jaraknya |
| Model monster | 1 mesh dan 1 tekstur, paling banyak 10.000 segitiga, tanpa skrip sendiri |
| Senter | Satu cahaya per pemain, jadi paling banyak 4. Low: tanpa bayangan. Medium: bayangan hanya dari senter sendiri. High: dari semuanya |
| `Bodies` | Hanya untuk tokoh yang terlihat dan kurang dari 90 studs |
| `Voices` | Dua suara per monster, hanya kurang dari 95 studs |
| `Captions` | Tiga baris sekaligus |
| Ruang yang aktif | Sama dengan anggaran di `performa-game` |

Angka rasa (tanda bahaya 2,5 detik, tenggang 10 detik, jangkauan suara, lama tenang dan naik) ada di `MonsterRules.TUNE`, `TensionRules.TUNE`, dan `SenseRules`. Semuanya dugaan awal. Ganti per monster lewat `GameConfig.monsters`, bukan di berkas kit.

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
python kit/uji/rakit.py --game horor --place <berkas>.rbxlx    merakit ruang uji horor menjadi berkas place
```

Folder alat berisi tiga unduhan resmi yang tidak ikut plugin: `luau` dari github.com/luau-lang/luau (0.751), `luau-lsp` dari github.com/JohnnyMorganz/luau-lsp (1.71.0), dan `globalTypes.d.luau` dari luau-lsp.pages.dev.

Studio menolak mengambil kode dari alamat lokal, jadi folder uji disambungkan ke place uji dengan Script Sync: buat dulu folder Server, Shared, Client, dan First di Studio, pilih keempatnya sekaligus, lalu Disk version. Sekaligus hanya bisa di sini, karena keempatnya ada di satu folder uji. Di folder game, sambungkan satu per satu.

`kit/uji/game` adalah game uji: dunia kecil, koin, peti di balik tembok, dan 3.000 semak supaya loading punya pekerjaan. Semuanya dibuat saat game berjalan. Agent bertanya lewat `ServerStorage.KitTest` dan `ReplicatedStorage.KitTestClient`. Hanya dipakai di place uji, tidak pernah di game sungguhan.

`kit/uji/horor` adalah ruang uji modul horor: kotak polos, satu monster tanpa wujud khas, kunci, pintu, lemari, tuas, dan jalan keluar. Skenarionya di `server/Server/Scenarios.luau`, dijalankan dari Edit di place yang dirakit:

```lua
game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(3, { scenario = "down group", people = 3, curious = true, leaver = 2 })
```

- Nama skenario: `hide fair retry` untuk satu orang, `down out` untuk dua, `gate` atau `group` untuk tiga. Yang dipisah spasi dijalankan berurutan di satu sesi. `group` dijalankan tanpa `gate`, karena pintunya sudah terbuka di sana.
- Pemain tiruan hanya memakai yang bisa dilakukan perangkat: berjalan, menekan prompt, dan mengirim pesan.
- Tiap pemain adalah satu jendela Studio penuh, sekitar 0,6 GB. Di komputer dengan RAM 15 GB paling banyak tiga, satu sesi setiap kali.

## Bukti di Studio

Bagian 1 sampai 6 di bawah dibawa dari plugin asalnya. Diuji 31 Desember 2026 lewat Play di Studio dengan satu pemain. Belum pernah dicoba di HP atau konsol asli, dan belum dengan beberapa pemain.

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

### 7. Modul horor (1.3.0): terbukti dengan pemain tiruan

Diuji 1 Januari 2027 di `kit/uji/horor`, sebagai berkas place lokal yang tidak dipublish. Pemain tiruan hanya memakai yang bisa dilakukan perangkat.

| Yang diuji | Pemain | Hasil |
| --- | --- | --- |
| Ruang selesai dari awal sampai akhir | 1 | 77 detik. Bab dan akhir cerita tersimpan |
| Ruang selesai bersama | 3 | 94 detik. Ketiganya menyimpan bab dan akhir cerita |
| Satu orang keluar sambil membawa kunci | 3, tinggal 2 | Kunci kembali ke dunia, sisanya selesai dalam 86 detik |
| Monster tidak curang | 1 | 675 kali melihat: 0 kali monster atau sutradara tahu tempat pemain yang tidak ia lihat atau dengar. Setiap kejaran dimulai dari penglihatan |
| Tanda sampai serangan | 1 sampai 3 | Paling cepat 2,5 detik setelah tanda |
| Mati beruntun | 1 | 3 kali mulai lagi: monster paling dekat 64 studs, dan 45 detik berdiri di titik simpan tidak pernah tertangkap. Titik di tengah kejaran baru tersimpan setelah kejarannya selesai |
| Sembunyi | 1 | Di lemari tidak terlihat walau monster 9 studs di depannya. Yang terlihat masuk tetap ditemukan, dan berakibat luka dulu |
| Jatuh, ditolong, dan keluar dari permainan | 2 dan 3 | Yang jatuh hanya bisa merangkak, menolong bersuara, yang tidak ditolong jadi penonton dengan satu peran kecil, lalu kembali di titik berikutnya |
| Pintu untuk sebagian besar kelompok | 3 | 1 dari 3 belum cukup, 2 dari 3 memulai hitung mundur, yang tertinggal dibawa |
| Pemain jujur ditarik mundur | 3 | 0 kali |
| Kejutan penuh, lebih lembut, dikurangi | 1 | Keras suara 1, 0,5, dan 0,22. Ukuran gambar 0,95, 0,7, dan 0,36. Yang dikurangi memberi peringatan 1,4 detik dulu |
| Pilihan nyaman lain | 1 | Ayunan dan guncangan mati menjadi 0, luas pandang 60 sampai 90, terang -0,8 sampai +0,8, volume kejutan 0 sampai 1, teks bisa mati, Mode Cerita sampai ke server |
| Layar HP kecil (Galaxy A06 tiruan, 705 x 338) | 1 | Layar grafis, layar nyaman, setelan, dan tombol sentuh muat dan terbaca |
| Low dan High dari tempat yang sama | 1 | Pintu merah, ujung lorong, dan pintu samping sama terbacanya |
| Umpan | 1 | Botol terlihat mendarat, monster datang ke bunyinya, dan teksnya menunjuk arahnya |

Yang ketahuan di sini dan sudah diperbaiki: monster tidak bisa mencapai pemain di lemari, sembunyi yang terbawa ke pengulangan, monster yang mengejar pemain yang masih membaca layar pertama, dan tokoh baru yang dipindahkan terlalu cepat. Roblox menaruh tokoh di tempat lahirnya **setelah** `CharacterAdded`, jadi `MoveCheck.teleport` sekarang menunggu itu. Alat pemain yang masih menampilkan tempat lama setelah dipindahkan game diberi tahu lagi, tanpa dihitung sebagai curang. Di HP kecil, lima tombol sentuh saling menimpa dan satu menutupi tombol lompat. Sekarang tempatnya dihitung `TouchPlaces`, dan tesnya mencoba lima ukuran layar, tiga ukuran tombol, dan pemain kidal.

Bagian 1, 3, dan 4 diulang dengan tokoh R15 di `kit/uji/game` yang dirakit dari repo ini: 10 koin jujur masuk tanpa ditarik mundur, struk yang sama lima kali hanya diberi sekali, dan nilai palsu, banjir pesan, teleport, lari 80, serta terbang ditolak.

### 8. Lobby dan kelompok (1.4.0): terbukti dengan pemain tiruan

Diuji 1 Januari 2027 di `kit/uji/horor` dengan attribute `KitPlace`. Pindah server dan daftar teman dimainkan oleh ruang uji, karena place lokal tidak punya server lain. Nomor baris mengikuti daftar uji di `alur-bermain.md`.

| Baris | Yang diuji | Pemain | Hasil |
| --- | --- | --- | --- |
| 3, 4 | Bab | 2 | Bab yang dibuka satu anggota bisa dipilih kelompoknya. Saat anggota itu keluar, kelompok kembali ke babnya sendiri. Bab yang belum dibuka siapa pun ditolak |
| 5 | Dua orang berebut kursi terakhir | 3 | Satu masuk, yang lain mendapat "This group is full" dan "Find Another" membawanya ke kelompok terbuka paling penuh |
| 6 | Hanya satu orang menekan Ready | 3 | Berangkat sendiri tepat 30 detik kemudian |
| 7 | Pemimpin keluar | 3 | Yang berikutnya memimpin. Tanda siap dan hitungannya tidak diulang |
| 8 | Semua keluar | 3 | Tidak ada kelompok yang tertinggal |
| 9 | Menyusul teman | 2 | Kelompok di lobby yang sama langsung dimasuki. Yang di server cerita ditawarkan. Yang penuh atau selesai mendapat pesan, juga kalau penuhnya baru terjadi saat tombolnya ditekan |
| 10 | Pindah digagalkan untuk semua | 3 | 12 percobaan, berhenti di detik ke-29. Kelompok dan tanda siapnya tetap. "Try Again" berhasil, dan tidak pernah berangkat sendiri |
| 10 | Pindah digagalkan untuk satu orang | 3 | Dua orang berangkat, yang tertinggal mendapat "Rejoin" ke server yang sama |
| 11 | Koneksi putus di server cerita | 2 | Kursinya tercatat 180 detik, dan jumlah pemain di server cerita ikut berubah |
| 12 | Sentuhan, mouse, keyboard, gamepad | 1 | Membuka, menutup, berangkat, dan "Stay Here" di HP kecil tiruan (tegak dan mendatar), PC, dan Xbox tiruan. Di gamepad tombol utama sudah terpilih, dan pilihan tidak meloncat saat isinya berubah |
| 13 | Pesan palsu | 2 | Masuk kelompok Friends orang lain, memilih bab tanpa memimpin, kata dan angka karangan, dan 500 pesan sekaligus: ditolak, kelompoknya tidak berubah |
| 14 | Akhir bab | 3 | Yang kembali berangkat dalam 3 detik. Yang diam kembali tepat di detik ke-30. Yang lanjut memulai bab berikutnya di server yang sama |
| | Orang yang tidak diundang | 2 | Teman boleh tinggal. Orang asing dikirim ke lobby, dan dikeluarkan kalau 30 detik tidak berhasil |
| | Mode Cerita | 3 | Pilihan di lobby ikut ke server cerita |

Yang ketahuan di sini dan sudah diperbaiki: gambar tombol gamepad berwarna putih di atas kotak krem sejak tema gelap dipakai, dan "Try Again" yang muncul setelah semua orang memilih "Stay Here".

### 9. Bahasa dan narasi (1.5.0): terbukti di Studio

Diuji 1 Januari 2027 di `kit/uji/horor` dengan satu pemain. Ruang uji tidak punya rekaman, jadi suaranya dipinjam dari bunyi bawaan Studio.

| Yang diuji | Hasil |
| --- | --- |
| Memilih bahasa dengan mouse | Pilihan grafis, layar nyaman, HUD, keenam halaman setelan, teks suara, dan lobby langsung berbahasa Indonesia |
| Kalimat yang terlewat | Tidak ada di layar yang dibuka. Yang tersisa hanya judul game dan nama tombol |
| HP kecil (Galaxy A06 tiruan) | Layar bahasa, layar nyaman, teks suara, setelan, dan lobby muat |
| Suara menurut bahasa | Rekaman Indonesia, rekaman Inggris, suara sementara, dan teks saja, masing-masing terpilih dengan benar |
| Ucapan dari tempat di dunia | Puncak 0,138 dari 8 studs, 0,063 dari 40 studs, dan 0 dari 120 studs |
| Musik selama ada yang bicara | Turun dari 0,442 ke 0,199, lalu kembali |
| Dikejar monster | Ucapan biasa menunggu, "Run!" tetap diputar, dan yang terpotong diulang setelah tenang |
| Skenario `hide retry` | 32 dari 32 lulus |

Yang ketahuan di sini dan sudah diperbaiki: **di PC kursor terkunci di tengah layar selama loading**, karena kameranya dari mata tokoh, jadi pilihan grafis pun tidak pernah bisa diarahkan. Ucapan mendesak juga sempat tertahan di belakang ucapan biasa selama dikejar.

### Belum diuji

- **Bahasa dan narasi:** rekaman suara sungguhan yang diunggah, dua pemain dengan bahasa berbeda dalam satu kelompok, layar bahasa dengan gamepad, dan pilihan yang tersimpan di server Roblox asli.
- **Modul horor:** empat pemain sekaligus (RAM komputer ini tidak cukup untuk lima jendela Studio), server Roblox asli, HP asli, dan dua monster sekaligus. Seram atau tidaknya hanya bisa dinilai orang.
- Bagian 2, 5, dan 6 dengan tokoh R15, dan sejak disalin ke plugin ini.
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
| Modul horor | `horor` |
| HUD, setelan, info tombol, input, loading, transisi, sambung ulang | `standar-hud` |
| Low, Medium, High | `performa-game` |
| Efek bertingkat dan gesture R15 | `standar-visual` |
| Undang teman dan foto bareng | `game-director` (`references/alur-bermain.md`) |
| Tema dari `theme.json` | `alat-mcp` |
| Berkas ID DEV dan LIVE | `peluncuran` |
