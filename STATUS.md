# Status plugin roblox-autopilot-horor

> Versi pengembangan 0.8.0 mengubah dashboard menjadi [Autopilot Studio](docs/PUSAT.md). Pratinjau menggunakan proyek simulasi terpisah. Pengujian viewport belum membuktikan akses dari HP fisik.

> Versi pengembangan 0.7.0 menambahkan [Codex lokal dan perpindahan sesi](docs/LINTAS.md). Pengujian dua host memakai peristiwa sintetis.

> Versi pengembangan 0.6.0 menambahkan [pengukuran dan pengaturan produksi](docs/EFISIENSI.md). Uji hook memakai data sintetis. Belum ada bukti penghematan tagihan atau kuota Claude langsung.

> Cabang 0.5.0 mengubah kebijakan satu nada dan satu bahasa pada keputusan historis di bawah. Lihat [hasil baru](docs/SINEMA.md). Bukti Studio lama tidak berlaku otomatis untuk kit 1.6.0.


**Tahap 1, 2, 3, dan 5 selesai (1 Januari 2027). Tinggal tahap 4, yang membutuhkan owner: ikuti [docs/TAHAP-4.md](docs/TAHAP-4.md).** Tahapnya ada di bagian 12 `docs/prompt-roblox-autopilot-horor.md`.

Plugin ini berdiri sendiri. Isinya disalin sekali dari `roblox-autopilot` 0.6.1 (commit `7981cea`), dan tidak tersambung lagi ke sana.

| Tahap | Keadaan |
| --- | --- |
| 1. Aturan dasar dan skill `horor` | Selesai |
| 2. Sisa aturan anak diganti, lembar uji seram, uji percakapan | Selesai |
| 3. Dashboard, Kit, ruang uji kecil | Selesai |
| 5. Lobby 1-4 orang, README, CHANGELOG, POLA-GENRE | Selesai |
| 4. Langkah A-C bersama owner | Siap dijalankan, menunggu owner |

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
- **Uji percakapan**: 12 dari 12 lulus, dan tidak ada folder game lain yang dibuka. Empat diulang dengan versi akhir. `cek` dan `ide` juga sudah dijalankan dengan sebelas alat yang asli. Hasilnya di `docs/uji-percakapan.md`.
- **Dashboard di browser**: 52 dari 52 pemeriksaan lulus di `localhost:7980`, sambil dashboard `roblox-autopilot` menyala di 7979.
- **Pemasangan** lewat `marketplace add` dan `install` dengan `--scope local` berhasil dari salinan repo ini di komputer. Dari repo GitHub privat dengan `--scope user` juga berhasil.
- README, CHANGELOG, dan `docs/POLA-GENRE.md`.
- **Script Sync tanpa owner** (`kit/sambungkan.py`, permintaan owner). Dicoba di Studio dengan place kosong: kit lengkap 116 berkas tersambung dalam 74 detik dan semua berkas tetap sama. Dijalankan ulang selesai dalam 4 detik tanpa mengklik, dan placeId yang salah ditolak. Kalau kode berubah saat Studio tertutup, `--pakai-disk` menyalin versi Studio lalu menyambungkan ulang (48 detik, disk tetap sama).
- **Dari nol sampai versi uji di HP** (`kit/terbitkan.py`, permintaan owner). Dari Studio tertutup: experience privat dibuat dan diberi nama (52 detik), kit tersambung (123 detik), dan versi baru terbit (144 detik), tanpa klik owner. Nomor versi dan `PRIVATE` dibaca dari Roblox. ID DEV yang sama dengan LIVE, game yang tidak terbuka, dan kode yang belum sama dengan `src/` ditolak.

- **Dua bahasa dan suara tokoh** (kit 1.5.0, permintaan owner). Pemain memilih Inggris atau Indonesia di awal, untuk teks dan suara. Dicoba di Studio, di PC dan HP kecil tiruan. Buktinya `kit/SPEK.md` bagian 9.

