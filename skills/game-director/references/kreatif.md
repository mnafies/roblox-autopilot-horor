# Dari premis sampai akhir

Director menulis satu halaman pembuka GDD.md sebagai acuan. Nyatakan janji emosi, luka tokoh, apa yang harus dikorbankan pemain, aturan dunia yang bisa dipelajari lewat tindakan, satu citra dan satu motif bunyi yang berubah makna di akhir. Gunakan bahasa aksi pemain. Jika ancaman bisa diganti monster apa saja tanpa mengubah keputusan, desain ulang. Nilai kandidat internal 0?2 untuk kekhasan, pilihan sulit, akibat yang terlihat, kecocokan premis, ruang berkembang dan keadilan solo maupun bersama. Gugurkan yang bernilai nol. Pilih satu, catat alasan dan kelemahannya di KEPUTUSAN.

Rancang seluruh kampanye sebelum prototipe. Untuk tiap bab tautkan ID tetap dari GDD ke sumber berikut.

- NARASI memegang fakta, rahasia, pengetahuan masing-masing tokoh, petunjuk awal, tafsir palsu dan pelunasan. Akhir harus mengubah arti tindakan awal. Periksa urutan bila pemain melewatkan percakapan.
- LEVEL memegang rute, landmark, jalan pintas yang berubah, area aman, tanda monster, kesempatan lolos, teka-teki yang memanfaatkan aturan dan variasi saat ulang. Setiap bab mengubah keputusan pemain, bukan sekadar jumlah kunci. Tandai puncak dan pemulihan per menit serta hening yang disengaja.
- ART, GERAK, AUDIO dan ASSETS mencatat palet, bahan, siluet, pose, jarak baca, motif, asal dan biaya render per lokasi. Bandingkan kamera pemain, suara dan animasi dengan cuplikan acuan tahap 2. Uji ruang abu-abu dahulu.
- TDD memegang otoritas server, batas dan validasi remote, state tiap pemain dan kelompok, simpan bermigrasi, pemulihan putus koneksi, streaming keluar dan masuk, pelepasan koneksi dan anggaran memori. Uji perubahan state saat data belum siap, rejoin dan dua pemicu sekaligus.
- PRODUKSI memetakan semua bab ke lima tahap dan BACKLOG. STATUS hanya ringkasan, ID tugas aktif, keputusan owner bertanggal, hambatan dan tautan bukti. Setelah reset baca bagian terkait saja. Jika fakta berubah, telusuri ID terdampak dan buka ulang tugas serta pengujian terkait sebelum melanjutkan.

## Lulus per bab

QA mencatat build, perangkat, jumlah pemain, langkah, kejadian aktual dan tautan bukti di PLAYTEST. Data kosong berarti belum diuji. Pertahankan gerbang uji seram dan batas performa yang lebih ketat. Target awal tambahan berikut perlu diukur.

- Minimal 4 dari 5 pemain baru menemukan tujuan tanpa dibantu dan menjelaskan cara menghindari ancaman. Nol kematian tanpa tanda atau jalan keluar dalam 20 percobaan dari posisi berbeda.
- Median minimal 4/5 untuk tenggelam dalam dunia, suasana, konsistensi visual, kejelasan bunyi, kepuasan dan puncak takut. Catat menit hilang fokus dan bandingkan puncak serta jeda dengan grafik. Ulang desain bagian datar atau membingungkan lalu uji dengan orang baru.
- Nol buntu, duplikasi hadiah atau selisih checkpoint dalam 10 putaran termasuk solo, 2 dan 4 pemain, koneksi lambat dan putus. Catat frame time p95, memori setelah tiga ulang, waktu muat dan preset di HP fisik serta PC. Selidiki pertumbuhan memori setiap ulang. Bukti simulasi diberi label terpisah.
- Setelah rilis, hubungkan titik pemain keluar, laporan dan regresi ke ID bab. Perbaiki sebab terukur di DEV dan jalankan kembali uji terkait. Perubahan visi, rating, biaya, publikasi data atau aset privat, tindakan permanen, penghapusan karya owner dan rilis publik memerlukan izin owner terlebih dahulu.
