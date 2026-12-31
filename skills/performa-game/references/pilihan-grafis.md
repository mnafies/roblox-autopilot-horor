# Pilihan Low, Medium, High di awal

Banyak pemain tidak tahu setelan grafis di menu Roblox, jadi game menawarkannya sendiri:

1. Saat pertama kali masuk, di layar loading, tampilkan tiga kartu bergambar: Low, Medium, High. Gambarnya menunjukkan bedanya, jadi anak yang belum lancar membaca tetap paham.
2. Satu kartu sudah ditandai "Recommended" menurut jenis perangkat. Pemain cukup mengetuk sekali. Kalau diam 5 detik, game memakai rekomendasi itu dan langsung mulai.
3. Pilihan disimpan per jenis perangkat (HP, PC, konsol), jadi tidak ditanyakan lagi. Bisa diubah kapan saja dari tombol setelan, dan langsung berlaku tanpa keluar.
4. Ukur FPS setelah game selesai dimuat. Kalau terus rendah, tawarkan sekali "Make it smoother?" saat jeda ronde, dengan satu tombol. Jangan menurunkannya diam-diam.

| | Low | Medium | High |
| --- | --- | --- | --- |
| Partikel | Sedikit, momen wow tetap ada | Sedang | Penuh |
| Bayangan | Mati, diganti bayangan bulat di bawah karakter | Benda besar | Lengkap |
| Hiasan | Hanya yang penting | Sebagian besar | Semua |
| Efek pemain lain | Sederhana | Sedang | Penuh |
| Cahaya tambahan (bloom, sinar matahari) | Mati | Tipis | Lengkap |

- **Adil di semua pilihan:** kecepatan, jarak pandang penting, bahaya, petunjuk jalan, dan barang yang dibeli tetap sama terlihatnya.
- **Low tetap harus bagus.** Bandingkan ketiganya dengan ART.md, dan tampilkan gambar ketiganya di galeri langkah C.
- Pilihan ini mengatur isi game kita sendiri dan tidak mengubah atau membaca setelan grafis Roblox (`SavedQualityLevel`). Dokumentasi Roblox menyarankan skrip tidak mengubah efek berdasarkan setelan itu, karena mengganggu penyesuaian otomatisnya. Uji ketiganya pada tingkat grafis Studio terendah dan tertinggi.
- Pasang analytics: pilihan mana yang dipakai, seberapa sering diganti, dan retensi tiap pilihan. Pantau FPS, crash, dan memori di dashboard Roblox setelah rilis.
