# Status plugin roblox-autopilot-horor

**Tahap 1, 2, dan 3 selesai (1 Januari 2027). Berikutnya tahap 5.** Tahapnya ada di bagian 12 `docs/prompt-roblox-autopilot-horor.md`.

Plugin ini berdiri sendiri. Isinya disalin sekali dari `roblox-autopilot` 0.6.1 (commit `7981cea`), dan tidak tersambung lagi ke sana.

| Tahap | Keadaan |
| --- | --- |
| 1. Aturan dasar dan skill `horor` | Selesai |
| 2. Sisa aturan anak diganti, lembar uji seram, uji percakapan | Selesai |
| 3. Dashboard, Kit, ruang uji kecil | Selesai |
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
- **Ruang uji** jalan di Studio sendirian, berdua, dan bertiga dengan pemain tiruan. Buktinya di `kit/SPEK.md` bagian "Modul horor (1.3.0)".
- **Gerakan R15 dari Blender** terbukti sama di Studio sampai 0,0005 stud. Caranya di `roblox-asset-pipeline`.
- **H13** Lobby untuk kelompok 1-4 orang, pindah ke server cerita, kembali setelah putus, dan layar akhir bab (kit 1.4.0). Dicoba dengan dua dan tiga pemain tiruan, di HP kecil, PC, dan Xbox tiruan. Panduannya `kit/LOBBY.md`, buktinya `kit/SPEK.md` bagian 8.
- **Uji percakapan**: 12 dari 12 lulus, dan tidak ada folder game lain yang dibuka. Hasilnya di `docs/uji-percakapan.md`.

## Sedang dikerjakan

Tahap 5: README, CHANGELOG, dan POLA-GENRE.

## Berikutnya

1. Periksa daftar "Selesai jika" di prompt.
2. Persiapan tahap 4.

## Menunggu owner

Belum ada.

## Belum diuji

- Pemasangan dari GitHub. Repo-nya belum dibuat, dan menunggu persetujuan owner.
- Dashboard di browser pada alamat barunya, dan berjalan bersamaan dengan dashboard `roblox-autopilot`.
- Bagian kit yang disalin: data, pembelian, koin, HUD, dan anti-cheat sudah diulang dari repo ini. Owner Panel, kartu hadiah, dan dua pemain belum.
- Mengunggah gerakan R15 ke Roblox, karena butuh akun owner.
- **Lobby di server Roblox asli:** pindah ke server cerita dan kembali, undangan, party, dua server lobby, "Rejoin", dan pembaruan saat orang bermain. Di Studio, pindah server dan daftar teman dimainkan oleh ruang uji. Butuh dua place yang diunggah dan akun kedua.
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
| "Find Group" tanpa hasil membuka kelompoknya sendiri, dan layarnya mengatakan itu | Kalau tidak, dua orang yang sama-sama mencari tidak pernah bertemu |
| Pemain yang masih membaca layar pertama belum bisa dilihat atau dikejar monster | Tanpa ini, orang baru bisa tertangkap sebelum sempat bergerak |
