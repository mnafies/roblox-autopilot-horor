# Langkah C: rancangan menyeluruh (persetujuan 2)

Kembangkan pilihan owner menjadi dokumen lengkap dan satu galeri visual di `docs/studio/rancangan/index.html`, yang dibuka lewat dashboard. Beri tiap layar dan area nomor, misalnya `R12-toko.png`, supaya hasilnya nanti bisa dibandingkan berdampingan. Galeri ini melanjutkan berkas sumber dari langkah B dengan alat pemilik yang sama, sesuai rantai kerja di skill `alat-mcp`. Tiap bagian dikerjakan dan diperiksa subagent menurut [tim-agent](tim-agent.md). Isinya:

- **UI:** semua layar yang bisa diklik, termasuk keadaan kosong, terkunci, tidak cukup uang, dan selesai, dalam ukuran HP dan desktop. Termasuk layar pilih bahasa, layar pilihan nyaman, teks ucapan dengan arah suara, dan layar akhir bab. Sertakan warna, huruf, tombol, dan ikon. HUD ditampilkan untuk sentuhan, keyboard, dan gamepad, dalam gaya Simple, Normal, dan Detailed.
- **Aset:** gambar konsep untuk setiap aset di daftar aset, dikelompokkan per jenis, dengan avatar R15 sebagai pembanding ukuran. Tandai mana yang gratis, didapat dengan bermain, dan berbayar.
- **Lingkungan:** setiap tempat dari mata tokoh, lengkap dengan denah, ruang aman, jalur monster, dan keadaannya yang berubah di bab lain.
- **Cerita:** satu halaman cerita, tangga misteri, dan grafik tegang setiap bab, digambar sebagai garis.
- **Monster:** janji monster, bayangannya, ukurannya di samping avatar R15, dan contoh suara keempat keadaannya.
- **Alur:** 10-15 menit pertama dalam gambar berurutan, dimulai dari layar loading dan transisi pembukanya yang bergerak. Lalu alur bermain dari masuk sampai akhir bab, bisa diklik, dengan satu nomor untuk tiap langkah dan tiap keadaan khusus di [alur-bermain](alur-bermain.md).
- **Efek dan gerak:** daftar kejutan, daftar efek per tingkat, dan daftar gerakan tangan. Ketiga momen yang diingat dan gerak inti ditampilkan sebagai animasi pendek.
- **Audio:** suasana tiap daerah, suara monster, dan efek suara inti yang bisa diputar. Juga **naskah ucapan bab satu** dalam bahasa Inggris dan Indonesia berdampingan, dengan tokoh dan nadanya. Sertakan satu ucapan tiap tokoh dalam dua atau tiga pilihan suara dari alat `suara`, supaya owner memilih dengan mendengar. Di sini owner memilih siapa yang mengisi suaranya, menurut "Suara tokoh" di skill `selera-audio`.
- **Marketing:** konsep ikon, dua konsep thumbnail, dan urutan adegan trailer, semuanya aman untuk umum menurut `rating.md` milik `batas-dan-rating`.

Owner menyetujui semuanya sekaligus atau menyebut nomor yang perlu diubah. Ubah hanya nomor itu, lalu tampilkan lagi. Yang disetujui menjadi patokan: hasil akhir dibandingkan dengannya, dan perbedaan yang terlihat dilaporkan beserta alasannya.

Persetujuan ini juga mencakup membuat game DEV yang privat di akun owner, mengirim versi uji ke sana, dan mengunggah aset yang ada di daftar. Sebutkan ketiganya saat meminta persetujuan, supaya agent tidak perlu bertanya lagi.

## Dokumen

Tulis dokumen menurut tabel di [berkas-proyek](berkas-proyek.md).

- **Alur bermain** dirancang lengkap menurut [alur-bermain](alur-bermain.md). Bagian 5 di sana menyebut apa yang masuk ke dokumen mana, dan bagian 6 daftar ujinya untuk RILIS.md.
- **Cerita, monster, dan ritme** ditulis menurut skill `horor`: NARASI.md, LEVEL.md dengan grafik tegang tiap bab, GERAK.md dengan daftar kejutan, dan satu janji monster di `fitur/`.
- **Bab satu dirancang rinci. Bab 2 sampai akhir cukup kerangka:** satu paragraf, isi wajib bab, dan grafik tegang kasar. Rinciannya ditulis setelah gerbang uji seram lulus, karena hasil uji bisa mengubah monsternya.

- **Hitung persediaannya, jangan ditebak.** Buat simulasi sederhana untuk setiap barang terbatas: berapa yang ditemukan dan dipakai per bagian, untuk pemain hemat dan boros, sendirian dan berempat. Pemain boros tidak pernah buntu, dan pemain hemat tidak pernah kaya sampai tidak takut. Penampilan yang didapat dengan bermain dihitung per bab, tanpa mengulang bab berkali-kali.
- Jalankan audit rancangan sesuai skill `psikologi-pemain`.
- Sebelum ditunjukkan ke owner, cek bahwa semua dokumen dan gambar saling cocok: tiap fitur punya layar, aset, gerak, efek, suara, dan tugasnya. Tiap langkah dan keadaan khusus di alur bermain punya layar, tempat di denah, dan baris uji. Setiap bab punya semua isi wajibnya, dan setiap pertanyaan di tangga misteri terjawab.
- Tampilkan ketiga pilihan grafis (Low, Medium, High) di galeri, sesuai skill `performa-game`.
- Setelah owner setuju, catat tanggal dan nomor yang disetujui di STATUS.md dan KEPUTUSAN.md. Lanjutkan dengan `buat`.
