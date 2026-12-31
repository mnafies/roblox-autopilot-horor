# Gerak: tubuh, tangan, dan monster

Tiap game punya daftar gerak sendiri di GERAK.md, minimal mencakup:

| Kelompok | Contoh |
| --- | --- |
| Tangan dari mata tokoh | Diam dengan napas pelan, berjalan, berlari, mengangkat senter, mengambil, membuka pintu, menutup mulut saat bersembunyi |
| Badan R15 yang dilihat teman | Diam, jalan, lari, merunduk, merangkak saat jatuh, menolong, memegang senter |
| Reaksi | Kaget, menoleh ke arah suara, terpeleset, terluka |
| Tanda untuk teman | Menunjuk, diam, ke sini, berhenti, aman. Terbaca dari jauh dalam gelap |
| Monster | Diam terlalu lama, mencari, curiga, mengejar, memeriksa tempat sembunyi, pergi |
| Benda | Pintu, laci, tirai, lampu, dan benda yang tersenggol |

- **Avatarnya R15:** 15 bagian dengan siku dan lutut. Animasi pemain dibuat untuk R15, dan harus tetap wajar di ukuran badan yang berbeda.
- Jalurnya, sampai diputar di karakter, ada di "R15 animation" di skill `roblox-asset-pipeline`. Di tiap game, buktikan dulu satu gerak sampai diputar sebelum membuat sisanya.
- Sendi R15 sekarang `AnimationConstraint`, bukan `Motor6D`. Pose dari kode ditambahkan ke `Transform`, dan modul `Poses` di kit sudah melakukannya.
- Tiap aksi punya ancang-ancang, aksi, dan pemulihan. **Kendali tetap langsung merespons:** animasi tidak boleh membuat pemain menunggu, apalagi saat dikejar.
- **Monster janggal karena temponya:** berhenti terlalu lama, lalu bergerak terlalu halus. Geraknya cocok dengan suaranya, dan setiap perpindahan keadaan punya satu gerak yang bisa dikenali, karena itulah tanda bagi pemain.
- Kaki tidak meluncur: kecepatan animasi jalan mengikuti kecepatan sebenarnya.
- Suara, efek, dan momen kena dipasang pada penanda waktu di animasi, supaya pas dengan geraknya.
- Tanda untuk teman gratis untuk semua. Gerakan hiasan bisa didapat dengan bermain atau dibeli, dan hanya untuk lobby, supaya suasana cerita tidak pecah. Tidak ada gerakan yang mengejek atau kasar.
- Tidak ada gerak kesakitan yang berlebihan, dan tidak ada tubuh yang dirusak.
