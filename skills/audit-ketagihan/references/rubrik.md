# Rubrik audit ketagihan

Bobot dan batas nilai disusun dari riset, belum divalidasi. `scripts/skor.py` membaca poin 26 cek dari tabel di bawah, jadi pertahankan bentuk tabelnya.

**Kode** berarti bisa dibuktikan dari kode, Studio, atau dokumen produksi. **Main** berarti butuh 5-8 pemain yang belum pernah mencoba dan bukan teman dekat.

## Skor Desain (100 poin)

Angka waktu dan persentase adalah patokan awal yang boleh disetel. Penuh berarti semua poin, setengah berarti separuhnya.

### A. Awal yang mudah, tanpa tembok (18)

Bukti riset: cukup tinggi, dari eksperimen.

| Cek | Poin | Penuh | Setengah | Nol | Bukti |
| --- | --- | --- | --- | --- | --- |
| A1 Gagal itu murah | 6 | Main lagi dalam 10 detik, tidak ada kemajuan tersimpan yang hilang | 11-30 detik, atau hilang sedikit | Lebih dari 30 detik, atau banyak kemajuan hilang | Kode |
| A2 Jalur utama tanpa tembok | 6 | Tidak ada titik di jalur utama yang membuat 2 penguji atau lebih berhenti | Ada satu titik | Dua titik atau lebih, atau temboknya bisa dilewati dengan membayar | Main |
| A3 Bantuan otomatis | 4 | Game makin ramah setelah pemain gagal berulang | Bantuan ada, tetapi tidak bereaksi pada kegagalan | Tidak ada | Kode |
| A4 Tantangan opsional | 2 | Ada rute, target, atau mode sulit yang dipilih sendiri | Ada, tetapi tidak terlihat pemain | Tidak ada | Kode |

### B. Tiga menit pertama (18)

Bukti riset: cukup tinggi. Roblox juga mencatat pemain yang keluar sebelum 60 detik dan antara 61-180 detik.

| Cek | Poin | Penuh | Setengah | Nol | Bukti |
| --- | --- | --- | --- | --- | --- |
| B1 Keberhasilan pertama | 6 | Median sampai 60 detik sejak muncul, dan jelas dirayakan | 61-120 detik | Lebih dari 120 detik | Main |
| B2 Satu putaran penuh | 6 | Aksi, hadiah, dan pilihan berikutnya selesai dalam 3 menit sejak muncul | Lebih dari 3 sampai 5 menit | Lebih dari 5 menit | Main |
| B3 Paham tanpa membaca | 4 | 80% penguji melakukan hal yang benar dalam 10 detik tanpa dibantu | 50-79% | Di bawah 50% | Main |
| B4 Bebas gangguan | 2 | Tidak ada popup atau tutorial paksa sebelum bisa bergerak | Satu | Dua atau lebih | Kode |

"Keberhasilan pertama" di B1 adalah hasil pertama yang terasa menang, misalnya panen, finis, atau checkpoint. Menekan tombol atau menanam saja belum dihitung.

### C. Aksi inti (20)

Bukti riset: sedang, terutama untuk lama main.

| Cek | Poin | Penuh | Setengah | Nol | Bukti |
| --- | --- | --- | --- | --- | --- |
| C1 **Uji polos** | 8 | Tanpa hadiah, level, dan toko, 60% penguji atau lebih minta main lagi tanpa ditawari | 30-59% | Di bawah 30% | Main |
| C2 Belum pasti, tetapi bisa dikuasai | 6 | Hasilnya berbeda tiap putaran, dan main lebih baik jelas memperbaiki hasil | Hanya salah satu | Hasil selalu sama, atau murni untung-untungan | Kode |
| C3 Umpan balik | 4 | Setiap aksi inti langsung terlihat dan terdengar, tanpa menutupi layar | Hanya salah satu, atau berlebihan | Hampir tidak terasa | Main |
| C4 Variasi | 2 | Dua situasi baru atau lebih dalam 10 menit pertama | Satu | Tidak ada | Kode |

"Situasi baru" di C4 adalah tempat, aturan, atau tantangan yang mengubah cara bermain. Kalau waktunya tidak tertulis, pakai rentang dari nol sampai nilai yang didukung jumlah situasinya.

### D. Tujuan berikutnya (14)

