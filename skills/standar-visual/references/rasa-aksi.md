# Angka awal rasa aksi

Semua angka di sini titik mulai. Setel sambil menonton rekaman playtest. Idenya diolah dari skill `game-feel`, lihat THIRD_PARTY.md.

**Guncangan kamera.** Pakai satu nilai guncangan 0 sampai 1 untuk seluruh game, bukan satu guncangan per kejadian.

| Kejadian | Tambahan nilai |
| --- | --- |
| Kecil | 0,10-0,20 |
| Sedang | 0,30-0,50 |
| Besar | 0,70-1,00 |

- Nilainya turun sendiri 1,0-1,5 per detik, dan tidak pernah lebih dari 1.
- Kekuatan yang terlihat adalah nilai dikali nilai, jadi kejadian kecil hampir tidak terasa dan yang besar benar-benar terasa.
- Geraknya halus dan mengalir (`math.noise`), bukan angka acak tiap frame.
- Hasil akhirnya dikali pilihan **Camera shake** pemain, bawaannya 50%. Saat pemain harus menghindar atau membidik jalan, nilainya paling tinggi 0,3.

**Henti sekejap saat kena.** Dipakai hemat: pintu yang ditahan, atau tangan yang mencengkeram.

| Kejadian | Lama |
| --- | --- |
| Biasa | Tidak ada |
| Penting | 0,04-0,06 detik |
| Puncak | 0,10-0,15 detik, dan tidak pernah lebih |

- Yang berhenti hanya animasi dan efek di perangkat pemain itu. Server dan pemain lain tetap berjalan.
- Tombol yang ditekan selama berhenti tetap dihitung.
- Dua henti yang bertumpuk memakai satu waktu selesai, tidak dijumlahkan.

**Ayunan kepala.** Naik turun paling besar 0,08 stud saat berjalan dan 0,14 saat berlari, mengikuti langkah kaki yang terdengar. Mati kalau **Head bob** dimatikan.

**Uji:** picu aksi yang sama dua kali dalam 0,03 detik. Kamera dan kecepatan harus kembali normal.
