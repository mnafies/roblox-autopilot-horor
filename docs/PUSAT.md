# Autopilot Studio 0.8.0

Satu dashboard untuk game yang sama di Claude Code dan Codex. Buka dari komputer Windows pemilik. Tidak perlu server internet, akun tambahan, npm atau layanan berbayar untuk menjalankannya.

## Pemasangan dan pembaruan

Gunakan Python 3.11+, Git dan checkout yang dipercaya. Untuk pemasangan baru jalankan blok ini di PowerShell.

```powershell
$Plugin = Join-Path $HOME "horor-studio-080"
git clone --branch feature/studio-command-center https://github.com/mnafies/roblox-autopilot-horor.git "$Plugin"
python "$Plugin\dashboard\dashboard.py" buka
```

Jika sudah memakai 0.7.0, kamu bisa mempertahankan checkout lama dan memasang versi ini di folder baru. Folder game, catatan, anggaran, ledger dan bukti tetap di lokasi semula. Untuk memperbarui checkout 0.8.0 yang bersih gunakan `git -C "$Plugin" pull --ff-only` di cabang ini lalu ulangi perintah buka. Server memperbarui salinan lokal, menjaga daftar game dan memakai port kosong berikutnya jika 7980 terpakai. Jangan menjalankan dua versi plugin secara bersamaan.

Untuk mengaktifkan penjadwal baru di **kedua** host, ikuti [pemasangan plugin](LINTAS.md) dengan variabel Plugin di atas. Gunakan checkout ini untuk Claude dan bangun ulang marketplace Codex. Hentikan semua penulis dan ikuti prosedur transfer saat mengganti sesi. Versi lama atau pemanggilan agent langsung di luar penjadwal tidak mematuhi kontrol baru.

