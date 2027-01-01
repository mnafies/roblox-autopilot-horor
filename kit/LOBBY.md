# Lobby, kelompok 1-4 orang, dan server cerita

Aturan bagi pemain (urutan langkah, batas waktu, dan keadaan khusus) ada di `skills/game-director/references/alur-bermain.md` dan tidak diulang di sini. Berkas ini menjelaskan cara memakainya. Buktinya ada di [SPEK.md](SPEK.md) bagian "Lobby dan kelompok", dan yang belum terbukti tertulis di akhir berkas ini.

## Dua place dengan skrip yang sama

| Place | Setelan di Creator Hub | Isinya |
| --- | --- | --- |
| Lobby (place awal) | Paling banyak 20 pemain | Kelompok, pilihan bab, undangan, shop |
| Cerita | Paling banyak 4 pemain. Audience, Access Settings, Access Control for Places: "Secure within universe only", supaya orang luar tidak bisa langsung masuk ke server cerita | Semua bab. Satu server untuk satu kelompok |

Nomor kedua place diisi di `Shared/Ids`, untuk DEV dan LIVE masing-masing:

```luau
places = { lobby = 0, story = 0 },
```

`Place.role` lalu menjawab server ini yang mana: `"Lobby"`, `"Story"`, atau `"Single"`. **Selama nomornya 0, game berjalan tanpa lobby** (`"Single"`): cerita langsung mulai di satu place. Itu cukup untuk tahap 1 dan 2. Di Studio, attribute `KitPlace` di Workspace (`"Lobby"` atau `"Story"`) menggantikan nomornya.

```luau
-- Server/Main.server
Kit.start()
if Place.role == "Lobby" then
	LobbyWorld.build() -- milik game
	Lobby.start()
else
	World.build()
	Story.start()
	Between.start()
	Monster.spawn("Walker", model)
	task.spawn(Arrival.beginAsync) -- pengganti Story.begin
end

-- Client/Main.client
Kit.start()
if Place.role == "Lobby" then
	Lobby.start()
	Kit.ready()
	Lobby.readyAsync()
else
	Story.start()
	Between.start()
	Kit.ready()
	Story.readyAsync()
end
```

Di `GameConfig.actions`, `where = "Story"` atau `where = "Lobby"` membatasi sebuah tombol ke salah satunya. Lari, jongkok, dan senter tidak muncul di lobby, dan tombol `Group` tidak muncul di cerita. Di place tanpa lobby, tombol cerita tetap ada.

## Akhir bab

```luau
Chapters.finish() -- menyimpan, sebelum siapa pun melihat layarnya
local on = Between.askAsync({ answer = "Satu jawaban cerita.", next = "Nama bab berikutnya" })
if #on > 0 then
	NextWorld.build() -- peta bab berikutnya, milik game
	Chapters.begin(2)
end
```

`askAsync` menjawab siapa yang lanjut, paling lama 30 detik. Yang memilih "Back to Lobby" langsung berangkat, dan yang diam menyusul setelah waktunya habis. Setelah bab terakhir, `next` dikosongkan: yang tampil hanya "Back to Lobby".

## Modul

| Berkas | Tugas |
| --- | --- |
| `Shared/Kit/GroupRules` | Aturan murni: kursi, pemimpin berikutnya, tanda siap, hitungan 30 detik, "Find Group", dan siapa yang boleh tinggal. Dites di `kit/uji/murni.luau` |
| `Shared/Kit/Place` | Server ini lobby, cerita, atau keduanya jadi satu |
| `Server/Kit/Lobby` | Semua kelompok di satu server lobby, tawaran menyusul teman dan "Rejoin", lalu berangkat. `Lobby.ask(player, "Ready", 1)` untuk pintu atau papan di dunia lobby. `Lobby.groupOf(player)` |
| `Server/Kit/Mover` | Pindah server: simpan dulu, pindah bersama, coba lagi, dan berhenti setelah 30 detik |
| `Server/Kit/GroupStore` | Siapa yang ditunggu di server cerita, dan di mana seseorang bermain. Di MemoryStore, hilang sendiri setelah beberapa menit |
| `Server/Kit/Friends` | Teman dan anggota party, ditanyakan di server |
| `Server/Kit/Story/Arrival` | Server cerita: menunggu kelompoknya, memulai bab yang dipilih, menyimpan kursi 180 detik, menolak orang yang tidak diundang, dan `toLobbyAsync` |
| `Server/Kit/Story/Between`, `Client/Kit/Story/Between` | Layar akhir bab |
| `Client/Kit/Lobby` | Panel kelompok, layar berangkat, dan pesan kalau gagal |

Pemain kembali ke lobby juga lewat Settings, More, "Back to Lobby". Menutup server cerita (pembaruan game) mengirim semua orang ke lobby dengan titik simpan terakhirnya.

## Yang diputuskan server

- Perangkat hanya mengirim keinginan: satu kata dari daftar dan satu angka. Kursi, pemimpin, bab yang terbuka, dan waktu berangkat dihitung di server dari data tersimpan.
- Kelompok Friends diperiksa saat masuk, bukan hanya disembunyikan dari daftar.
- Server cerita membaca isi kelompok dari MemoryStore, bukan dari titipan teleport. Titipan undangan hanya berisi siapa yang mengundang, dan hanya dipakai untuk mencari kelompoknya.
- Kemajuan tidak pernah ikut dikirim. Tiap pemain membuka datanya sendiri di server tujuan.

Dicek ke dokumentasi Roblox 1 Januari 2027 ([teleport](https://create.roblox.com/docs/projects/teleport), [undangan](https://create.roblox.com/docs/production/promotion/invite-prompts)): teleport bisa gagal setelah `TeleportAsync` berhasil, jadi satu-satunya bukti seseorang sudah pergi adalah ia tidak ada lagi di server. `LaunchData` paling panjang 200 karakter dan bisa baru terbaca beberapa detik setelah teman masuk.

## Mencobanya di Studio

Rakit `kit/uji/horor`, buka, lalu isi attribute `KitPlace` di Workspace sebelum Play. Pindah server dan daftar teman dimainkan oleh `Server/Groups` di ruang uji itu, jadi bisa dibuat gagal dengan sengaja:

```luau
StudioTestService:ExecuteMultiplayerTestAsync(3, { scenario = "seats move", people = 3 }) -- KitPlace = "Lobby"
```

Skenario lobby: `refuse`, `seats`, `move`, `offers`. Skenario cerita: `arrive`, `between`, `lost`, `guest`, dengan `record` berisi kelompoknya.

## Belum terbukti

Butuh dua place yang sudah diunggah dan akun kedua, jadi dicoba bersama owner di DEV sebelum rilis:

1. Pindah sungguhan ke server cerita dan kembali, termasuk data yang dilepas server lama dan dibuka server baru.
2. Undangan sungguhan: di server lobby mana teman itu muncul, dan apakah ia lalu ditawari masuk ke kelompok yang benar.
3. Dua server lobby sekaligus, dan party.
4. Kembali lewat "Rejoin" setelah koneksi putus.
5. Pembaruan game saat orang sedang bermain.
6. Empat orang sekaligus.
