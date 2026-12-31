# Layar loading: kesan pertama

**Pemain tidak pernah melihat dunia yang sedang dirakit:** tanpa benda bermunculan, tekstur abu-abu, avatar jatuh, atau HUD yang meloncat. Layar loading menutup semuanya sampai pemandangan pertama benar-benar siap.

| Saat | Yang dilihat pemain |
| --- | --- |
| Masuk game | Layar loading sendiri langsung menggantikan milik Roblox: gambar utama game, logo bergerak, musik tema yang masuk pelan, dan kemajuan yang jujur |
| Menunggu | Gambar cara main atau cerita singkat yang berganti, dan satu hal kecil yang bisa disentuh. Pemain baru memilih Low, Medium, atau High di sini, jadi waktunya terpakai |
| Dunia terbuka | Transisi khas game, misalnya awan terbuka, lalu kamera turun ke karakter yang sudah berdiri. Ini bagian dari momen wow pertama |
| Pindah map, ronde, atau respawn | Transisi pendek dengan gaya yang sama. Tujuan dimuat dulu, baru karakter dipindah |
| Pindah place | Layar teleport buatan sendiri, supaya tidak kembali ke layar bawaan Roblox |

- **Urutan membuka layar:** data pemain siap, area sekitar titik muncul selesai dimuat, model dan tekstur yang terlihat dari sana siap, avatar dan HUD siap, FPS stabil sebentar, baru layar dibuka.
- **Muat yang terlihat saja.** Layar loading dibuat ringan dan ditaruh di `ReplicatedFirst`. Pramuat hanya untuk UI, avatar, dan area awal, bukan seluruh map. Sisanya dimuat sambil bermain, dari yang terdekat.
- **Yang jauh tidak muncul mendadak.** Pakai model jarak jauh (SLIM), kabut yang cocok dengan suasana, dan susunan map yang menutupi area yang belum siap.
- **Tidak menahan pemain.** Target tetap di bawah 15 detik di HP murah. Kalau lewat, tampilkan tombol "Play now" setelah area aman untuk dipijak. Kalau satu aset gagal dimuat, permainan tetap jalan. Jangan menambah waktu tunggu palsu, dan pemain lama yang masuk lagi boleh melewati animasinya.
- Tidak ada iklan atau penawaran shop di layar loading. Hormati Reduce Motion, dan siapkan versi untuk layar HP, PC, dan TV.
- **Uji:** rekam dari klik Play sampai 10 detik setelah bermain, di Low dan High, dengan koneksi lambat dan tanpa cache. Putar pelan: tidak boleh ada satu pun gambar yang memperlihatkan dunia setengah jadi. Ulangi untuk respawn dan pindah map, lalu minta owner mengecek di HP asli.

# Simpan dan sambung ulang

- Kemajuan disimpan berkala, saat keluar, dan segera setelah pembelian. Setelah koneksi putus, pemain kembali tanpa kehilangan kemajuan tersimpan, dan ke ronde yang sama kalau masih berjalan.
- Uji dengan memutus koneksi di tengah ronde dan tepat setelah membeli. Hasilnya tidak boleh hilang atau ganda.
