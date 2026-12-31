# Pilihan Low, Medium, High di awal

Banyak pemain tidak tahu setelan grafis di menu Roblox, jadi game menawarkannya sendiri:

1. Saat pertama kali masuk, di layar loading, tampilkan tiga kartu bergambar: Low, Medium, High. Gambarnya menunjukkan bedanya di ruangan yang sama.
2. Satu kartu sudah ditandai "Recommended" menurut jenis perangkat. Pemain cukup mengetuk sekali. Kalau diam 5 detik, game memakai rekomendasi itu dan langsung mulai.
3. Pilihan disimpan per jenis perangkat (HP, PC, konsol), jadi tidak ditanyakan lagi. Bisa diubah kapan saja dari tombol setelan, dan langsung berlaku tanpa keluar.
4. Ukur FPS setelah game selesai dimuat. Kalau terus rendah, tawarkan sekali "Make it smoother?" di ruang aman, dengan satu tombol. Tidak pernah saat dikejar. Jangan menurunkannya diam-diam.

| | Low | Medium | High |
| --- | --- | --- | --- |
| Partikel | Sedikit, momen yang diingat tetap ada | Sedang | Penuh |
| Bayangan | Hanya dari senter pemain sendiri | Senter dan lampu terdekat | Semua lampu dalam jatah |
| Suasana gelap | Dari warna `Ambient`, kabut, dan lampu murah tanpa bayangan | Ditambah kabut tipis dalam cahaya | Lengkap |
| Senter teman | Kerucut cahaya sederhana | Cahaya tanpa bayangan | Cahaya penuh |
| Hiasan | Hanya yang penting | Sebagian besar | Semua |
| Efek pemain lain | Sederhana | Sedang | Penuh |
| Cahaya tambahan (bloom, sinar matahari) | Mati | Tipis | Lengkap |

- **Adil di semua pilihan:** jalan, tanda bahaya, monster, dan tempat sembunyi sama terbacanya, dan sama gelapnya. Low tidak boleh lebih terang sampai menjadi cara curang, dan tidak boleh lebih gelap sampai menjadi hukuman. Buktikan dengan foto tempat yang sama di ketiganya, dalam hitam-putih.
- **Low tetap harus bagus.** Bandingkan ketiganya dengan ART.md, dan tampilkan gambar ketiganya di galeri langkah C.
- Pilihan ini mengatur isi game kita sendiri dan tidak mengubah atau membaca setelan grafis Roblox (`SavedQualityLevel`). Dokumentasi Roblox menyarankan skrip tidak mengubah efek berdasarkan setelan itu, karena mengganggu penyesuaian otomatisnya. Uji ketiganya pada tingkat grafis Studio terendah dan tertinggi.
- Pasang analytics: pilihan mana yang dipakai, seberapa sering diganti, dan retensi tiap pilihan. Pantau FPS, crash, dan memori di dashboard Roblox setelah rilis.