- **Alat suara sendiri** (`suara/suara.py`, permintaan owner). MCP bawaan plugin untuk ucapan dua bahasa dan efek suara, gratis dan tanpa internet. Dicoba di GTX 1060 6 GB lewat jalur MCP: suara baru, suara tiruan dari Indonesia ke Inggris, dan pintu berkarat. Kata-katanya cocok menurut pengenal suara. Owner sudah mendengar dan menyetujui suara ibu, pria yang lemas dalam dua bahasa, dan pintu berkarat (1 Januari 2027).

- **Tim agent** (permintaan owner, 0.4.0). Di semua perintah yang membuat atau menguji sesuatu, sesi utama menjadi director, dan tiap tugas dikerjakan serta diperiksa subagent yang berbeda. Aturannya di `skills/game-director/references/tim-agent.md`. Dicoba di Claude Code sungguhan lewat `revisi`: satu tugas biasa, dua tugas bersamaan, dan tugas terputus yang harus diperbaiki di putaran kedua. Hasilnya di `docs/uji-percakapan.md`.

## "Selesai jika"

Diperiksa 1 Januari 2027, menurut daftar di akhir prompt.

| Butir | Keadaan | Buktinya |
| --- | --- | --- |
| Bekerja di folder uji tanpa `roblox-autopilot` | Ya | Uji percakapan, dan pemasangan lokal |
| Tidak ada rujukan ke milik `roblox-autopilot` | Ya | `tests/cek_isi.py`. Yang tersisa hanya saran memakainya untuk game anak, dan gerbang yang memintanya dimatikan |
| Folder `../roblox-autopilot` tidak berubah | Ya | Tidak ada panggilan alat ke folder itu di seluruh catatan sesi pembangunan |
| Batas belanja berlaku di 16+ dan 18+ | Ya | Kasus 5, 6, dan 12, serta `tests/test_aturan.py` |
| Tidak ada sisa aturan anak | Ya | Pencarian kata di seluruh repo. Yang tersisa hanya larangan membukanya ke anak |
| Uji percakapan lulus dan disimpan | Ya | `docs/uji-percakapan.md` |
| Tidak ada folder game lain dibuka | Ya | Catatan pembacaan di berkas yang sama |
| Produksi berhenti di gerbang uji seram | Ya | Kasus 8 dan 9, serta `tests/test_gerbang.py` |
| Ruang uji tamat sendirian dan bersama, monster jujur, tidak mati beruntun | Ya, di Studio | `kit/SPEK.md`. Di server asli belum |
| Lembar uji seram bisa dipakai tanpa penjelasan | Menunggu owner | Owner yang menilai. Contohnya dibuka dari dashboard, halaman Kualitas |
| Yang belum diuji ditulis jujur | Ya | Bagian "Belum diuji" di bawah |
| Panduan pasang tinggal disalin | Ya | README. Repo privat dibuat dan dipasang dari GitHub, 1 Januari 2027 |

## Sedang dikerjakan

Tidak ada. Menunggu owner.

## Menunggu owner

1. **Tahap 4.** Ikuti [docs/TAHAP-4.md](docs/TAHAP-4.md). Folder dan izinnya sudah siap di `../roblox-autopilot-horor-uji/tahap-4`.

## Setelah Tahap 4

1. Perbaiki cara kerja plugin dari catatan owner. Isi idenya tidak masuk ke plugin.
2. Naikkan versi di `plugin.json` setiap mengirim perubahan yang perlu sampai ke pemasangan, karena `plugin update` membandingkan versinya. Sebelum mengirim, jalankan `python tests/cek_isi.py --riwayat`.

## Belum diuji

