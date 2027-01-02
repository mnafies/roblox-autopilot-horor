# Perubahan

Versi terbaru di atas. Yang ditulis hanya yang terasa oleh pemakai plugin.

## 0.8.0 (cabang pengembangan)

- [Autopilot Studio](docs/PUSAT.md) menambahkan navigasi ponsel dan desktop, tim agent, bab, studio suara, sinema, pengalaman pemain, pemakaian, sistem, aktivitas serta persetujuan.
- Owner dapat menahan klaim baru, mendahulukan pekerjaan dan menanggapi arah kreatif dengan kode lokal. Pantau ringkas memakai port loopback terpisah dan kode sementara.
- Persentase tugas kini memerlukan berkas bukti lokal yang tidak kosong. Hitungan baru dengan tanggal UTC dapat dikelompokkan per hari dan minggu.

## 0.7.0 (cabang pengembangan)

- [Gunakan game yang sama di Claude Code dan Codex lokal](docs/LINTAS.md). Periksa perubahan, pindahkan kepemilikan sesi dan lanjutkan dari bukti tugas.
- Dashboard menampilkan host, checkpoint, alat dan token per platform. Estimasi API memakai tarif per host.
- Script Sync menolak target di luar DEV yang tercatat atau berbenturan dengan LIVE.

## 0.6.0 (cabang pengembangan)

- Penghitung pemakaian lokal, konteks kit per bidang dan ringkasan batch suara.
- Perencana produksi mempertimbangkan anggaran, RAM, putaran dan kunci pekerjaan. Hook Agent untuk panggilan bertanda mengatur model dan mencegah duplikasi.
- Lihat docs/EFISIENSI.md untuk batas pengukuran. Kit tetap 1.6.0.

## 0.5.0 (cabang pengembangan)

- Director memilih satu arah, merencanakan seluruh bab dan membagi tugas dari BACKLOG dengan pemeriksaan konflik.
- Kit 1.6.0 memisahkan bahasa menu, suara dan takarir. Pemeriksaan DEV juga membandingkan PlaceId dari Script Sync.
- Sinema memproduksi dialog lokal dari naskah dua bahasa. Lihat docs/SINEMA.md untuk batas pengujian dan migrasi. MCP ucapan lama kini meminta izin_sintetis untuk acuan.

## 0.4.0 (1 Januari 2027)

**Semua pekerjaan dibagi ke tim agent**

- Di `ide`, `buat`, `revisi`, `rombak`, `update`, `rilis`, dan `uji`, sesi utama menjadi director. Setiap tugas dikerjakan satu agent baru, lalu diperiksa agent lain.
- Dua agent baru: `roblox-pembuat` dan `roblox-peninjau`, di samping `roblox-qa`.
- Setiap tugas punya lembar tugas di `docs/studio/tugas/`, jadi pekerjaan yang terputus bisa dilanjutkan.
- Paling banyak tiga pembuat bekerja bersamaan, dan hanya satu yang memakai Studio.
- Pertanyaan, persetujuan, dan gerbang uji seram tetap langsung antara kamu dan director.
- Kuota Claude yang terpakai lebih banyak dari sebelumnya.

Game yang sudah ada: tambahkan dua baris ini ke daftar `allow` di `.claude/settings.json`, supaya agent tidak bertanya setiap kali membagi tugas:

```text
"Agent(roblox-autopilot-horor:roblox-pembuat)",
"Agent(roblox-autopilot-horor:roblox-peninjau)",
```

## 0.3.2 (1 Januari 2027)

- Ucapan yang terlalu cepat untuk orang lemas ditandai sendiri. Batasnya dari suara yang sudah dinilai owner.

## 0.3.1 (1 Januari 2027)

- Alat `suara` menerima rekaman 24-bit sebagai contoh suara tokoh, misalnya yang dibuat dengan Mirli atau direkam orang.

## 0.3.0 (1 Januari 2027)

**Suara tokoh dan efek suara, gratis dan dibuat di komputermu sendiri**

- Alat baru `suara`, MCP yang ikut terpasang bersama plugin. Membuat ucapan tokoh dalam bahasa Indonesia dan Inggris, serta bunyi benda nyata seperti pintu tua berkarat.
- Tidak butuh akun, kunci, atau internet setelah dipasang. Sekali unduh sekitar 8,4 GB, dan agent bertanya dulu sebelum mengunduh. Hasilnya boleh dipakai komersial.
- Arahan lemas dan ketakutan sudah tertanam. Permintaan nada ceria ditolak.
- Ucapan Indonesia memakai bahasa sehari-hari dan logat Jakarta, supaya tidak terdengar Melayu.
- Setelah kamu memilih suara satu tokoh, suara itu dipakai untuk semua ucapannya di kedua bahasa. Desis dibuang dan kata-katanya dicocokkan sebelum sampai ke kamu.

