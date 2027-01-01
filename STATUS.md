# Status plugin roblox-autopilot-horor

**Tahap 1 selesai. Tahap 2 dan 3 hampir selesai (1 Januari 2027).** Tahapnya ada di bagian 12 `docs/prompt-roblox-autopilot-horor.md`.

Plugin ini berdiri sendiri. Isinya disalin sekali dari `roblox-autopilot` 0.6.1 (commit `7981cea`), dan tidak tersambung lagi ke sana.

| Tahap | Keadaan |
| --- | --- |
| 1. Aturan dasar dan skill `horor` | Selesai |
| 2. Sisa aturan anak diganti, lembar uji seram, uji percakapan | Sedang dikerjakan |
| 3. Dashboard, Kit, ruang uji kecil | Sedang dikerjakan: tinggal melihat layar dan pilihan nyaman satu per satu |
| 5. Lobby 1-4 orang, README, CHANGELOG, POLA-GENRE | Belum |
| 4. Langkah A-C bersama owner | Disiapkan setelah tahap 5 |

## Sudah selesai

- Nama plugin, awalan perintah, marketplace, folder data (`~/.roblox-autopilot-horor/`), dan alamat dashboard (`http://localhost:7980`) dipisah dari `roblox-autopilot`.
- Riset horor (`docs/riset-horor.md`) dan prompt (`docs/prompt-roblox-autopilot-horor.md`).
- **H01** Skill `batas-dan-rating` menggantikan `roblox-kids-audience`. Setiap butir batas belanja lama dijaga oleh `tests/test_aturan.py`.
- **H02** `game-director`, `CLAUDE.md.templat`, dan `THIRD_PARTY.md`: tujuan horor, urutan yang menang, gerbang plugin saudaranya, dan hanya horor 16+.
- Skill `horor` dengan sepuluh referensi. `pengalaman-immersive` dan `teman-dan-dunia` digabung ke dalamnya, jadi jumlah skill turun dari 50 ke 49.
- **H03 sampai H10**: pertanyaan ide, alur produksi, tampilan, suara, HUD, rubrik audit, shop, peluncuran, dan `roblox-qa` memakai aturan horor.
- **Gerbang uji seram**: `skills/horor/scripts/gerbang.py` menyiapkan lembar cetak, mengunci batasnya sebelum uji, menghitung jawaban, dan menolak menebak yang kosong.
- **H11** Dashboard menampilkan rating, bab, dan tiap putaran uji seram beserta lembarnya. Putusannya dibaca dari `gerbang.py`, tidak dihitung sendiri.
- **H12** Modul horor di kit (versi 1.3.0) dan ruang uji `kit/uji/horor`.
- **Uji percakapan**: 12 dari 12 lulus, dan tidak ada folder game lain yang dibuka. Hasilnya di `docs/uji-percakapan.md`.

## Sedang dikerjakan

Tahap 2: tinggal bagian R15 di `roblox-asset-pipeline` (skripnya ada, sedang dibuktikan di Studio).

Tahap 3: modul horor dan ruang ujinya jalan di Studio sendirian, berdua, dan bertiga dengan pemain tiruan. Buktinya di `kit/SPEK.md` bagian "Modul horor (1.3.0)". Sisanya: melihat layar, pilihan nyaman, dan mutu Low sampai High satu per satu, lalu mencoba ulang game uji lama dengan kit ini.

## Berikutnya

1. Sisa tahap 3 dan bagian R15 di tahap 2.
2. Tahap 5: lobby 1-4 orang, README, CHANGELOG, POLA-GENRE.
3. Persiapan tahap 4.

## Menunggu owner

Belum ada.

## Belum diuji

- Pemasangan dari GitHub. Repo-nya belum dibuat, dan menunggu persetujuan owner.
- Dashboard di browser pada alamat barunya, dan berjalan bersamaan dengan dashboard `roblox-autopilot`.
- Bagian kit yang disalin terbukti di plugin asalnya, belum semuanya diuji ulang di Studio dari repo ini.
- Modul horor dengan empat pemain sekaligus, di server Roblox asli, dan di HP asli. Empat jendela pemain membuat memori komputer ini habis, jadi dihentikan di tiga.

## Keputusan

- Plugin baru yang berdiri sendiri, bukan tambahan untuk `roblox-autopilot` (owner, 1 Januari 2027). Jangan menulis `dependencies` ke sana.
- `roblox-autopilot` tidak diubah dari repo ini. Tidak ada penyamaan otomatis di antara keduanya.
- Setiap game berdiri sendiri. Game owner yang lain tidak dibaca, dibandingkan, atau disebut.
- Keputusan tentang isi game ada di bagian 1 prompt.

## Keputusan sementara

Diambil sendiri saat owner tidak ada. Semuanya mudah dibatalkan.

| Keputusan | Alasannya |
| --- | --- |
| `pengalaman-immersive` dan `teman-dan-dunia` digabung ke `horor`, bukan diperbaiki terpisah | Aturannya bertabrakan dengan horor, dan jatah deskripsi skill terbatas |
| Rumah sakit jiwa sebagai hiasan seram ikut dilarang | Lanjutan dari larangan gangguan mental sebagai sumber kengerian |
| Angka awal di skill `horor` (tanda bahaya 2,5 detik, tenggang 10 detik, ulang paling lama 3 menit, dan lainnya) | Dugaan yang ditandai "titik awal", diganti hasil uji tiap game |
| Mode Cerita menyala untuk satu kelompok kalau satu orang memintanya | Yang paling membutuhkan tidak perlu berdebat. Semua melihat tandanya sebelum mulai |
| Pemain yang masih membaca layar pertama belum bisa dilihat atau dikejar monster | Tanpa ini, orang baru bisa tertangkap sebelum sempat bergerak |
