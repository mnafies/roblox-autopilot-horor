# Membuat plugin untuk genre lain

Dipakai kalau owner ingin plugin seperti ini untuk genre lain, misalnya RPG. Hasilnya **plugin baru yang berdiri sendiri**, bukan pilihan genre di plugin ini. Setiap plugin hanya tahu satu genre, jadi aturannya pendek dan tidak saling bertabrakan.

Jangan mulai tanpa diminta owner, dan jangan membuka plugin genre lain untuk menyamakan isinya.

## 1. Salin yang paling mirip, lalu ganti namanya

Pilih asal salinannya dari cara mainnya, bukan dari temanya:

| Genre baru | Salin dari | Karena |
| --- | --- | --- |
| Cerita per bab, kelompok kecil, dari awal sampai tamat | Plugin ini | Bab, titik simpan, lobby, dan uji dengan orang sudah ada |
| Dunia yang dimainkan berulang, banyak pemain satu server | `roblox-autopilot` | Alur, kit, dan rubriknya untuk game yang diulang |

Salin ke folder baru di luar folder ini, dengan riwayat Git yang baru. Lalu ganti lima hal ini **sebelum** mengubah isinya:

| Yang diganti | Tempatnya |
| --- | --- |
| Nama plugin dan marketplace | `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json`, `README.md` |
| Awalan perintah `/nama-plugin:` | Semua skill, templat, dan README |
| Folder data di komputer | `dashboard/`, `hooks/`, `skills/cadangan/` |
| Alamat dashboard (nomor port) | `dashboard/`, `README.md`, tes |
| Repo GitHub | `plugin.json`, `README.md`. Repo privatnya dibuat owner atau dengan izinnya |

Setelah itu `python tests/cek_isi.py` harus bersih. Tesnya menolak rujukan ke plugin asal, jadi ganti daftar nama yang ditolak di berkas itu lebih dulu. Commit di sini, supaya perubahan genre terlihat terpisah.

## 2. Ganti aturan genrenya

Jangan menambah pengecualian di bawah aturan lama. **Ganti aturannya**, karena dua aturan yang bertabrakan membuat agent memilih sendiri.

1. Lakukan riset dulu, dan simpan sumbernya di `docs/riset-<genre>.md` dengan tanda Fakta, Pendapat, atau Dugaan. Angka yang hanya dugaan ditulis "titik awal, uji dulu".
2. Buat tabel "isi salinan sekarang" dan "menjadi", seperti bagian 4 di [prompt](prompt-roblox-autopilot-horor.md). Yang selalu perlu dijawab:

   | Hal | Jawaban di plugin ini |
   | --- | --- |
   | Menit pertama | Cemas dalam 60 detik |
   | Satu putaran main | Bab 15-25 menit |
   | Apa yang terjadi saat gagal | Kembali ke titik simpan, paling lama mengulang 3 menit |
   | Ukuran rilis pertama | 5-6 bab |
   | Gaya gambar, suara, dan kamera | Khas tiap game, gelap yang terbaca, dari mata tokoh |
   | Avatar | R15 |
   | Main bersama | 1-4 orang, satu server satu kelompok |
   | Apa arti "berhasil" | Lanjut ke bab berikutnya, tamat, dan kembali |

3. Buat peta berkas seperti bagian 9 di prompt, satu nomor untuk satu pekerjaan, dan kerjakan berurutan.
4. Buat satu skill genre yang menggantikan `horor`. Rinciannya di `references/`. Jumlah skill tidak bertambah, karena jatah deskripsi skill terbatas.
5. Cari sisa aturan lama di seluruh repo dengan kata-katanya. Setiap hasil diganti, atau dijelaskan kenapa tetap ada.

## 3. Umur, gerbang uji, dan penilainya

Tiga hal ini tidak pernah disalin begitu saja:

- **Umur dan rating.** Tentukan bersama owner, lalu cek ulang aturan Roblox hari itu. Isi yang boleh berbeda untuk tiap rating.
- **Gerbang uji.** Cari satu pertanyaan yang hanya bisa dijawab orang, dan yang menggagalkan game itu kalau jawabannya tidak. Untuk horor: "apakah menakutkan?". Untuk RPG mungkin: "apakah mau melanjutkan besok?". Batas lulusnya ditetapkan sebelum uji, dan produksi berhenti sampai lulus. Bentuk `gerbang.py` dan lembar isiannya bisa dipakai lagi dengan pertanyaan lain.
- **Penilai.** Rubrik `audit-ketagihan` diganti dengan yang cocok dengan arti "berhasil" genre itu.

## 4. Batas belanja selalu ikut

Semua butir batas belanja di `batas-dan-rating` ikut ke plugin baru **tanpa dilonggarkan**, untuk umur berapa pun: tidak ada judi, tidak ada diskon palsu, tidak ada tekanan membeli, peluang barang acak selalu ditulis, dan tidak ada kekuatan yang dijual. Tesnya di `tests/test_aturan.py` juga ikut. Kalau satu butir tidak cocok dengan genre barunya, tanyakan ke owner. Jangan diputuskan sendiri.

## Yang umum untuk semua plugin

Bagian ini tidak bergantung pada genre, dan biasanya disalin utuh:

| Bagian | Tempatnya |
| --- | --- |
| Data pemain dan pembelian | `kit/` (`PlayerData`, `Purchases`, `Receipts`, `Economy`), `roblox-data-stores`, `roblox-monetization` |
| Anti-cheat dan keamanan | `kit/` (`MoveCheck`, `Remotes`, `Suspicion`), `anti-cheat`, `roblox-security` |
| Owner Panel | `kit/PANEL.md`, `owner-panel` |
| Setelan, tombol, layar, dan loading | `kit/` bagian client, `standar-hud` |
| Kelompok dan pindah server | `kit/LOBBY.md` |
| Dashboard | `dashboard/` |
| Cadangan | `cadangan`, `hooks/` |
| Cara memakai alat (Studio, Blender, Craft) | `alat-mcp`, `roblox-asset-pipeline` |
| Publish dan bahan toko | `peluncuran`, kecuali bagian umurnya |

**Tidak ada penyamaan otomatis.** Kalau ada perbaikan penting di bagian umum, misalnya celah keamanan atau data yang bisa hilang:

1. Perbaiki di plugin tempat ketahuannya, dengan tesnya.
2. Beri tahu owner dalam satu kalimat: apa bahayanya, dan plugin mana yang mungkin punya masalah yang sama.
3. Owner yang memutuskan apakah plugin lain ikut diperbaiki. Itu dikerjakan di sesi plugin itu sendiri.

## Selesai jika

- Plugin terpasang dan bekerja di folder uji kosong, tanpa plugin asalnya.
- Tidak ada rujukan ke skill, folder data, alamat, atau marketplace plugin asal.
- Tidak ada sisa aturan genre lama yang tidak dijelaskan.
- Batas belanja dan tesnya masih lengkap.
- Gerbang ujinya benar-benar menghentikan produksi, dan itu dibuktikan dengan uji percakapan seperti [uji-percakapan.md](uji-percakapan.md).