Bukti riset: sedang, sebagian besar dari luar game.

| Cek | Poin | Penuh | Setengah | Nol | Bukti |
| --- | --- | --- | --- | --- | --- |
| D1 Selalu kelihatan | 4 | Tujuan berikutnya dan kemajuannya terlihat pada menit ke-1, 5, dan 15 | Terlihat di sebagian waktu | Harus dicari sendiri | Kode |
| D2 Bertumpuk | 6 | Pada menit ke-5, 15, dan 30 selalu ada tujuan lain yang sudah 60-90% jalan | Dua dari tiga waktu | Satu atau tidak ada | Main |
| D3 Hadiah bergantian | 4 | Lima hadiah pertama berisi 3 jenis atau lebih | 2 jenis | 1 jenis | Kode |

Jenis hadiah untuk D3: **cara main atau tempat baru**, **kemampuan**, **tampilan**, **cerita atau kejutan**. Mata uang tidak dihitung sebagai jenis. Barang yang sama tetapi lebih mahal atau lebih besar angkanya, misalnya benih berikutnya, dihitung satu jenis: kemampuan.

### E. Teman (12)

Bukti riset: sedang, korelasi. Hari main bareng teman juga menjadi sinyal rekomendasi Roblox.

| Cek | Poin | Penuh | Setengah | Nol | Bukti |
| --- | --- | --- | --- | --- | --- |
| E1 Gampang ajak teman | 4 | Ada tombol undang, dan teman bisa masuk ke ronde yang sama | Hanya salah satu | Tidak ada | Kode |
| E2 Bareng itu lebih enak | 4 | Ada tujuan atau bonus bersama, dan pemain lemah tidak merugikan tim | Bisa main bareng, tanpa tujuan bersama | Pemain lemah dihukum, atau tidak bisa main bareng | Kode |
| E3 Jalan tanpa chat | 2 | Semua tujuan bisa selesai tanpa chat | Bisa, tetapi membingungkan | Butuh chat | Kode |
| E4 Teman yang offline | 2 | Bisa membantu, mengunjungi, atau melawan rekor teman yang offline | Hanya melihat namanya di papan | Tidak ada | Kode |

### F. Milik sendiri (8)

Bukti riset: sedang, dan bukti dari game masih sedikit.

| Cek | Poin | Penuh | Setengah | Nol | Bukti |
| --- | --- | --- | --- | --- | --- |
| F1 Punya sesuatu | 4 | Dalam 5 menit punya barang permanen yang bisa dipasang atau dipilih sendiri | 6-15 menit | Lebih lama, atau tidak ada | Kode |
| F2 Dilihat orang lain | 2 | Tampil saat bermain bersama | Hanya di menu atau lobby | Hanya pemain itu sendiri yang melihat | Kode |
| F3 Berbeda tiap pemain | 2 | Setelah satu jam, dua pemain wajar terlihat berbeda | Sedikit berbeda | Semua sama | Kode |

### G. Alasan kembali (8)

Bukti riset: rendah sampai sedang.

| Cek | Poin | Penuh | Setengah | Nol | Bukti |
| --- | --- | --- | --- | --- | --- |
| G1 Tahu mau apa besok | 4 | 80% penguji bisa menyebut apa yang ingin dilakukan berikutnya | 50-79% | Di bawah 50% | Main |
| G2 Ada yang baru saat balik | 2 | Sesuatu bertambah atau berganti saat pemain pergi, tanpa kehilangan apa pun | Hanya pengingat | Tidak ada, atau ada yang hilang | Kode |
| G3 Isi tidak habis | 2 | Bisa diulang tanpa batas (rekor, susunan acak, buatan pemain), **dan** update 2-4 mingguan sudah disiapkan | Hanya salah satu | Tidak ada | Kode |

"Buatan pemain" di G3 adalah isi yang bisa dimainkan orang lain, misalnya lintasan atau level. Menghias milik sendiri dinilai di F.

### H. Hadiah harian (2)

Bukti riset: rendah untuk game. Karena itu bobotnya paling kecil.

| Cek | Poin | Penuh | Setengah | Nol | Bukti |
| --- | --- | --- | --- | --- | --- |
| H1 Pemaaf | 2 | Hitungan kumulatif, boleh bolong, didapat dari bermain | Tidak punya hadiah harian | Hangus atau mulai dari nol kalau absen | Kode |

