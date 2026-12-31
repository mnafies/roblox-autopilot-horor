---
name: audit-ketagihan
description: Skor daya pikat game cerita atau rancangannya. Lanjut bab, tamat, alasan kembali, tanda merah belanja dan isi.
user-invocable: false
---

# Audit ketagihan

Untuk horor cerita, "ketagihan" berarti **pemain ingin tahu kelanjutannya, menamatkannya, dan punya alasan kembali**. Skornya menilai bukti untuk itu, bukan banyaknya fitur, dan bukan seberapa seram gamenya. Yang belum diuji ditulis sebagai rentang. Batas belanja dan isi dinilai terpisah, jadi skor tinggi tidak menghapus tanda merah.

Bobotnya disusun dari riset dan belum divalidasi. Katakan ini sekali di laporan.

Kapan dijalankan dan syarat lulusnya ada di `psikologi-pemain`. Batas belanja dan isi ada di `batas-dan-rating`. Lulus audit tidak menggantikan gerbang uji seram. Tanda merah di sini adalah cara memeriksanya.

## Langkah

1. **Kumpulkan bukti.** Baca dokumen desain, status, catatan playtest, kode, dan audit sebelumnya. Kalau game-nya ada di branch lain, baca lewat `git show` tanpa pindah branch. Catat commit-nya.
2. **Baca [references/rubrik.md](references/rubrik.md)**, lalu isi 26 cek dengan bobot yang sama persis. Bobot tetap membuat skor bisa dibandingkan antar-audit.
3. **Isi M1-M8 dan K1-K5** dari kode toko, data tersimpan, dan teks yang dilihat pemain. Yang baru dugaan ditulis `M5?`, tidak dimasukkan ke `--merah`, dan disebut "perlu dicek".
4. **Tulis laporan** dengan format di bawah, biarkan baris `[SKOR]` apa adanya, dan simpan ke `docs/studio/audit/YYYY-MM-DD-ketagihan.md`, atau `docs/audit/` kalau `docs/studio/` tidak ada. Buat file baru tiap audit. Kalau pengguna melarang mengubah file, simpan di folder sementara.
5. **Hitung dengan skrip.** `--tulis` mengganti baris `[SKOR]` di laporan dengan hasilnya:

```text
python "${CLAUDE_SKILL_DIR}/scripts/skor.py" LAPORAN.md --tulis --merah M1,M2 --bab1 34 --n-bab1 900 --lanjut 61 --n-lanjut 310
```

   Hapus opsi yang tidak ada datanya. Metriknya `bab1`, `lanjut`, `tamat`, `menit3`, dan `d1`, dan `--n-<metrik>` adalah jumlah pemain di baliknya.
6. **Sampaikan ke pengguna:** skor dan keputusan, tiga kekuatan, tiga kebocoran, tanda merah, lalu satu langkah berikutnya. Kalau ada audit lama, sebutkan apa yang berubah.

## Nilai mengikuti bukti

Tiap cek bernilai penuh, setengah, atau nol.

Pakai baris pertama yang cocok:

| Bukti yang ada | Batas bawah | Batas atas |
| --- | --- | --- |
| **Kode**: terlihat di kode, atau dokumen menyebutnya sudah jadi atau sudah rilis | Nilainya | Nilainya |
| **Kode**: baru rencana | Setengah dari yang direncanakan, dibulatkan ke pilihan di bawahnya | Nilai yang direncanakan |
| **Kode**: semua kode atau seluruh dokumen game sudah dibaca dan fiturnya tidak ada | Nol | Nol |
| **Kode**: tidak disebut, dan kodenya tidak tersedia | Nol | Penuh |
| **Main**: ada catatan dari 5-8 penguji luar | Nilainya | Nilainya |
| **Main**: dokumen atau desainnya sudah menunjukkan angka yang gagal atau setengah, misalnya aksi inti pertama baru di menit ke-6 | Nilainya | Nilainya |
| **Main**: ada hasil tercatat **untuk cek itu** (waktu, jumlah, titik macet) dari bot, pembuat, atau teman | Setengah | Penuh |
| **Main**: hanya pujian umum, atau tidak ada catatan | Nol | Penuh |

C1 diambil dari jawaban penguji baru untuk "ingin lanjut ke bab berikutnya?". Pujian "seram banget" bukan jawaban itu, jadi C1 tetap `0-8/8`.

Tingkat dan keputusan dibaca dari **batas bawah**. Rentang lebar berarti "uji dulu", bukan "game-nya jelek". Jelaskan itu ke pengguna.

## Rumus

