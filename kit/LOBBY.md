# Modul Lobby dan Room

> **Status: belum dibuat.** Ini pekerjaan tahap 5. Berkas ini spesifikasinya, supaya game yang butuh room sekarang memakai nama dan aturan yang sama.

Aturan bagi pemain (urutan langkah, batas waktu, dan keadaan khusus) ada di `skills/game-director/references/alur-bermain.md` dan tidak diulang di sini. Berkas ini menjelaskan apa yang harus dibuat di Kit.

## Yang dipakai game

| Alur game | Yang aktif |
| --- | --- |
| Langsung main di satu dunia | Tidak ada. Tanpa `GameConfig.rooms`, kedua modul tidak menyala dan tidak menambah layar atau remote |
| Lobby dan room di server yang sama | `where = "SameServer"` |
| Lobby, lalu room pindah server | `where = "OwnServer"`, dengan place pertandingan di `Ids` |

Game hanya mengisi konfigurasi dan empat fungsi. Alur, layar, batas waktu, dan keadaan khusus milik Kit.

```luau
-- Shared/GameConfig
rooms = {
	where = "SameServer", -- or "OwnServer"
	size = { min = 1, max = 4 },
	open = 6, -- rooms in one server at the same time
	modes = { { id = "Classic", name = "Classic", maps = { "Stairs", "Bridge" } } },
	pickMap = "Host", -- or "Vote"
	lateJoin = true, -- false: they watch until the next round
	names = { first = { "Sunny", "Sleepy" }, second = { "Teapot", "Ladder" } },
},

-- Server/Main.server
Room.setGame({
	prepareAsync = function(room) end, -- builds the arena behind the countdown
	start = function(room) end,
	joined = function(room, player) end, -- late, or back after a lost connection
	cleanUp = function(room) end,
})
Room.finish(room, results) -- the game says when a round is over
```

## Modul

| Berkas | Tugas |
| --- | --- |
| `Shared/Kit/RoomRules` | Aturan murni tanpa Studio: pilihan Quick Play, kursi, host berikutnya, menyusun nama dari nomor, dan apa yang terjadi saat waktu habis. Semua bisa dites di `kit/uji/murni.luau` |
| `Server/Kit/Room` | Satu room: anggota, host, map, tanda siap, hitung mundur, main, hasil, main lagi. `setGame`, `finish`, `of(player)` |
| `Server/Kit/Lobby` | Daftar room di server, Quick Play, membuat, masuk, keluar, undangan, party, dan pindah server |
| `Client/Kit/Lobby` | Layar lobby, daftar room, buat room, dan isi room |
| `Client/Kit/RoomHud` | Hitung mundur, menonton, hasil, dan "Rejoin" |

Keadaan room: `Waiting`, `Countdown`, `Moving` (hanya `OwnServer`), `Playing`, `Results`. Tiap keadaan selain `Playing` punya waktu akhir di server, dan satu fungsi yang berjalan saat waktunya habis. Perangkat menghitung mundur dari waktu akhir itu.

## Memakai yang sudah ada

- **Kit:** `Remotes` untuk semua pesan, `Travel` dan `MoveCheck.teleport` untuk pindah ke arena, `Rejoin` untuk isi ronde, `PlayerData.save` sebelum pindah server, `Transition`, `Hud`, `Controls`, `Ui`, `Analytics`, dan `PerPlayer`. Jangan membuat versi kedua.
- **Yang harus ditambah di modul lama:** `Social.invite` menerima room tujuan, dan `Rejoin` bisa dipakai saat pertandingan ada di server lain. Sekarang `Rejoin` hanya mengingat pemain di server yang sama.
- **Pola teknis** di `roblox-teleport-matchmaking`: `ReservedServerId`, isi pertandingan di MemoryStore dengan kunci ID server, `TeleportInitFailed`, dan pemain yang menyusul teman (`FollowUserId`).

Dicek ke dokumentasi Roblox 1 Januari 2027 ([teleport](https://create.roblox.com/docs/projects/teleport), [undangan](https://create.roblox.com/docs/production/promotion/invite-prompts)):

- Teleport bisa gagal setelah `TeleportAsync` berhasil, dan pemain tetap di server asal. `TeleportInitFailed` memberi tahu. Percobaan ulangnya harus dibatasi.
- Titipan undangan (`LaunchData`) paling panjang 200 karakter, dan bisa baru terbaca beberapa detik setelah teman masuk. Isinya datang dari perangkat, jadi hanya dipakai untuk mencari room, tidak untuk memberi hak.
- Dokumentasi tidak menyebut di server mana teman yang diundang muncul. Jadi titipannya berisi room dan server asalnya, dan lobby memindahkan teman itu kalau ia muncul di server lain. Buktikan ini lebih dulu.
- `SocialService:GetPlayersByPartyId()` dipakai untuk memindahkan seluruh party bersama. `TeleportPartyAsync` sudah usang.

## Keamanan

- Server yang memutuskan kursi, host, keadaan, map yang sah, dan pemenang. Perangkat hanya mengirim permintaan: nomor room, nomor nama, nomor map, siap, dan keluar.
- Room Friends diperiksa dengan daftar teman di server.
- Tidak ada teks dari pemain. Nama room dikirim sebagai dua nomor.
- Server pertandingan membaca isinya dari MemoryStore, bukan dari titipan teleport.

## Selesai jika

Dicatat di STATUS.md dengan buktinya. Bagian "Studio" memakai place uji Autopilot Test.

1. Game tanpa `GameConfig.rooms` tidak berubah: tanpa layar, remote, atau kode lobby yang menyala, dan semua tes Kit yang lama tetap lulus.
2. `RoomRules` punya tes tanpa Studio untuk: Quick Play (room teman, room paling penuh, semua penuh, tidak ada room, semua arena terpakai), dua orang di kursi terakhir, host berikutnya, nomor nama yang salah, dan waktu habis di setiap keadaan.
3. Di Studio dengan dua pemain, `SameServer`: seluruh alur dari lobby sampai main lagi dan kembali ke lobby, dua room berjalan bersamaan tanpa saling mengganggu.
4. Ke-14 baris daftar uji di `alur-bermain.md` lulus di Studio, atau tertulis di "Belum diuji" dengan alasannya. Tidak ada satu pun keadaan yang membuat pemain menunggu tanpa batas.
5. `OwnServer` di Studio dengan place kedua: pindah bersama, kembali bersama, gagal untuk semua, gagal untuk satu orang, dan sebagian terlambat.
6. Setelah 20 ronde dan semua pemain keluar, jumlah room dan arena kembali nol, dan memori tidak terus naik.
7. Seluruh alur selesai dengan sentuhan saja, keyboard saja, dan gamepad saja. Layarnya dilihat di HP kecil tegak dan mendatar, PC, dan TV, dan lulus daftar `standar-hud`.
8. Pesan palsu ditolak: nomor di luar daftar, masuk room Friends, mulai tanpa menjadi host, dan 500 permintaan sekaligus.
9. Mengganti `theme.json` mengubah semua layar lobby dan room.
10. Pemeriksa jenis bersih, konsol tanpa error, versi Kit naik, dan `kit/SPEK.md` memuat modul ini. Panduan di `alur-bermain.md` bagian 8 diperbarui.
11. Di server Roblox asli, setelah ada game yang bisa dimasuki akun kedua: undangan, dua server lobby, dan kembali setelah koneksi putus. Sampai itu terjadi, ketiganya tetap tertulis di "Belum diuji".

Place kedua untuk butir 5 dibuat owner atau dengan izinnya, dan tetap privat.
