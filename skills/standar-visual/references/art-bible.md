# Standar mutu gambar

Dasar untuk `docs/studio/ART.md` tiap game. Berkas ini mengatur mutu, bukan tema. Dunia, palet, cahaya, dan bentuk khas ditentukan tiap game di bagian "Ciri khas" di ART.md. Semua aset baru harus lulus daftar di akhir berkas ini sebelum diterima.

## Memilih gaya

Tulis tiga hal di ART.md sebelum aset pertama:

1. **Tingkat penyederhanaan:** seberapa jauh bentuknya dari kenyataan, sama untuk semua benda. Yang penting konsisten, bukan realistis.
2. **Satu kejanggalan khas** yang berulang di seluruh game, misalnya semua pintu terlalu tinggi, atau semua kursi menghadap tembok.
3. **Keadaan "biasa" dan "berubah":** tiap tempat punya versi normal yang tenang, dan versi setelah ceritanya berubah.

| Jangan | Lakukan |
| --- | --- |
| Balok, bola, dan silinder ditumpuk | Satu siluet utuh, bagian-bagiannya menyatu |
| Tepi setajam pisau di benda yang dilihat dekat | Tepi yang terlihat menangkap sedikit cahaya, sekitar 2-10% dari sisi terpendek |
| Hiasan melayang | Hiasan mengikuti permukaan |
| Semuanya kotor dan rusak | Bersih dan terawat dulu. Satu hal yang salah lebih terasa daripada ruangan yang hancur |
| Darah di dinding | Bekas yang memancing pertanyaan: kursi terbalik, piring yang masih hangat, foto yang dibalik |
| Hitam pekat | Gelap berwarna, dengan bentuk yang masih terbaca |

## Avatar dan tangan

- Semua ukuran memakai R15 bawaan: tinggi sekitar 5 stud, lebar bahu 4 stud, mata sekitar 4,5 stud di atas lantai. Pintu paling kecil 4,5 x 7,5 stud.
- Dari mata tokoh, yang terlihat adalah lengan, sarung tangan, dan alat. Semuanya harus tetap rapi dalam jarak 1-3 stud dan pada luas pandang 60-90.
- Avatar teman tetap dikenali dari belakang dalam gelap, dari bentuk dan arah senternya.

## Monster

1. **Dikenali dari siluet dan satu suara.** Bentuk bayangannya berbeda dari semua benda dan pemain.
2. Janggal dari proporsi, cara berdiri, atau cara bergerak. Bukan dari wajah cacat, luka, atau ciri penyakit (`batas-dan-rating`).
3. Punya versi yang enak dilihat sebagian: hanya tangan di pintu, atau hanya bayangan di dinding.
4. Paling banyak dua warna utama, dan bagian menyalanya hanya kalau menjadi tanda bahaya.

Aturan perilakunya di `monster.md` milik skill `horor`.

## Lingkungan

- Tiga lapis: dekat, tengah, dan jauh, semuanya berisi benda dari dunia game itu.
- Tiap tempat punya **satu bangunan atau benda khas** untuk mengenali arah.
- **Tulisan di dunia game memakai teks asli** (`SurfaceGui`), bukan gambar, supaya ikut diterjemahkan. Tulis singkat, dan dampingi dengan bentuk atau gambar.
- Jalur utama lebih tenang daripada sekitarnya, dan tepinya selalu jelas.
- Bentuk yang sama tidak diulang bersebelahan, kecuali pengulangan itu memang bagian ceritanya.
- Tulis satu tabel di ART.md: tempat, keadaan biasa, keadaan berubah, dan benda khas.

## Cahaya di Roblox

- `Lighting.LightingStyle = Realistic`. Dokumentasi Roblox menyebut `Soft` menghasilkan tampilan "flat, retro-Roblox".
- **Gelapnya diatur dari warna:** `Ambient` dan `OutdoorAmbient` berwarna, tidak pernah hitam, ditambah kabut (`Atmosphere`) dan sedikit lampu.
- Satu warna cahaya untuk jalan dan satu untuk bahaya, sesuai `suara-cahaya-kamera.md` milik skill `horor`.
- Lampu yang menghasilkan bayangan dibatasi jumlahnya (`performa-game`). Senter pemain selalu termasuk.
- `CastShadow` menyala untuk benda besar, mati untuk benda kecil.
- Bagian yang menyala paling banyak sekitar 10% layar, hanya untuk yang penting: jalan, bahaya, dan benda yang bisa dipakai.
- Nilai cahaya dicek di HP dengan kecerahan layar setengah, di ruangan terang.

## Cara membuat

| Aset | Cara |
| --- | --- |
| Monster, tangan, alat, benda khas, dan yang dilihat dari dekat | Blender, dengan `acuan/kit.py` untuk bentuk dasarnya |
| Ruangan dan benda yang berulang | Blender sebagai potongan modular, diulang di Studio |
| Lantai dan bidang datar besar | Blender untuk yang terlihat, Part Studio tak terlihat untuk tabrakan |
| Kerangka papan, surat, dan poster | Blender atau VectorCraft. Tulisannya teks asli di Studio |

- Pisahkan MeshPart per warna, supaya warnanya diatur di Studio dan bagian cahaya bisa memakai material Neon. Permukaan yang dilihat dekat boleh memakai tekstur dari MaterialCraft.
- Bentuk tabrakan benda sejenis dibuat sama, supaya tampilan tidak mengubah keadilan. Celah yang terlihat cukup untuk pemain harus benar-benar cukup.

**Batas segitiga, nilai awal:** monster 12.000, tangan dan alat 6.000, benda khas 6.000, ruangan modular 1.500 per potong, benda kecil 500. Nilai ulang setelah diukur di HP asli. Syarat FPS di `performa-game` tetap berlaku.

## Lulus kalau

Tiap butir dijawab ya atau tidak dengan bukti, yaitu angka atau foto.

- [ ] Tepi yang terlihat menangkap cahaya, 2-10% dari sisi terpendek bagiannya. Periksa dengan render dekat
- [ ] Semua bagian menyatu: `qa_check` (skill `roblox-asset-pipeline`) lulus dengan profil `roblox`, tanpa bagian melayang atau permukaan yang berkedip
- [ ] Hiasan mengikuti permukaan. Dilihat dari samping, tidak ada celah
- [ ] Siluetnya dikenali saat diwarnai hitam polos
- [ ] Terbaca dalam cahaya tempatnya, di layar HP, dengan gambar hitam-putih
- [ ] Warnanya dari `theme.json`, paling banyak tiga warna utama dan satu warna menyala
- [ ] Bagian menyala paling banyak sekitar 10% layar, dilihat dari mata tokoh
- [ ] Cocok dengan "Ciri khas" di ART.md, dan tidak memakai isi game lain
- [ ] Ukurannya pas di samping avatar R15
- [ ] Tidak ada darah, luka, atau kekerasan realistis di modelnya, dan isinya sesuai rating
- [ ] Dilihat di Studio pada layar HP, bukan hanya di Blender
- [ ] Di bawah batas segitiga