## Skor Data (100 poin, setelah rilis)

| Metrik | Poin | Nol | Rendah | Cukup | Kuat | Sangat kuat |
| --- | --- | --- | --- | --- | --- | --- |
| **D1**: kembali hari ke-1 | 35 | <8,4% = 0 | 8,4-10,2% = 12 | 10,3-12,8% = 21 | 12,9-15,8% = 28 | 15,9%+ = 35 |
| **D7**: kembali hari ke-7 | 30 | <1,0% = 0 | 1,0-1,5% = 10 | 1,6-4,9% = 20 | | 5%+ = 30 (saran) |
| **D30**: kembali hari ke-30 | 25 | <0,3% = 0 | 0,3-0,4% = 8 | 0,5-1,9% = 17 | | 2%+ = 25 (saran) |
| **Lama sesi** | 10 | <7,3 menit = 0 | 7,3-9,7 = 4 | 9,8-11,9 = 7 | | 12+ = 10 |

Batasnya diambil dari sebaran [GameAnalytics 2026](https://www.gameanalytics.com/reports/2026-roblox-report), kecuali yang bertanda saran. Datanya Agustus 2025 sampai Juli 2026 dari game yang sudah besar. Kalau sudah lebih dari setahun, cari laporan terbaru dan sebutkan patokan mana yang dipakai.

- **Kalau dashboard Roblox menampilkan rentang "game serupa", pakai itu.** Di bawah P50 = sepertiga poin, P50 sampai di bawah P90 = dua pertiga, P90 ke atas = penuh.
- **Jumlah pemain baru minimal (saran):** D1 1.000, D7 3.000, D30 5.000. Di bawah itu angkanya terlalu goyang.
- **Metrik yang belum cukup datanya dikosongkan**, lalu hitung: poin didapat / poin maksimal metrik yang terisi x 100. Minimal D1 dan D7 harus terisi. Kalau belum, Skor Data belum ada dan yang dipakai hanya Skor Desain.
- Lama sesi sengaja berhenti di 12 menit. Sesi yang lebih panjang tidak menambah skor, karena main lama tidak selalu berarti puas.
- Jangan nilai minggu saat iklan atau event besar. Pemain baru yang membludak biasanya menurunkan retensi sementara.

Tidak dinilai, tetapi wajib dilihat: pemain baru yang keluar sebelum 1 dan 3 menit, serta hari main bareng teman. Bandingkan dengan versi sebelumnya.

## Cek aman

### Tanda merah

Satu jawaban **ya** berarti jangan dirilis untuk pemain di bawah 16 tahun sebelum diperbaiki.

| # | Pertanyaan |
| --- | --- |
| M1 | Ada item acak yang dibayar dengan Robux, atau dengan mata uang yang bisa dibeli dengan Robux? Termasuk luck dan spin tambahan |
| M2 | Kalau absen seminggu, pemain kehilangan sesuatu yang sudah dimiliki? Misalnya streak, tanaman, atau barang dicuri |
| M3 | Ada hitung mundur palsu, stok palsu, atau teks mendesak seperti "LAST CHANCE"? |
| M4 | Pemain bisa membayar untuk melewati kesulitan atau waktu tunggu yang sengaja dibuat? |
| M5 | Harga atau isi barang tidak jelas sebelum dibayar? |
| M6 | Ada pesan yang membuat pemain merasa bersalah saat keluar atau absen? |
| M7 | Keluar dipersulit, atau keluar menghapus kemajuan yang sudah tersimpan? |
| M8 | Ada feed video otomatis yang memberi hadiah menonton? |

### Tanda kuning

Boleh ada, tetapi tulis alasannya dan pantau.

| # | Pertanyaan |
| --- | --- |
| K1 | Ada event terbatas yang hadiahnya tidak pernah kembali? |
| K2 | Ada hadiah yang bertambah karena lama online, lebih dari 30 menit? |
| K3 | Ada hadiah acak gratis? |
| K4 | Ronde berikutnya mulai sendiri tanpa pilihan berhenti yang jelas? |
| K5 | Kurang dari 80% pemain menjawab ya untuk "Tadi seru dan sepadan dengan waktumu?" |

K5 penting: kalau skornya tinggi tetapi jawabannya rendah, game itu menahan pemain tanpa membuat mereka senang.