- **Tim agent:** memakai Studio, Blender, dan alat suara yang asli lewat subagent, perintah selain `revisi`, `roblox-qa` yang dipanggil dengan lembar tugas, tugas yang gagal lalu dikembalikan, perbaikan lewat agent yang sama (`SendMessage`), dan tahap panjang sampai kuota habis.
- **Alat suara:** pengunduhan penuh 8,4 GB dari nol di komputer lain, kartu grafis selain GTX 1060, dan suaranya di dalam game.
- **Suara tokoh:** rekaman sungguhan yang diunggah, dan dua pemain dengan bahasa berbeda dalam satu kelompok.
- Langkah B dan C (gambar konsep sampai rancangan lengkap), dan gerbang uji seram dengan penguji sungguhan.
- Bagian kit yang disalin: data, pembelian, koin, HUD, dan anti-cheat sudah diulang dari repo ini. Owner Panel, kartu hadiah, dan dua pemain belum.
- Mengunggah gerakan R15 ke Roblox, karena butuh akun owner.
- **Lobby di server Roblox asli:** pindah ke server cerita dan kembali, undangan, party, dua server lobby, "Rejoin", dan pembaruan saat orang bermain. Di Studio, pindah server dan daftar teman dimainkan oleh ruang uji. Butuh dua place yang diunggah dan akun kedua.
- Modul horor dengan empat pemain sekaligus, di server Roblox asli, dan di HP asli. Empat jendela pemain membuat memori komputer ini habis, jadi dihentikan di tiga.

- **Data pemain saat dites di Studio:** butuh "Enable Studio Access to API Services", yang masih diklik owner. Di server Roblox tidak butuh.
- **`sambungkan.py` dan `terbitkan.py`:** membuka versi ujinya di HP sungguhan, pemilik grup, place kedua milik lobby, layar terkunci, monitor dimatikan, beberapa jendela Studio, tema gelap Studio, dan Windows berbahasa lain.

## Keputusan

- Semua perintah memakai pola subagent (owner, 1 Januari 2027). Aturannya ditulis sendiri, bukan memuat `superpowers:subagent-driven-development`, karena worktree-nya memutus Script Sync dan Studio hanya satu. Hanya director yang mengunggah, commit, dan berbicara dengan owner.
- Semua tokoh terdengar lemas dan ketakutan, tidak pernah ceria, dan yang berbahasa Indonesia terdengar seperti orang Indonesia (owner, 1 Januari 2027).
- Alat suaranya dibuat sendiri di atas audio.cpp, bukan memasang Mirli. Pemasang Mirli belum bertanda tangan, harus selalu menyala, dan belum punya model efek suaranya.
- Satu pilihan bahasa untuk teks dan suara sekaligus (owner, 1 Januari 2027). Suara Indonesia harus rekaman, karena suara otomatis Roblox belum mendukungnya.
- `sambungkan.py` tidak pernah mengklik pertanyaan "Instances in Studio don't match files on disk", dan tidak mengosongkan folder Studio setelah tombolnya ditekan. Saat dicoba, keduanya bisa menghapus kode di disk. Catatan sync di registry tidak dipakai sebagai bukti, karena Studio terlambat menulisnya.
- `terbitkan.py` hanya untuk DEV yang `PRIVATE` menurut Roblox, diperiksa sebelum dan sesudah mengirim. Studio membuka jendela "Manage audience" setelah publish pertama, dan yang boleh diklik di sana hanya **Done**. Izin MCP tidak diubah, karena Roblox menyerahkannya ke owner.
- Kode dibandingkan dari isinya, bukan panjangnya. Dulu `1` yang diganti `2` dianggap sama.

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
| `ide`, `cek`, dan `rombak` boleh memanggil sebelas alat tanpa bertanya, hanya untuk membaca | Dulu owner ditanya 14 kali sebelum pertanyaan pertama. Yang mengubah sesuatu tetap bertanya |
| Agent boleh menjalankan `gerbang.py`, `pasang.py`, dan `dari_figcraft.py` tanpa bertanya | Produksi berhenti menunggu izin kalau owner tidur. Menimpa perubahan di game (`--paksa`) tetap bertanya |
| Pemain yang masih membaca layar pertama belum bisa dilihat atau dikejar monster | Tanpa ini, orang baru bisa tertangkap sebelum sempat bergerak |
