# Pasang di Roblox

Dikerjakan owner dari atas ke bawah saat `rilis`, dan boleh dicentang dari dashboard. Isi yang masih "belum" dilengkapi agent sebelum game siap review. Nama menu dicek di dokumentasi Roblox pada 31 Desember 2026, jadi cek lagi sebelum dipakai.

**CD** berarti Creator Dashboard, https://create.roblox.com/dashboard/creations, lalu pilih game LIVE.

## 1. Sebelum menyentuh LIVE

- [ ] P01 Cadangan lengkap sudah dibuat dan terbukti bisa dibuka
- [ ] P02 Verifikasi umur akun dan 2FA sudah aktif
  - Restricted 18+: owner, kolaborator, dan penguji semuanya sudah terverifikasi 18+
- [ ] P03 Game LIVE dibuat dengan pemilik yang sama seperti DEV, dan masih privat
  - Pemilik: belum
- [ ] P04 ID pass, produk, badge, dan aset LIVE sudah masuk ke satu berkas ID di `src/shared`
  - Berkas: belum

## 2. Setelan LIVE

- [ ] P05 Avatar dikunci ke R15, di place lobby dan place cerita
  - Halaman: Studio, Avatar Settings
  - Klik: ⋯, lalu R15 Only
- [ ] P06 Kedua place diisi jumlah pemain dan aksesnya
  - Jumlah pemain: CD, Configurations > Places > pilih place > Access. Lobby (place awal) paling banyak 20, cerita paling banyak 4
  - Akses: CD, Audience > Access Settings > Access Control for Places, lalu pilih Secure within universe only. Orang luar tidak bisa langsung masuk ke server cerita
  - Nomor kedua place sudah masuk ke `places` di berkas ID
- [ ] P07 Akses data dari Studio dimatikan di LIVE
  - Halaman: Studio, File > Experience Settings > Security
  - Klik: matikan Enable Studio Access to API Services. Di DEV boleh menyala, di LIVE jangan, karena Studio memakai data pemain sungguhan
- [ ] P08 Fitur ban siap dipakai
  - Halaman: CD, Moderation > Bans
  - Klik: pastikan halamannya terbuka. Pakai halaman ini kalau Owner Panel bermasalah: Add users, isi User ID dan alasan, lalu Apply Ban
- [ ] P09 Semua aset punya izin dipakai di LIVE
  - Halaman: CD, buka aset yang berstatus Restricted, lalu bagian izinnya
  - Klik: beri izin ke game LIVE. Izin ini tidak bisa dicabut
- [ ] P10 Bahasa dan terjemahan otomatis menyala
  - Halaman: CD, Localization > Settings
  - Klik: nyalakan Capture text from experience UI while users play, dan Use Translated Content. Lalu pilih semua bahasa yang didukung di tab Languages
  - Tabel teks cerita diunggah dari `art-source/teks/cerita.csv`. Terjemahan Indonesia yang sudah owner setujui ikut di dalamnya
- [ ] P11 Perangkat yang didukung sudah dipilih
  - Perangkat: HP, tablet, PC, dan konsol yang sudah lulus uji
- [ ] P12 Kuesioner rating diisi lengkap, dan hasil Preview sesuai tujuan
  - Halaman: CD, Publish settings > Content ratings
  - Berkas: `peluncuran/RATING.md`
  - Jangan memilih jalan pintas "Content May Vary". Kalau hasilnya tidak sesuai, berhenti dan beri tahu agent

## 3. Bahan toko

- [ ] P13 Nama, teks promosi, genre, dan deskripsi
  - Halaman: Studio, File > Publish
  - Berkas: `peluncuran/TEKS.md`
- [ ] P14 Ikon
  - Halaman: CD, Configurations > Places > place awal > Icon
  - Berkas: belum
- [ ] P15 Thumbnail, 2-5 gambar aktif
  - Halaman: CD, Configurations > Places > place awal > Thumbnails
  - Berkas: belum
- [ ] P16 Trailer
  - Halaman: CD, Configurations > Places > place awal > Videos
  - Berkas: belum. Kuotanya tiga unggahan per bulan
- [ ] P17 Pass, produk, dan badge: nama, deskripsi, gambar, dan harga
  - Berkas: `peluncuran/TEKS.md`

## 4. Coba LIVE selagi masih privat

- [ ] P18 Masuk, tekan Start Story, lalu main sampai titik simpan kedua
- [ ] P19 Keluar, masuk lagi, tekan Continue, dan muncul di titik simpan itu
- [ ] P20 Buka shop, dan harga serta gambarnya benar
- [ ] P21 Buka Owner Panel dengan akun owner
  - Klik: tombol bintang di kanan atas. Kalau tidak ada, cek `owner` di bagian LIVE `Ids`
  - Akun kedua tidak boleh melihat tombolnya

## 5. Buka untuk umum

- [ ] P22 Publish
  - Halaman: Studio, File > Publish
  - Klik: tulis nama versinya, lalu Publish
- [ ] P23 Atur siapa yang boleh main
  - Halaman: CD, Publish settings > Manage Audience
  - Klik: Manage access, lalu Save Changes
  - **Lewati halaman Kids & Select.** Game ini sengaja tidak didaftarkan ke sana, jadi hanya terbuka untuk 16 tahun ke atas
- [ ] P24 Server privat
  - Halaman: CD, Audience > Advanced Settings. Baru bisa dinyalakan setelah game publik
  - Klik: Allow private servers. Harga: belum
- [ ] P25 Pantau error dan data selama satu jam pertama

## Kalau rilis bermasalah

1. CD, Configurations > Places > pilih place > Version History, lalu klik Restore pada versi terakhir yang sehat.
2. Buka place itu di Studio, lalu File > Publish. Restore saja belum menerbitkan versinya.
3. CD, Configurations > Server management > Restart Servers, dan pilih Restart only servers with outdated versions.
4. Kalau data pemain ikut rusak, jadikan game privat dulu lewat Manage Audience, lalu minta agent memeriksanya.