Game yang sudah ada: tambahkan `"mcp__plugin_roblox-autopilot-horor_suara"` ke daftar `allow` di `.claude/settings.json` supaya agent tidak bertanya setiap kali membuat suara.

## 0.2.1 (1 Januari 2027)

- Semua suara tokoh terdengar lemas dan ketakutan, tidak pernah ceria, di kedua bahasa. Nadanya ditulis di samping tiap ucapan.

## 0.2.0 (1 Januari 2027)

**Dua bahasa, dengan suara tokoh (kit 1.5.0)**

- Pemain memilih **English** atau **Bahasa Indonesia** di layar paling awal. Semua teks dan suara tokoh ikut pilihan itu, dan bisa diganti di setelan.
- Kalimat Indonesia ditulis sendiri, bukan hasil terjemahan mesin. Teks milik game diambil dari `art-source/teks/cerita.csv` dengan `pasang.py . --teks`.
- Narasi dan ucapan tokoh: satu setiap kali, musik mengecil, menunggu selama monster mengejar, dan bisa berasal dari radio atau balik pintu. Volumenya terpisah.
- Diperbaiki: di PC, kursor terkunci di tengah layar saat memilih kualitas gambar.

Game yang sudah ada: jalankan `pasang.py .` untuk memperbarui kit. Selama `cerita.csv` belum terisi, game tetap berbahasa Inggris seperti sebelumnya.

## 0.1.0 (1 Januari 2027)

Versi pertama. Isinya disalin sekali dari `roblox-autopilot` 0.6.1, lalu aturan game anaknya diganti dengan aturan horor. Sejak itu keduanya tidak tersambung.

**Cara kerja**

- Hanya untuk horor dengan umur 16+ atau 18+. Permintaan game anak, atau membuka game ke umur di bawah 16, ditolak dengan penjelasan satu kalimat.
- Skill baru `horor` berisi cerita dan bab, ritme takut, monster, kejar dan mati, teka-teki, main bersama, suara, cahaya, kamera, dan pilihan nyaman.
- **Gerbang uji seram.** Setelah bab pertama, produksi berhenti sampai orang sungguhan mencobanya. Lembar isiannya bisa dicetak, batas lulusnya dikunci sebelum uji, dan agent tidak boleh mengisi atau menebak jawaban.
- `batas-dan-rating` menggantikan aturan umur anak. Semua batas belanja lama tetap berlaku, termasuk untuk 18+.
- **Script Sync disambungkan sendiri.** Agent menjalankan `kit/sambungkan.py`, jadi owner tidak perlu mengklik folder satu per satu. Layar tidak boleh terkunci, dan skripnya menunggu sampai mouse tidak dipakai.
- **Dari nol sampai HP tanpa owner.** `kit/terbitkan.py` membuka Studio, membuat game DEV yang privat, mencatat ID-nya, dan mengirim versi uji. Menolak game yang tidak privat dan kode yang belum sama dengan `src/`. Merilis ke umum tetap keputusan owner.
- Rubrik audit memakai ukuran game cerita: lanjut ke bab berikutnya, tamat, dan alasan kembali.

**Kit 1.4.0**

- Modul horor: bab dan titik simpan, monster dengan penglihatan dan pendengaran, sutradara tekanan, sembunyi, senter, umpan, jatuh dan ditolong, kejutan, kamera dari mata tokoh, teks suara, dan layar pilihan nyaman.
- Lobby untuk kelompok 1-4 orang, pindah ke server cerita, dan layar akhir bab. Lihat `kit/LOBBY.md`.
- Gerakan R15 dari Blender, dengan skrip yang terbukti sama di Studio.
- Tema gelap sebagai awal, dan tombol sentuh yang tidak saling menutupi di HP kecil.
- Ruang uji kecil di `kit/uji/horor`, dengan pemain tiruan.

**Dashboard**

- Berjalan di alamatnya sendiri, `http://localhost:7980`.
- Menampilkan rating, bab, dan tiap putaran uji seram.

Yang belum terbukti dengan pemain, server, atau HP sungguhan ada di [STATUS.md](STATUS.md), bagian "Belum diuji".
