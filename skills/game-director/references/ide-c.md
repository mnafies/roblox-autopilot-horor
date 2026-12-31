# Langkah C: rancangan menyeluruh (persetujuan 2)

Kembangkan pilihan owner menjadi dokumen lengkap dan satu galeri visual di `docs/studio/rancangan/index.html`, yang dibuka lewat dashboard. Beri tiap layar dan area nomor, misalnya `R12-toko.png`, supaya hasilnya nanti bisa dibandingkan berdampingan. Galeri ini melanjutkan berkas sumber dari langkah B dengan alat pemilik yang sama, sesuai rantai kerja di skill `alat-mcp`. Isinya:

- **UI:** semua layar yang bisa diklik, termasuk keadaan kosong, terkunci, tidak cukup uang, dan selesai, dalam ukuran HP dan desktop. Sertakan warna, huruf, tombol, dan ikon. HUD ditampilkan untuk sentuhan, keyboard, dan gamepad, dalam gaya Simple, Normal, dan Detailed.
- **Aset:** gambar konsep untuk setiap aset di daftar aset, dikelompokkan per jenis, dengan avatar R6 sebagai pembanding ukuran. Tandai mana yang gratis, didapat dengan bermain, dan berbayar.
- **Lingkungan:** setiap map atau area dari sudut pandang pemain, lengkap dengan denah dan bangunan khasnya.
- **Alur:** lima menit pertama dalam gambar berurutan, dimulai dari layar loading dan transisi pembukanya yang bergerak. Lalu alur bermain dari masuk sampai main lagi, bisa diklik, dengan satu nomor untuk tiap langkah dan tiap keadaan khusus di [alur-bermain](alur-bermain.md).
- **Efek dan gerak:** daftar lengkap efek per tingkat dan daftar gesture. Semua momen wow dan gerak inti ditampilkan sebagai animasi pendek.
- **Audio:** tema tiap area dan efek suara inti yang bisa diputar.
- **Marketing:** konsep ikon, dua konsep thumbnail, dan urutan adegan trailer.

Owner menyetujui semuanya sekaligus atau menyebut nomor yang perlu diubah. Ubah hanya nomor itu, lalu tampilkan lagi. Yang disetujui menjadi patokan: hasil akhir dibandingkan dengannya, dan perbedaan yang terlihat dilaporkan beserta alasannya.

Persetujuan ini juga mencakup unggah aset yang ada di daftar ke game DEV, jadi agent tidak perlu bertanya lagi untuk itu.

## Dokumen

Tulis dokumen menurut tabel di [berkas-proyek](berkas-proyek.md).

- **Alur bermain** dirancang lengkap menurut [alur-bermain](alur-bermain.md), juga untuk game tanpa lobby. Bagian 6 di sana menyebut apa yang masuk ke dokumen mana, dan bagian 7 daftar ujinya untuk RILIS.md.

- **Hitung ekonominya, jangan ditebak.** Buat simulasi sederhana: penghasilan per ronde dibanding harga, untuk pemain santai dan rajin, selama hari pertama, minggu pertama, dan bulan pertama. Pemain gratis harus terus punya tujuan yang masuk akal. Ulangi saat angka, event, atau hadiah berubah.
- Jalankan audit rancangan sesuai skill `psikologi-pemain`.
- Sebelum ditunjukkan ke owner, cek bahwa semua dokumen dan gambar saling cocok: tiap fitur punya layar, aset, gerak, efek, suara, dan tugasnya. Tiap langkah dan keadaan khusus di alur bermain punya layar, tempat di denah, dan baris uji.
- Tampilkan ketiga pilihan grafis (Low, Medium, High) di galeri, sesuai skill `performa-game`.
- Setelah owner setuju, catat tanggal dan nomor yang disetujui di STATUS.md dan KEPUTUSAN.md. Lanjutkan dengan `buat`.