Skrip menerapkan semuanya. Ini untuk menjelaskan hasilnya:

- **Tanpa Skor Data:** Skor Ketagihan = Skor Desain. Plafon 49 kalau C1 nol, dan 69 kalau A2 atau A3 nol.
- **Dengan Skor Data:** 0,4 x Desain + 0,6 x Data, tanpa plafon. Metrik bab satu dan lanjut harus punya cukup pemain.
- **Tingkat:** 0-39 Belum memikat, 40-59 Ada potensi, 60-74 Bikin penasaran, 75-89 Memikat, 90+ Sangat memikat.

| Keputusan | Syarat |
| --- | --- |
| BELUM | Ada tanda merah, atau syarat di bawah tidak terpenuhi |
| SIAP DIUJI LUAS | Belum ada Skor Data, batas bawah 60+, C1 minimal setengah |
| SUDAH BIKIN PENASARAN | Skor akhir dan Skor Data 60+ |
| TERBUKTI MEMIKAT | Skor akhir dan Skor Data 75+ |

## Kalau belum semua bab jadi

- Setelah tahap 2: D, F, dan G dinilai dari rencananya di NARASI.md, sesuai baris "baru rencana" di atas.
- Masih ide: nilai semuanya dari rencana. Hasilnya berguna untuk mencari kelemahan, bukan untuk dipamerkan.
- Game yang bukan horor cerita tidak dinilai di sini.

## Kalau pengguna juga minta diperbaiki

Selesaikan laporan dari kondisi **sebelum** diubah. Setelah itu kerjakan paling banyak tiga perbaikan sebagai pekerjaan terpisah: tanda merah dulu, lalu C1, A2, dan A3, lalu Prioritas tertinggi. Skor baru naik lewat audit ulang.

- Harga, isi toko, dan barang yang sudah dibeli pemain adalah keputusan pemilik. Ajukan pilihannya dulu.
- Kalau kodenya tidak tersedia, tulis perubahan yang disarankan.

`Prioritas = (nilai penuh - batas bawah) / usaha`, dengan usaha 1 (sehari), 2 (beberapa hari), atau 3 (seminggu atau lebih). Tanda merah ditulis `WAJIB`, di baris teratas.

## Format laporan

```text
# Audit ketagihan: NAMA GAME, TANGGAL (commit)

[SKOR]
Batas belanja dan isi: HIJAU | KUNING (K_) | MERAH (M_)
Dinilai dari: dokumen | kode | playtest | data. Game dijalankan: ya | tidak

| Cek | Nilai | Bukti |
| --- | --- | --- |
| A1 | 4/4 | Bisa berjalan 3 detik setelah layar terbuka, `Intro.luau:40` |
| A2 | 3-6/6 | Radio berbunyi di detik ke-35; belum ada penguji luar |
... sampai G3, 26 baris

Tanda merah dan kuning: nomor, bukti, gantinya
Tiga kekuatan:
Tiga kebocoran terbesar:

| Perbaikan | Cek | Poin | Usaha | Prioritas |

Belum bisa dinilai, dan cara mengujinya:
```

## Tempat mencari bukti di proyek Roblox

| Cek | Cari |
| --- | --- |
| A1, A4 | Skrip klien saat pemain masuk, `ScreenGui` yang langsung terbuka, adegan pembuka |
| B2, B3 | Titik simpan di modul `Chapters`, waktu tenggang, bantuan setelah gagal |
| C3, D4 | Grafik tegang di LEVEL.md, daftar kejutan di GERAK.md |
| D1, D3, F1 | Tangga misteri dan isi tiap bab di NARASI.md |
| E1 | `SocialService`, `PromptGameInvite`, server privat |
| M2 | Data tersimpan yang memakai `os.time()` atau tanggal |
| M1, M4, M5, M6 | `MarketplaceService`, `ProcessReceipt`, `math.random` atau `Random.new()` di dekat pembelian, `PolicyService` |

## Yang sering keliru

- **Menilai game cerita dengan D7.** Orang yang tamat tidak wajib kembali minggu depan. Pakai bab satu, lanjut, dan tamat.
- **Membaca angka dari beberapa ratus pemain.** Masih goyang. Sebutkan, tetapi jangan masukkan ke skor.
- **Menyebut skor ini sebagai nilai seram.** Yang menilai seram adalah orang.
- **Melewatkan item acak yang tidak langsung.** Robux ke mata uang lalu ke kotak tetap M1.
- **Menaikkan skor karena pengguna berharap tinggi.** Tawarkan cerita jujur yang bisa dibagikan sebagai gantinya.
