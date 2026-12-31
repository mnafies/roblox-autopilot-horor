# Layar loading: kesan pertama

**Pemain tidak pernah melihat dunia yang sedang dirakit:** tanpa benda bermunculan, tekstur abu-abu, avatar jatuh, atau HUD yang meloncat. Layar loading menutup semuanya sampai pemandangan pertama benar-benar siap.

| Saat | Yang dilihat pemain |
| --- | --- |
| Masuk game | Layar loading sendiri langsung menggantikan milik Roblox: satu gambar tempat yang tenang, logo, suasana yang masuk pelan, dan kemajuan yang jujur. Tidak ada kejutan di sini |
| Menunggu | Pemain baru memilih Low, Medium, atau High dan pilihan nyaman, dengan peringatan isi di sebelahnya, jadi waktunya terpakai |
| Dunia terbuka | Transisi khas game, misalnya pintu atau mata yang terbuka, langsung dari mata tokoh yang sudah berdiri |
| Pindah tempat, bab, atau mengulang | Transisi pendek dengan gaya yang sama. Tujuan dimuat dulu, baru karakter dipindah |
| Pindah place | Layar teleport buatan sendiri, supaya tidak kembali ke layar bawaan Roblox |

- **Urutan membuka layar:** data pemain siap, area sekitar titik muncul selesai dimuat, model dan tekstur yang terlihat dari sana siap, avatar dan HUD siap, FPS stabil sebentar, baru layar dibuka.
- **Muat yang terlihat saja.** Layar loading dibuat ringan dan ditaruh di `ReplicatedFirst`. Pramuat hanya untuk UI, avatar, dan area awal, bukan seluruh map. Sisanya dimuat sambil bermain, dari yang terdekat.
- **Yang jauh tidak muncul mendadak.** Pakai model jarak jauh (SLIM), kabut yang cocok dengan suasana, dan susunan map yang menutupi area yang belum siap.
- **Tidak menahan pemain.** Target tetap di bawah 15 detik di HP murah. Kalau lewat, tampilkan tombol "Play now" setelah area aman untuk dipijak. Kalau satu aset gagal dimuat, permainan tetap jalan. Jangan menambah waktu tunggu palsu, dan pemain lama yang masuk lagi boleh melewati animasinya. Yang melanjutkan cerita melihat ringkasan pendek: tujuan sekarang dan satu kalimat cerita.
- Tidak ada iklan atau penawaran shop di layar loading. Hormati Reduce Motion, dan siapkan versi untuk layar HP, PC, dan TV.
- **Uji:** rekam dari klik Play sampai 10 detik setelah bermain, di Low dan High, dengan koneksi lambat dan tanpa cache. Putar pelan: tidak boleh ada satu pun gambar yang memperlihatkan dunia setengah jadi. Ulangi untuk respawn dan pindah map, lalu minta owner mengecek di HP asli.

# Simpan dan sambung ulang

- Kemajuan disimpan berkala, saat keluar, dan segera setelah pembelian. Titik simpan cerita diatur di `kejar-dan-mati.md` milik skill `horor`. Setelah koneksi putus, pemain kembali tanpa kehilangan kemajuan tersimpan, dan ke kelompok yang sama kalau masih bermain.
- Uji dengan memutus koneksi di tengah bab, di tengah kejaran, dan tepat setelah membeli. Hasilnya tidak boleh hilang atau ganda.
