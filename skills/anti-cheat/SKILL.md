---
name: anti-cheat
description: Pencegahan curang yang wajib, Server Authority, tindakan bertahap, dan uji cheat.
user-invocable: false
---

# Anti-cheat: adil sejak dirancang

Tidak ada game yang kebal cheat sepenuhnya. Targetnya: curang tidak menguntungkan, tidak merusak permainan orang lain, dan pemain jujur tidak pernah kena hukuman. Tekniknya ada di skill `roblox-security`. Bagian ini menentukan apa yang wajib.

**Prinsip:** perangkat pemain hanya mengirim keinginan, misalnya "owner menekan serang". Server yang menghitung hasilnya.

| Kecurangan | Pencegahan wajib |
| --- | --- |
| Menambah uang, barang, atau level | Semua nilai dan harga hanya ada dan dihitung di server |
| Mengirim data palsu atau terlalu sering | Setiap remote memeriksa jenis, batas nilai, keadaan pemain, dan kecepatan kirim |
| Lari cepat, terbang, tembus dinding, teleport | Server Authority, atau server memeriksa jarak dan mengembalikan ke posisi wajar terakhir |
| Kena serang dari jauh atau tembus dinding | Server memeriksa jarak, arah, penghalang, dan jeda serangan |
| Mengambil barang atau menekan tombol dari jauh | Server memeriksa jarak dan jeda, termasuk untuk `ProximityPrompt` dan `ClickDetector` |
| Finis atau rekor palsu | Server mencatat titik lintasan berurutan dan waktu tercepat yang mungkin. Rekor yang meragukan tidak masuk papan peringkat |
| Menggandakan barang atau pembelian | Transaksi sekali proses, aman saat keluar mendadak |
| AFK atau bot untuk hadiah | Hadiah butuh permainan nyata dan ada batas wajarnya |
| Mengintip rahasia dan isi yang belum rilis | Tidak pernah dikirim ke perangkat pemain atau game LIVE |

- **Pilih di TDD.md sebelum menulis kode:** horor cerita untuk satu kelompok teman cukup dengan pemeriksaan server, karena yang dirugikan pemain curang hanya kelompoknya sendiri. Yang wajib tetap di server: monster, titik simpan, barang, bab yang terbuka, dan pembelian. Server Authority hanya dipertimbangkan kalau ada kejaran antarpemain, dan harus terbukti lancar dengan R15 di HP murah. Mengubahnya di tengah jalan mahal.
- **Kontrol tetap terasa langsung.** Efek dan animasi boleh tampil duluan di perangkat pemain, sedangkan hasilnya menunggu server.
- **Tindakan bertahap:** abaikan data yang salah, perbaiki keadaannya, tahan hadiah atau rekornya, lalu keluarkan setelah beberapa bukti kuat. Satu tanda saja tidak cukup, karena koneksi buruk bisa terlihat seperti cheat.
- Di rilis pertama, kecurigaan dicatat dulu untuk melihat apakah pemain jujur ikut terkena. Ban permanen hanya atas keputusan owner, dengan buktinya.
- Aset atau skrip dari luar dibaca dulu seluruhnya, karena bisa membawa pintu belakang.
- **Uji cheat:** agent QA berperan sebagai pemain curang di game DEV dan mencoba setiap baris di tabel yang berlaku untuk game itu. Lalu uji sebaliknya: pemain jujur dengan koneksi lambat tidak boleh dikeluarkan atau kehilangan hadiah.