Buka [dashboard lokal](http://localhost:7980). Game dari templat biasanya sudah terdaftar. Untuk proyek lama, tentukan folder yang memiliki docs/studio dan daftarkan dengan akses sesuai kebutuhan. Contoh ini memakai akses baca saja.

```powershell
$Game = Read-Host "Jalur lengkap folder game"
python "$Plugin\dashboard\dashboard.py" daftarkan "$Game" --baca-saja
python "$Plugin\dashboard\dashboard.py" buka --proyek "$Game" --halaman ringkasan
```

Hanya owner yang boleh memilih akses tulis. Untuk proyek yang kamu miliki, ganti `--baca-saja` dengan `--boleh-tulis` dan ulangi pendaftaran bila membutuhkan catatan atau kontrol penjadwal.

## Navigasi

Pilih nama game di kiri untuk kembali ke daftar. Tombol panel menciutkan menu. Di ponsel, buka menu dengan tombol kiri atas. Gunakan Ctrl+K untuk mencari tugas, dokumen dan aset. Tema gelap adalah bawaan. Preferensi tema dan menu serta tanda baca notifikasi disimpan di browser.

| Halaman | Apa yang bisa kamu lakukan |
| --- | --- |
| Ringkasan | Lihat sampul lokal, tahap, pemilik sesi, bukti terbaru, tugas, hambatan, anggaran token dan catatan. |
| Tim agent | Saring status, urutkan agent, lihat klaim, pemilik, pemeriksa, laporan dan akses yang dipesan. Minta tinjauan lewat catatan. Jeda atau buka kembali penugasan, atau dahulukan satu tugas. |
| Produksi | Ikuti tahap dan papan tugas. Buka kartu untuk melihat syarat, ketergantungan, bukti, commit dan hal yang belum diuji. Klik nomor pada jalur ketergantungan. |
| Persetujuan | Periksa pertanyaan di STATUS.md, hasil tinjauan kreatif serta riwayat kendali. |
| Aktivitas | Saring tugas terhambat, permintaan, temuan QA, risiko biaya, tahap dan perubahan. Tandai dibaca per browser. |
| Arah kreatif | Buka premis, pilar permainan, narasi, seni, konsep, keputusan dan prototipe. Opsi spoiler menyembunyikan isi kreatif serta halaman bab. Dokumen, pencarian dan media lain tetap dapat mengungkap cerita. |
| Bab & dunia | Pilih bab dan lihat narasi, kurva ketegangan, tugas, dialog dan media terkait. Bandingkan rencana dengan hasil yang ditulis di LEVEL.md. |
| Pustaka aset | Cari dan saring jenis, alat, status dan bab. Pratinjau gambar, audio dan model yang didukung. Buka rincian sumber, lisensi serta ID bila tercatat. |
| Studio suara | Bandingkan dua bahasa, dengarkan take, lihat pemeriksaan sinyal, beri skor serta minta take baru. |
| Audio & sinema | Cari musik, ambience, suara dan video. Pilih sampai dua versi untuk dibandingkan. |
| Rekaman game | Buka bukti visual, klip dan perbandingan dengan rancangan. |
| Kualitas & QA | Telusuri temuan berat, sedang dan ringan, status, laporan, pengujian keamanan, performa dan putaran uji seram. |
| Pengalaman pemain | Periksa lembar anonim dan rata-rata per ukuran. Lihat putusan resmi terpisah dari nilai sampel. |
| Sistem & MCP | Periksa kapasitas komputer server, deteksi executable, hasil doctor terakhir dan performa Roblox yang tercatat. |
| Token & biaya | Pilih host, bulan dan periode. Tekan batang untuk rincian, ekspor data grafik ke CSV. Lihat pemakaian agent dan model bulan berjalan. |
| Dokumen | Baca dan cari di panduan produksi. |
| Git & pemulihan | Periksa branch, perubahan lokal, commit, checkpoint serta cadangan. Pemulihan dan pelepasan klaim tetap di terminal. |
| Peluncuran | Periksa identitas DEV dan LIVE yang tercatat, gerbang utama, pemasangan dan bahan promosi. Centang langkah manual yang sudah benar-benar dilakukan. |
| Setelah rilis | Tinjau metrik yang dicatat, usulan dan rencana konten. Tidak ada permintaan langsung ke Roblox Analytics. |

## Kendali owner

Hanya dari terminal lokal owner di PC. Tetapkan variabel Plugin dan Game seperti di atas jika membuka PowerShell baru.

```powershell
python "$Plugin\dashboard\dashboard.py" izin "$Game"
```

Kode acak berlaku 15 menit untuk satu proyek. Membuat kode baru membatalkan yang sebelumnya. Jangan pernah mengirim kode ke chat, agent, tangkapan layar atau orang lain. Tempel hanya di dialog tindakan pada localhost. Kode tidak disimpan di browser. Tindakan ditolak jika status telah berubah. Muat ulang dan periksa kembali.

- **Jeda** menahan klaim baru dari rencana.py di kedua platform. Pekerjaan yang sudah berjalan bisa tetap berjalan. Lanjutkan membuka klaim yang memenuhi syarat. Prioritas memengaruhi urutan tugas menunggu dan tetap menghormati review, dependensi, batas biaya dan konflik Studio.
- **Keputusan kreatif** berlaku untuk versi rancangan dan daftar tunggu di tahap B atau C. Setujui hanya arah yang dijelaskan secara tunggal. Jika ada beberapa pilihan, berikan pilihan yang tepat di sesi director. Director membaca respons lewat `studio.py inspect`, mencocokkan bukti dan mencatat persetujuan di STATUS.md sesuai prosedur. Perubahan dokumen membatalkan kecocokan. Keputusan tidak mengubah tahap, rating atau izin berisiko tinggi.
- **Tindakan berisiko** seperti perubahan visi besar, rating, pembelian, penghapusan, unggahan dan rilis publik tetap memerlukan persetujuan eksplisit di sesi owner. Pastikan usulan menjelaskan dampak, alasan, biaya, risiko, bukti dan alternatif. Bila kurang, minta revisi. Tidak ada tombol untuk melewati uji manusia, menerbitkan game atau menjalankan shell.
- **Catatan dan umpan balik** masuk ke CATATAN.md. Agent menanganinya lewat revisi. Catatan bukan izin atau perintah. Persetujuan suara akhir tetap di alur sinema dengan lisensi, bukti dengar dan pengujian playback. Centang pemasangan tetap di PASANG.md.
- **Log lokal** mencatat waktu UTC, jenis tindakan kendali, sasaran dan versi. Riwayat menampilkan 100 keputusan terbaru. SQLite per proyek berada di folder usage yang sama dengan versi 0.7.0. Pencadangan game tidak memindahkan ledger atau sesi host.

## Akses ponsel

Dashboard lengkap hanya untuk localhost di PC. Untuk mengakses tampilan lengkap dari jauh gunakan tampilan desktop privat yang sudah diamankan dan disetujui owner. Jangan buka port 7980 di router, jaringan lokal atau internet.

Ada mode ringkas terpisah untuk relai privat yang sudah kamu miliki. Dari terminal owner jalankan perintah berikut.

```powershell
python "$Plugin\dashboard\dashboard.py" pantau "$Game"
```

Proses membuka satu port loopback acak, menampilkan alamat dan kode baru, lalu berhenti setelah satu jam atau Ctrl+C. Gunakan hanya melalui penerusan port privat terenkripsi dan terautentikasi yang sudah dikonfigurasi. Gunakan nomor port yang sama pada kedua ujung. Di browser ponsel buka alamat **localhost** yang tercetak dan masukkan kode. Tidak ada pemasangan VPN, SSH, perubahan firewall atau relai otomatis. Bila belum memiliki saluran privat, tetap gunakan komputer lokal.

Mode ringkas hanya mengirim nomor tahap, platform, hitungan tugas, bukti dan antrean. Tidak ada nama game, isi tugas, akses file, audio, kendali atau tulisan. Putuskan koneksi di browser dan hentikan proses pada PC setelah selesai. Jangan meneruskan port dashboard utama. Keamanan lokal mengandalkan akun Windows yang dipercaya, termasuk proses lain yang berjalan sebagai pemilik akun.

## Sumber dan batas angka

- Capaian tugas dihitung dari jumlah tugas selesai dengan rujukan berkas lokal yang ditemukan dan tidak kosong, dibagi semua tugas selain kategori nanti. Persentase dibulatkan. Ini tidak mengukur durasi kampanye, kualitas hasil atau izin rilis. Jumlah bab berasal dari STATUS.md. Angka peran menghitung nama peran unik yang ditugaskan. Waktu sejak klaim berbeda dari lama eksekusi.
- Pilih nama sampul yang mengandung cover, hero, thumbnail atau sampul di peluncuran atau docs/studio/rancangan. Tanpa sampul, ringkasan mencoba gambar bukti terbaru lalu ikon. Dashboard tidak menilai keaslian gambar.
- Gunakan subjudul `### Bab 1: Judul` di NARASI, LEVEL, AUDIO, ART, GDD atau PRODUKSI. Gunakan Bab 1 atau C01 di nama tugas, adegan atau pemakaian aset. LEVEL mengikuti lima kolom templat. Nilai kosong tidak diisi nol. ASSETS.md tetap menerima kolom lama dan kolom opsional Bab, Tag, Versi dan Optimasi.
- Studio suara membaca naskah, metadata take siap dan reviews.json. Jumlah persetujuan di registri dapat mencakup versi lama. Saat diputar, WAV pilihan diperiksa terhadap SHA-256 yang tersimpan. Daftar tidak memverifikasi ulang seluruh WAV atau menghitung rasio hit cache. Kegagalan tanpa artefak tidak terlihat. Gelombang dihitung di browser atas permintaan untuk audio sampai 4 MiB. Audisi tersamar menyembunyikan metadata dan mengacak urutan di layar. Untuk evaluasi buta resmi gunakan [alur sinema](SINEMA.md). File private, blind, metadata mentah dan rekaman sumber tidak boleh dimasukkan ke galeri publik. Jangan pernah menaruh rekaman privat di luar folder yang dilindungi.
- Putaran uji manusia berasal dari HASIL.md dan PLAYTEST.md. Hanya gerbang resmi boleh menghitung kelulusan. Tabel opsional di bawah `## Penilaian pengalaman` dalam PLAYTEST.md memakai satu baris per lembar anonim. Gunakan skor 1–5 untuk Kagum, Imersi, Takut, Adrenalin, Atmosfer, Cerita, Kejelasan, Keadilan monster, Dampak emosi, Kepuasan dan Ingin mengulang. Kosongkan ukuran yang belum dinilai. Jangan mencampur simulasi atau data identitas.
- Sistem mengambil sampel CPU Windows antardua permintaan, RAM dan kapasitas disk. Cache sampel minimum 10 detik. GPU dan instalasi lokal berasal dari doctor. Status terdeteksi atau terdaftar tidak membuktikan koneksi. Untuk verifikasi ikuti [cek integrasi](LINTAS.md). Tidak ada pelacakan proses agent, VRAM, FPS, jaringan game atau kuota penyedia secara langsung.
- Lihat [aturan anggaran](EFISIENSI.md). Hitungan Claude baru memiliki tanggal UTC. Untuk impor Codex tambahkan `--day 2027-01-02` hanya bila eksekusi lengkap terjadi pada tanggal tersebut, bersama `--month 2027-01`. Entri tanpa tanggal tetap bulanan. Grafik memuat 31 periode terakhir dengan data pada filter yang dipilih. Hari tanpa data tidak diisi nol. Tidak ada pembelian, atribusi token ke tugas atau perkiraan kuota otomatis.
- Bila terjadi gangguan, periksa label pembaruan dan muat ulang. Dashboard menahan pembaruan selama dialog atau media aktif. Simpan catatan sebelum berpindah halaman.

## Verifikasi pengembang

Jalankan `python -m unittest discover tests -v`. Tes browser memerlukan playwright-core dan Edge di lingkungan pengujian terpisah. Gunakan hanya proyek contoh yang terisolasi. tests/peramban.cjs menulis catatan, klip dan langkah pemasangan pada fixture. Gunakan STUDIO_SERIAL=1 untuk mesin dengan memori terbatas. Jalankan `node tests/command_center.cjs http://localhost:7980/ ID_PROYEK FOLDER_HASIL` untuk inspeksi lima ukuran. Atur AXE_PATH ke axe.min.js lokal untuk memeriksa aksesibilitas. Tidak ada pustaka pengujian yang harus dipasang pemakai dashboard.

Untuk menguji kendali di proyek sementara dan monitor di port terpisah, jalankan `node tests/controls.cjs`. Pilih Firefox yang dipasang Playwright dengan `$env:TEST_CHANNEL="firefox"` untuk kedua tes baru. Hapus variabel dengan `Remove-Item Env:TEST_CHANNEL` untuk kembali ke Edge.

## Pratinjau

Tangkapan layar berikut berasal dari Edge di Windows. Proyek **DEMO** Peron Terakhir memakai ilustrasi, catatan, angka pemakaian dan nada uji sintetis di profil terpisah. Angka tersebut hanya memperagakan tampilan. Penilaian game dan suara memerlukan bukti proyek sendiri.

| Ruang kerja | Desktop 1440 px | Ponsel 360 px |
| --- | --- | --- |
| Ringkasan | [Desktop](preview/ringkasan-1440.jpg) | [Ponsel](preview/ringkasan-360.jpg) |
| Studio suara | [Desktop](preview/suara-1440.jpg) | [Ponsel](preview/suara-360.jpg) |
| Bab dan dunia | [Desktop](preview/bab-1440.jpg) | [Ponsel](preview/bab-360.jpg) |
| Token dan biaya | [Desktop](preview/biaya-1440.jpg) | [Ponsel](preview/biaya-360.jpg) |

## Hasil uji cabang 0.8.0

Pengujian lokal di Windows menggunakan profil terpisah pada localhost port 18740. Semua 136 tes Python, 48 tes logika Luau, tiga pemeriksaan tipe dan API serta 52 pemeriksaan peramban lama di Edge lulus. Pemutaran video memakai WebM sintetis dari pengujian sebelumnya karena MediaRecorder sempat menghasilkan berkas kosong.

| Peramban headless | Tampilan tanpa luapan horizontal | Halaman tanpa temuan axe pada 1440 px | Buka pertama | Median 25 navigasi |
| --- | --- | --- | --- | --- |
| Edge | 95/95 | 19/19 | 1.518 ms | 185 ms |
| Firefox | 95/95 | 19/19 | 1.235 ms | 188 ms |

Setiap halaman diperiksa pada lebar 360, 390, 768, 1440 dan 1920 piksel. Waktu diukur hingga navigasi aktif, judul siap dan fon selesai dimuat, termasuk buka pertama dan kunjungan ulang. Kedua peramban menjalankan tes kontrol di proyek sementara, menolak kode salah, menyimpan jeda, lanjut, prioritas dan permintaan revisi, serta menghubungkan dan memutus monitor. Pemutaran WAV, kecepatan, gelombang dan audisi tersamar diuji dengan nada buatan.

Hasil ini terbatas pada data uji. Pengujian belum mencakup semua kombinasi kontrol, pembaca layar, HP fisik, terowongan privat, produksi kampanye besar, sesi agent langsung atau uji di game Roblox. Hasil axe hanya mencakup pemeriksaan otomatis yang dipilih dalam skrip.
