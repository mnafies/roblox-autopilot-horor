# Warna dan huruf di UI

Idenya diolah dari skill `better-colors` dan `better-typography`, lihat THIRD_PARTY.md. Ukuran huruf mengikuti setelan teks pemain.

**Warna**

- `theme.json` punya dua lapis nama: warna dasar (`orange500`) dan perannya (`buttonPrimary`, `textMuted`). Layar hanya memakai nama peran, jadi ganti tema cukup di satu tempat.
- Dua warna yang rona-nya berselisih kurang dari sekitar 15 derajat terbaca sebagai warna yang sama. Jangan dipakai untuk dua arti berbeda.
- Satu layar punya satu tombol utama yang berwarna penuh. Tombol lain lebih tenang.
- Kontras minimal 4,5:1 untuk teks, dan 3:1 untuk teks besar serta ikon. Ukur terhadap latar paling buruk di map, atau beri panel di belakang teksnya.
- Kalau kontras kurang, ubah terang gelapnya, bukan ronanya.

**Huruf**

- Angka yang terus berubah, misalnya koin dan waktu, tidak boleh menggeser yang lain. Beri label lebar tetap.
- Tinggi baris minimal 1,4 untuk teks tiga baris atau lebih, dan 1,1-1,3 untuk judul.
- Jangan memakai huruf tipis di bawah ukuran 18.
- Satu layar paling banyak tiga ukuran huruf.
