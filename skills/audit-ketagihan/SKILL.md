---
name: audit-ketagihan
description: Skor ketagihan dan retensi game atau rancangannya, D1/D7/D30, tanda merah untuk anak.
user-invocable: false
---

# Audit ketagihan

Skor di sini menilai **bukti bahwa pemain ingin main lagi**, bukan banyaknya fitur. Yang belum diuji ditulis sebagai rentang. Keamanan untuk anak dinilai terpisah, jadi skor tinggi tidak menghapus tanda merah.

Bobotnya disusun dari riset dan belum divalidasi. Katakan ini sekali di laporan.

Kapan dijalankan dan syarat lulusnya ada di `psikologi-pemain`. Batas untuk anak ada di `roblox-kids-audience`. Tanda merah di sini adalah cara memeriksanya.

## Langkah

1. **Kumpulkan bukti.** Baca dokumen desain, status, catatan playtest, kode, dan audit sebelumnya. Kalau game-nya ada di branch lain, baca lewat `git show` tanpa pindah branch. Catat commit-nya.
2. **Baca [references/rubrik.md](references/rubrik.md)**, lalu isi 26 cek dengan bobot yang sama persis. Bobot tetap membuat skor bisa dibandingkan antar-audit.
3. **Isi M1-M8 dan K1-K5** dari kode toko, data tersimpan, dan teks yang dilihat pemain. Yang baru dugaan ditulis `M5?`, tidak dimasukkan ke `--merah`, dan disebut "perlu dicek".
4. **Tulis laporan** dengan format di bawah, biarkan baris `[SKOR]` apa adanya, dan simpan ke `docs/studio/audit/YYYY-MM-DD-ketagihan.md`, atau `docs/audit/` kalau `docs/studio/` tidak ada. Buat file baru tiap audit. Kalau pengguna melarang mengubah file, simpan di folder sementara.
5. **Hitung dengan skrip.** `--tulis` mengganti baris `[SKOR]` di laporan dengan hasilnya:

```text
python "${CLAUDE_SKILL_DIR}/scripts/skor.py" LAPORAN.md --tulis --merah M1,M2 --d1 14 --n1 1200 --d7 2 --n7 3100 --sesi 11
```

   Hapus opsi yang tidak ada datanya. `--n1`, `--n7`, dan `--n30` adalah jumlah pemain baru di balik tiap metrik. Kalau datanya dari kelompok umur yang bukan sasaran game, tetap hitung dan sebutkan.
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
| **Main**: dokumen atau desainnya sudah menunjukkan angka yang gagal atau setengah, misalnya panen pertama menit ke-4 | Nilainya | Nilainya |
| **Main**: ada hasil tercatat **untuk cek itu** (waktu, jumlah, titik macet) dari bot, pembuat, atau teman | Setengah | Penuh |
| **Main**: hanya pujian umum, atau tidak ada catatan | Nol | Penuh |

C1 adalah uji polos: main tanpa hadiah, lalu dilihat siapa yang minta main lagi. Pujian "seru banget" bukan uji polos, jadi C1 tetap `0-8/8`.

Tingkat dan keputusan dibaca dari **batas bawah**. Rentang lebar berarti "uji dulu", bukan "game-nya jelek". Jelaskan itu ke pengguna.

## Rumus

Skrip menerapkan semuanya. Ini untuk menjelaskan hasilnya:

- **Tanpa Skor Data:** Skor Ketagihan = Skor Desain. Plafon 49 kalau C1 nol, dan 69 kalau B1 atau B2 nol.
- **Dengan Skor Data:** 0,4 x Desain + 0,6 x Data, tanpa plafon. D1 dan D7 harus punya cukup pemain.
- **Tingkat:** 0-39 Belum nagih, 40-59 Ada potensi, 60-74 Bikin betah, 75-89 Nagih, 90+ Sangat nagih.

| Keputusan | Syarat |
| --- | --- |
| BELUM | Ada tanda merah, atau syarat di bawah tidak terpenuhi |
| SIAP DIUJI LUAS | Belum ada Skor Data, batas bawah 60+, C1 minimal setengah |
| SUDAH BIKIN BETAH | Skor akhir dan Skor Data 60+ |
| TERBUKTI NAGIH | Skor akhir dan Skor Data 75+ |

