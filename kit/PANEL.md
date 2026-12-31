# Owner Panel di Kit dasar

Aturan dan isinya ada di `skills/owner-panel`. Berkas ini menjelaskan cara kerjanya di kit, cara game memakainya, dan buktinya.

## Cara kerja

| Bagian | Berkas (di `Server/Kit`) | Isi |
| --- | --- | --- |
| Aturan murni | `PanelRules`, `PanelGifts` | Hak tiap peran, batas per jam dan per hari, hadiah sekali proses, penggabungan saat memulihkan data. Dites tanpa Studio |
| Keadaan hidup | `Live` | Sakelar, Emergency, dan pengali koin yang dibaca `Economy` dan game |
| Inti | `Panel/Panel` | Satu pintu untuk semua tindakan: peran, hak, isian, sasaran, ronde yang sama, alasan, sekali proses, batas, lalu log |
| Penyimpanan | `Panel/Store`, `Panel/Log`, `Panel/People` | Tim, keadaan bersama, log per hari, catatan per pemain |
| Tab | `Panel/Tabs/*` | Tiap tab berisi halaman dan tindakannya sendiri |
| Tampilan | `Panel/View` | Satu penggambar umum. Hanya disalin ke perangkat anggota tim |

**Halaman digambar dari server.** Server mengirim daftar isi (angka, baris, tombol, isian), dan `View` menampilkannya. Pemain biasa tidak menerima kode panel maupun isinya.

**Hak dicek di data tersimpan.** Setiap tindakan anggota tim mengubah satu catatan miliknya (`Member_<id>`) secara atomik: peran, pembekuan, dan jatahnya diperiksa di situ. Jadi anggota yang dicopot langsung ditolak di semua server, dan pindah server tidak mengisi ulang jatah. Pesan antar-server hanya mempercepat tampilan. Setiap server juga membaca ulang tim dan keadaan bersama setiap 45 detik.

## Yang diisi game

Semua boleh dikosongkan. `GameConfig.panel`:

| Isian | Gunanya |
| --- | --- |
| `level` | Nama data pemain yang ditampilkan sebagai level |
| `hide` | Tab yang tidak cocok dengan game ini |
| `switches` | Sakelar milik game (mode, map): `{ name, label }`. Dibaca dengan `Live.isOn(name)` |
| `messages` | Pengumuman siap pakai |
| `rules`, `appeal` | Aturan game dan cara mengajukan banding. Tampil di menu pemain, tab More |
| `adminCoins`, `adminItems` | Batas hadiah harian Admin |
| `together` | Tantangan bersama: `{ goal, reward }` |

Dari skrip server game:

| Fungsi | Gunanya |
| --- | --- |
| `Panel.round(function(player) return id end)` | Ronde pemain sekarang, supaya anggota tim tidak bisa menindak lawannya |
| `Panel.evidence(function(player) return { "..." } end)` | Catatan kejadian yang ikut tersimpan saat menghukum |
| `Events.add(nama, { label, start, stop })` | Event milik game, misalnya boss |
| `Session.counts(player)` | False kalau pemain itu memakai Creator Tools. Tanyakan sebelum mencatat rekor |

Owner ditentukan `Ids.owner`. Tidak ada tindakan yang bisa mengubahnya.

## Keputusan

- Catatan tim tentang pemain dan alasan laporan berupa pilihan, bukan teks bebas, supaya tidak ada data pribadi pemain yang tersimpan. Teks bebas hanya untuk pengumuman owner, dan selalu disaring.
- Moderator melihat Dashboard, Players, dan Reports. Admin ditambah Suspicious, Events, Gifts, dan Announce. Sisanya hanya owner.
- Moderator tidak bisa menindak sesama Moderator. Admin tidak bisa menindak sesama Admin. Tidak ada yang bisa menindak owner atau dirinya sendiri.
- Melewati batas per jam membekukan akses. Melewati jatah hadiah harian hanya ditolak.
- Siapa yang melapor tidak disimpan di catatan orang yang dilaporkan, supaya tidak bocor ke tim.
- Produk Robux yang sudah dibayar tetap diberikan saat shop ditutup.
- Log disimpan per hari. Tidak ada tindakan untuk menghapusnya. Saat Roblox meminta data pemain dihapus, namanya di log diganti "Deleted player".
- Saat data pemain dihapus, nama lamanya dicari di log, karena Roblox tidak lagi menyebut nama akun yang sudah tidak ada. Tindakan yang menyebut pemain harus mencatat id-nya: lewat `target`, atau `about` di jawabannya.

