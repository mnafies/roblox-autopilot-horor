# Mengatur pemakaian produksi 0.8.0

Lihat [pusat kendali](PUSAT.md) untuk jeda penugasan, prioritas, riwayat harian dan ekspor lokal.

Untuk konfigurasi khusus Codex dan alur dua platform lihat [panduan perpindahan](LINTAS.md).

Kit 1.6.0, gerbang uji seram, persetujuan owner, dua bahasa dan pemeriksaan agent terpisah tetap berlaku. Fitur ini memakai pustaka standar Python 3.11. Tidak menghubungi penyedia, mengganti akun, membeli kuota, membuka Studio atau memberi izin alat.

## Memulai

Dari root game panggil `python "<PLUGIN>/dashboard/rencana.py" . 1 --brief` untuk tahap 1. Sesuaikan tahap dengan STATUS dan gerbang produksi. `--usage` menampilkan pengukuran bulan UTC berjalan. Tanpa --brief terlihat seluruh alasan penundaan. Pasang ulang plugin dari checkout dan mulai sesi Claude Code baru agar hook termuat. Untuk game lama bandingkan BACKLOG dan salin templat EFISIENSI.json bila belum ada. Jangan menimpa keputusan owner.

Templat docs/studio/EFISIENSI.json memakai billing unknown, maksimal tiga pekerjaan, batas nol berarti belum disetel. Hanya owner menetapkan batas. Pilih billing subscription untuk paket langganan atau api untuk API yang sudah diizinkan. Pilihan hanya untuk pembukuan saat data masuk. Jangan menebak jalur tagihan dari nama model. Hindari campur akun dalam satu sesi. Riwayat lama tidak direklasifikasi bila konfigurasi berubah.

- monthly_tokens membatasi jumlah input biasa, output, baca dan tulis cache teramati. Ini batas internal proyek. Kuota paket langganan dan waktu reset sebenarnya tidak tersedia dari penghitung ini.
- monthly_idr membatasi anggaran proyek. Isi spent_month dalam format YYYY-MM UTC dan spent_idr dari pengeluaran nyata bulan itu, termasuk biaya lain yang dialokasikan ke game. Jangan menyimpan tagihan, kredensial atau data pribadi di file. Untuk tarif API isi idr_per_million sebagai objek dengan nama model persis dan empat bilangan bulat rupiah per sejuta token sesuai urutan input biasa, output, baca cache, tulis cache. Gunakan tarif efektif sesuai perjanjian termasuk jenis cache. Tanpa tarif lengkap estimasi API kosong. Langganan dan unknown tidak dikalikan tarif API. Dashboard membedakan estimasi dan pengeluaran dilaporkan. Tidak menghitung pajak, biaya alat, kurs atau tagihan penyedia secara otomatis.
- **reserve_tokens** dan **reserve_idr** menyediakan ruang untuk pekerjaan berikutnya. Tetapkan cadangan per pekerjaan termasuk review dan perbaikan dari bukti produksi sebelumnya. Bila batas aktif tanpa cadangan atau informasi pemakaian, rencana menunda dispatch terkait. Anggaran rupiah memakai angka terbesar antara total dilaporkan dan estimasi API agar tidak menghitung invoice dua kali. Perbarui pengeluaran rutin. Angka terbesar bisa meremehkan biaya bila biaya lain dan API belum direkonsiliasi.
- Kapasitas mengikuti minimum parallel, tiga, dan jumlah cadangan yang muat. Pada 80% batas atau RAM bebas Windows kurang dari 2 GiB, maksimal satu. Render suara jeda sebelum take baru jika RAM tinggal 2 GB atau kurang atau ruang disk di bawah 512 MiB. Jalankan ulang setelah tersedia. Tidak membatalkan pekerjaan berjalan. Anggaran ini pengendalian awal, bukan jaminan plafon biaya. Semua layanan berbayar tetap perlu persetujuan owner tersendiri.

## Pengukuran dan privasi