## Menyesuaikan dengan genre

| Genre | "Satu putaran" (B2) | Uji polos (C1) |
| --- | --- | --- |
| Balap, arena | Satu ronde | Ronde tanpa hadiah |
| Tycoon, simulator, berkebun | Kumpul, jual, beli upgrade | Kumpul dan bangun tanpa angka uang |
| Obby | Satu rintangan sampai checkpoint | Rintangan tanpa skin dan koin |
| Co-op survival | Satu malam atau gelombang | Satu gelombang tanpa unlock |
| Roleplay, membangun | Satu adegan atau satu bangunan | Main bebas tanpa barang terkunci |

- Tidak ada kondisi gagal: A1 dan A3 penuh. Kehilangan karena absen dinilai di G2, H1, dan M2, bukan di A1.
- Game kreatif atau roleplay: C2 penuh kalau hasilnya berbeda karena pilihan pemain dan makin mahir makin kelihatan.
- Bukan Roblox: pakai Skor Desain saja, karena patokan Skor Data berasal dari Roblox.
- Masih ide: nilai dari rencananya. Hasilnya berguna untuk mencari kelemahan, bukan untuk dipamerkan.

Bandingkan skor game yang sama dari waktu ke waktu, bukan antar-genre.

## Kalau pengguna juga minta diperbaiki

Selesaikan laporan dari kondisi **sebelum** diubah. Setelah itu kerjakan paling banyak tiga perbaikan sebagai pekerjaan terpisah: tanda merah dulu, lalu C1, B1, dan B2, lalu Prioritas tertinggi. Skor baru naik lewat audit ulang.

- Harga, isi toko, dan barang yang sudah dibeli pemain adalah keputusan pemilik. Ajukan pilihannya dulu.
- Kalau kodenya tidak tersedia, tulis perubahan yang disarankan.

`Prioritas = (nilai penuh - batas bawah) / usaha`, dengan usaha 1 (sehari), 2 (beberapa hari), atau 3 (seminggu atau lebih). Tanda merah ditulis `WAJIB`, di baris teratas.

## Format laporan

```text
# Audit ketagihan: NAMA GAME, TANGGAL (commit)

[SKOR]
Aman untuk anak: HIJAU | KUNING (K_) | MERAH (M_)
Dinilai dari: dokumen | kode | playtest | data. Game dijalankan: ya | tidak

| Cek | Nilai | Bukti |
| --- | --- | --- |
| A1 | 6/6 | Kembali ke lintasan 1,5 detik, `Race.luau:120` |
| A2 | 3-6/6 | Bot selalu finis; belum ada penguji luar |
... sampai H1, 26 baris

Tanda merah dan kuning: nomor, bukti, gantinya
Tiga kekuatan:
Tiga kebocoran terbesar:

| Perbaikan | Cek | Poin | Usaha | Prioritas |

Belum bisa dinilai, dan cara mengujinya:
```

## Tempat mencari bukti di proyek Roblox

| Cek | Cari |
| --- | --- |
| A1, A3 | Logika respawn, bantuan kontrol, tingkat lawan komputer |
| B4 | Skrip klien saat pemain masuk, `ScreenGui` yang langsung terbuka |
| D1, D3 | Katalog barang, sumber hadiah, kurva XP |
| E1 | `SocialService`, `PromptGameInvite`, server privat |
| G2, H1, M2 | Data tersimpan yang memakai `os.time()` atau tanggal |
| M1, M4, M5 | `MarketplaceService`, `ProcessReceipt`, `math.random` atau `Random.new()` di dekat pembelian, `PolicyService` |

## Yang sering keliru

- **Memakai patokan umum "D1 bagus itu 20-40%".** Median Roblox 10,3%, dan 15,9% sudah masuk 10% teratas. Pakai tabel di rubrik.
- **Membaca D1 dari beberapa ratus pemain.** Angkanya masih goyang. Sebutkan, tetapi jangan masukkan ke skor.
- **Melewatkan item acak yang tidak langsung.** Robux ke mata uang lalu ke telur tetap M1.
- **Menaikkan skor karena pengguna berharap tinggi.** Tawarkan cerita jujur yang bisa dibagikan sebagai gantinya.