## Bukti di Studio (31 Desember 2026)

Dicoba dengan satu dan dua pemain di place uji.

- **Peran:** diangkat, diubah, dicopot, dan dibekukan. Panel hilang dari perangkat saat hak dicabut, termasuk di tengah terbang atau merekam video.
- **Penolakan:** pemain biasa ditolak di 47 dari 47 tindakan dan 17 dari 17 halaman. Moderator ditolak di 38 tindakan, dan Admin di 27 tindakan khusus owner. Admin yang baru dicopot ditolak di 47 dari 47 tindakan (satu di antaranya tanpa jawaban) dan 17 dari 17 halaman, dan datanya tidak berubah.
- **Penyalahgunaan:** semua baris tabel di `owner-panel` dicoba. Admin yang melewati batas per jam dibekukan otomatis dan owner diberi tahu.
- **Tindakan:** satu atau lebih dari setiap tab, termasuk Emergency, hadiah untuk pemain yang sedang keluar, kode hadiah, pulihkan data, pembatalan tindakan satu anggota, tonton pemain, tantangan bersama, serta event dan pesan yang dijadwalkan.
- **Peringatan:** 4 pembelian gagal dan 22 error sampai di Dashboard. Ambangnya 3 per jam dan 20 per sepuluh menit.
- **Hapus data:** nama seorang mantan Moderator hilang dari semua baris log hari itu, dari teksnya, dan dari catatan pemain yang pernah ditindaknya.
- **Tampilan:** HP tegak, HP mendatar, HP berponi, tablet, PC, dan 1080p dengan gamepad. Di HP semua tab diperiksa: tidak ada teks terpotong dan tidak ada tombol di bawah 40 piksel. Di tablet baru Dashboard.

### Bukti di server Roblox asli (31 Desember 2026)

Satu pemain (owner), place uji versi 40, privat. Pertanyaannya lewat `LiveDoor`, dan Q, F, G ditekan di jendela Roblox.

- Ke-13 halaman terbuka, konsol server 0 error dan 0 peringatan. Pemuatan 2,6 detik, ping 18 ms.
- **Filter teks asli:** kalimat biasa utuh, kalimat dengan nomor telepon palsu menjadi `####` seluruhnya, dengan saran memakai kata lain.
- **Darurat:** event dan hadiah ditolak selama menyala, dan terbuka lagi sesudahnya. Toko ditutup dan dibuka, tim dijeda dan dilanjutkan.
- **Kode hadiah** dikirim dua kali: 7 koin, sekali. Double coins: 10 koin bernilai 20.
- Pesan ke semua server, cuaca, waktu, empat Moment, sorotan, terbang, Pin, dan tambah lalu copot anggota lewat nama pengguna.
- **Curang:** lompat ke koin (2 kali) dan ke balik tembok lalu balik, teleport, buka peti dari jauh, lari 80, terbang, 14 nilai palsu, 300 pesan beli. Tidak ada koin jauh atau peti yang didapat, ditarik mundur 9 kali, dan hadiah ditahan. Pemain jujur: 10 dari 10 koin, ditarik 0 kali, skor 0.
- **Pindah server** ke server sendiri lalu kembali: koin dan barang ikut, kunjungan bertambah satu setiap kali.
- **Ditemukan di sini:** beberapa tombol selalu ditolak, misalnya Ignore dan catatan tim pada nama sendiri. Sejak 1.1.2, `Panel.open` membuang tombol yang pasti ditolak, dan owner boleh menutup laporan atau tanda tentang dirinya sendiri (`own`). Diuji di Studio sebagai owner, admin, dan moderator. Tindakannya tetap diperiksa server saat datang.

### Belum diuji

Semuanya butuh server Roblox asli. Yang butuh akun kedua ditunda sampai ada game yang publik, dan langkahnya ada di `skills/peluncuran/references/setelah-rilis.md` di repo plugin.

- Penolakan untuk pemain biasa dan tampilan panel milik Moderator. Keduanya lulus di Studio dengan dua pemain.

- Ban sungguhan. Di Studio, Roblox hanya menulis bahwa ban akan berhasil di server asli.
- Dua server yang hidup bersamaan dengan pemain di keduanya: pesan antar-server, pencopotan di server lain, dan jumlah server.
- Bisu chat antara dua akun asli, dan produk Robux asli.
- Pembacaan data tim dan log saat jumlahnya besar.