Hook catat.py untuk game terdaftar membaca tambahan JSONL pada PostToolUse, Stop dan SubagentStop. Hook dispatch memperbarui sesi utama untuk panggilan produksi bertanda. Input yang didukung mengikuti [referensi hook Claude Code](https://code.claude.com/docs/en/hooks). Pembaca mengharapkan struktur projects/<proyek>/<sesi>.jsonl dan <sesi>/subagents/agent-<id>.jsonl dalam konfigurasi Claude lokal. Hanya entri assistant dengan message.id, model, timestamp dan usage dipakai. Teks dibaca saat parsing dan tidak disimpan. Satu ID respons dihitung sekali dengan maksimum setiap penghitung, termasuk setelah rotasi. Dua kolom cache opsional yang tidak ada dihitung nol. Blok terakhir tanpa newline ditunda. Kesalahan baris dihitung sebagai skipped_records. Tagihan sebenarnya, panggilan tanpa catatan, konteks tersembunyi dan selisih waktu tulis asinkron tidak dapat dipastikan. Jika transkrip tidak tersedia atau format berubah, hasil bisa kosong atau sebagian. Jangan menyamakan null dengan gratis.

Ledger SQLite di ~/.roblox-autopilot-horor/usage terpisah per hash jalur game. Isinya penghitung per hash ID, bulan, peran, model, tipe pembayaran, posisi baca dan kunci tugas. Dashboard hanya menampilkan agregat di Ringkasan. Pemindahan game ke jalur lain memulai ledger baru. Bukti dan keputusan kreatif tetap di proyek. Jangan memasukkan ledger ke Git.

## Pekerjaan dan pemulihan

Lihat [alur agent](../skills/game-director/references/tim-agent.md). Kunci berlaku lokal untuk Agent produksi dengan description bertanda seperti [S2:T04] saja. Ringkasan mengambil tindakan dari BACKLOG, laporan pembuat dan tinjauan. Perintah --recover T04 melepas klaim lokal tanpa menghapus laporan. Gunakan setelah memastikan tidak ada agent aktif. Klaim bisa tertinggal bila Claude menolak peluncuran setelah hook. Simpan perubahan dan cek git, bukti uji dan ID agent sebelum melanjutkan. Rencana tidak menandai tugas selesai sendiri.

Hook tidak mengirim permissionDecision allow. Untuk pekerjaan mekanis tertentu di art-source/export pada sesi Opus, hook mengusulkan Sonnet melalui updatedInput. Lainnya mewarisi sesi. Keputusan akhir bergantung pada [dukungan model subagent](https://code.claude.com/docs/en/sub-agents) dan kebijakan host. Perintah tanpa tag, SendMessage, sesi berbeda komputer, biaya director dan layanan luar tidak dikunci. Jangan gunakan mode manual untuk melewati batas. Pastikan tinjauan dan QA sudah didanai sebelum memulai.

## Benchmark lokal

Sebelum perubahan pada bef6c00 dan setelah perubahan, empat paket masukan mencakup agent pembuat dan QA, modul sumber, skill kedua peran termasuk rating, skill bidang, serta SPEK kit untuk pembuat. Pengujian ini tidak memanggil Claude. Perintah `python tests/benchmark_context.py` memerlukan riwayat Git dasar dan tiktoken 0.12.0 khusus benchmark. o200k_base menghitung token lokal secara tepat untuk tokenizer itu. Ini proksi untuk Claude. Tidak termasuk prompt host, percakapan, keluaran model, cache sesungguhnya atau hasil pemanggilan alat lain.

| Paket | Byte awal | Byte akhir | o200k awal | o200k akhir |
| --- | ---: | ---: | ---: | ---: |
| Dialog dua bahasa | 111774 | 98425 | 29239 | 25516 |
| Monster | 115223 | 102901 | 30603 | 27280 |
| Simpan | 119669 | 97071 | 30823 | 24579 |
| HUD | 122304 | 101887 | 32443 | 26730 |
| Total | 468970 | 400284 | 123108 | 104105 |

Pengurangan 14,6% byte dan 15,4% token proksi. Bagian historis yang tidak relevan dikeluarkan. Baca full saat pekerjaan menyentuh banyak bidang. Risiko konteks hilang masih perlu diperiksa di produksi.

Terpisah, plan untuk 1.200 baris contoh dengan dua bahasa dan dua seed menghasilkan 4.800 take tertunda dan 2.400 pasangan tanpa hasil pada kedua mode. Log penuh 418.029 byte dan 208.806 token proksi. Log --brief 98 byte dan 25 token proksi. Ini penghematan keluaran CLI saja. Host dapat memotong log sebelum masuk konteks. Mode ringkas tidak menampilkan setiap hash, gunakan mode penuh untuk audit. Tidak ada audio atau kualitas akting yang diukur dalam simulasi ini.
