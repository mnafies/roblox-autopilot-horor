# Standar mutu gambar

Dasar untuk `docs/studio/ART.md` tiap game. Berkas ini mengatur mutu, bukan tema. Dunia, palet, cahaya, dan bentuk khas ditentukan tiap game di bagian "Ciri khas" di ART.md. Semua aset baru harus lulus daftar di akhir berkas ini sebelum diterima.

Bloxy berarti proporsinya cocok dengan avatar R6. Bloxy **tidak** berarti balok polos bersudut tajam.

## Lama dan baru

| Jangan (gaya lama) | Lakukan |
| --- | --- |
| Balok, bola, dan silinder ditumpuk | Satu siluet utuh, bagian-bagiannya menyatu |
| Sudut tajam | Semua tepi yang terlihat membulat, sekitar 5-15% dari sisi terpendek |
| Mata bola menempel di samping | Wajah menyatu dengan bentuknya, tertanam di permukaan |
| Garis hiasan melayang | Hiasan mengikuti permukaan |
| Cahaya menyala di hampir semua tepi | Bagian menyala paling banyak sekitar 10% layar, hanya untuk yang penting: arah, bahaya, dan hadiah |
| Bangunan berupa kotak polos | Alas, badan, bukaan berbingkai, tepi atas, dan satu benda yang menandai fungsinya |
| Cahaya rata, tanpa bayangan | Satu sumber cahaya utama yang jelas arahnya, dan warna bayangan yang dipilih sesuai ciri khas game |

## Avatar

- Semua ukuran memakai R6: badan 2 x 1 x 2, tangan dan kaki 1 x 2 x 1, lebar dengan tangan 4 stud.
- Avatar selalu terlihat dari kamera bermain. Benda yang dipakai atau dinaiki tidak boleh menutupi kepalanya.
- Kendaraan punya bukaan, jok, dan pegangan. Pengemudi duduk di dalam, bukan di atas.

## Karakter, kendaraan, dan benda andalan

1. Terbaca fungsinya dulu, baru temanya.
2. Punya satu ciri yang dikenali dari arah yang paling sering dilihat pemain.
3. Paling banyak tiga warna utama dan satu warna untuk bagian menyala, semuanya dari palet game.
4. Wajahnya percaya diri dan ramah. Tidak melotot, tidak seram.
5. **Tingkatan harus terlihat.** Yang gratis rapi dan sederhana. Yang berbayar mengikuti aturan tampilan dan uji jual di skill `psikologi-shop`.

## Lingkungan

- Tiga lapis: dekat, tengah, dan jauh, semuanya berisi benda dari dunia game itu.
- Tiap map punya **satu bangunan khas** yang terlihat dari titik mulai.
- Papan memakai gambar, bukan tulisan.
- Jalur bermain lebih tenang daripada sekitarnya, dan tepinya selalu jelas.
- Bentuk yang sama tidak diulang bersebelahan. Ganti warna, tinggi, atau bagian atasnya.
- Tulis satu tabel di ART.md: map, suasana, dan bangunan khas.

## Cahaya di Roblox

- `Lighting.LightingStyle = Realistic`. Dokumentasi Roblox menyebut `Soft` menghasilkan tampilan "flat, retro-Roblox".
- `CastShadow` menyala untuk benda besar, mati untuk benda kecil.
- `Ambient` jangan mendekati putih, karena menghapus bayangan.
- Bloom tipis. Bentuk yang menyala harus tetap terbaca.
- Waktu, warna langit, dan warna bayangan mengikuti ciri khas game. Tidak ada cahaya bawaan.

## Cara membuat

| Aset | Cara |
| --- | --- |
| Benda andalan, bangunan khas, dan yang dilihat dari dekat | Blender, dengan `acuan/kit.py` |
| Bangunan biasa dan benda yang berulang | Blender sebagai potongan modular, diulang di Studio |
| Jalan dan bidang datar besar | Blender untuk yang terlihat, Part Studio tak terlihat untuk tabrakan |
| Papan gambar | VectorCraft, atau bentuk Blender |

- Pisahkan MeshPart per warna, supaya warnanya diatur di Studio tanpa tekstur dan bagian cahaya bisa memakai material Neon.
- Bentuk tabrakan benda sejenis dibuat sama, supaya tampilan tidak mengubah keadilan.

**Batas segitiga, nilai awal:** kendaraan atau benda andalan 8.000, versi berbayar 12.000, gedung 1.500, bangunan khas 6.000, benda kecil 500. Nilai ulang setelah diukur di HP asli. Syarat FPS di `performa-game` tetap berlaku.

## Lulus kalau

Tiap butir dijawab ya atau tidak dengan bukti, yaitu angka atau foto.

- [ ] Tepi yang terlihat membulat, 5-15% dari sisi terpendek bagiannya. Periksa dengan render dekat
- [ ] Semua bagian menyatu: `qa_check` (skill `roblox-asset-pipeline`) lulus dengan profil `roblox`, tanpa bagian melayang atau permukaan yang berkedip
- [ ] Hiasan mengikuti permukaan. Dilihat dari samping, tidak ada celah
- [ ] Siluetnya dikenali saat diwarnai hitam polos
- [ ] Paling banyak tiga warna utama dan satu warna menyala, semuanya ada di `theme.json`
- [ ] Bagian menyala paling banyak sekitar 10% layar, dilihat dari kamera bermain
- [ ] Cocok dengan "Ciri khas" di ART.md, dan tidak memakai isi game lain
- [ ] Avatar R6 pas dan terlihat dari kamera bermain
- [ ] Dilihat di Studio pada layar HP, bukan hanya di Blender
- [ ] Di bawah batas segitiga
