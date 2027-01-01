# Bahan pihak ketiga

Skill adalah perintah yang diikuti agent, jadi setiap bahan dari luar dibaca seluruhnya, dikunci ke satu commit, dan dicatat di sini.

**Urutan yang menang kalau bertentangan:** `batas-dan-rating`, lalu dokumentasi resmi Roblox, lalu aturan plugin, lalu skill pihak ketiga.

## 1. Skill `roblox-*` dari EL4CTEO/roblox-skills

- Sumber: https://github.com/EL4CTEO/roblox-skills, versi 1.2.0, commit `1cf65e4ca987b65ba2705f8ce6901aa66fc44d42`
- Lisensi: MIT, `LICENSES/roblox-skills-MIT.txt`
- 22 skill: `roblox-analytics-liveops`, `roblox-architecture`, `roblox-audio`, `roblox-characters-animation`, `roblox-code-review`, `roblox-data-stores`, `roblox-game-systems`, `roblox-input`, `roblox-luau`, `roblox-monetization`, `roblox-networking`, `roblox-npc-ai`, `roblox-performance`, `roblox-physics`, `roblox-security`, `roblox-studio-mcp`, `roblox-teleport-matchmaking`, `roblox-testing`, `roblox-text-chat`, `roblox-tooling`, `roblox-ui`, `roblox-world-building`
- Tidak disalin: `roblox-open-cloud`. Penggantinya skill Studio `rbx-open-cloud-usage`.
- Milik plugin sendiri, bukan dari paket itu: `roblox-asset-pipeline`.

### Yang diubah dari aslinya

Semua skill: deskripsi dipendekkan, `user-invocable: false` ditambahkan, dan rujukan ke `roblox-open-cloud` diganti.

| Skill | Perubahan |
| --- | --- |
| `roblox-monetization` | Tawaran bangkit setelah mati dan boost saat macet, item acak berbayar, dan tawaran setelah kalah dihapus. Iklan tidak dipakai di rilis pertama |
| `roblox-game-systems` | Hadiah harian tidak pernah kembali ke awal karena absen. `round-system.md` dihapus, karena horor cerita tidak memakai ronde |
| `roblox-game-systems`, `roblox-teleport-matchmaking` | Menunggu pemain dan mengulang teleport diberi batas waktu. Alur bagi pemain menunjuk ke `alur-bermain.md` milik `game-director` |
| `roblox-analytics-liveops` | Tekanan streak dan pergantian toko harian dihapus |
| `roblox-text-chat` | Tanpa tautan luar, batas Quick Words diperbarui, pengumuman bebas disaring, daftar admin contoh dikosongkan |
| `roblox-security` | Contoh ban otomatis diganti dengan ban yang hanya dipanggil dari Owner Panel |
| `roblox-tooling`, `roblox-architecture` | Script Sync menjadi bawaan. Rojo hanya untuk proyek yang sudah memakainya, versi 7.8.1 |
| `roblox-studio-mcp` | Edit di berkas, simpan place tiap tugas, tidak pernah publish, nama alat skill terbaru, alat generator tidak menggantikan alat pemilik |
| `roblox-characters-animation` | Game baru dikunci ke R15, dengan sendi `AnimationConstraint` |
| `roblox-audio` | Audio API menjadi bawaan |
| `roblox-ui`, `roblox-input` | Ukuran sentuh menunjuk ke `standar-hud`, label tombol memakai `Ui.key` dari Kit dasar, getaran memakai `HapticEffect` |
| `roblox-performance`, `roblox-world-building` | Target menunjuk ke `performa-game`, pencahayaan memakai `Realistic` |

### Perbedaan yang diketahui dengan dokumentasi Roblox

Dicek 30 Desember 2026. Dokumentasi Roblox yang menang. Semua baris ini sudah diperbaiki di salinan plugin, dan tetap dicatat supaya tidak kembali saat paketnya diperbarui.

| Skill | Aslinya menulis | Dokumentasi atau rilis terbaru |
| --- | --- | --- |
| `roblox-text-chat` | Tampilkan tautan dari `AllowedExternalLinkReferences` | Kolom lama, selalu kosong. Jangan tampilkan tautan luar |
| `roblox-text-chat` | Quick Words: 3 kategori, 3-10 frasa | 4 kategori, 3-12 frasa, di bawah 25 karakter |
| `roblox-tooling` | Rojo 7.7.1 | 7.8.1. `rojo upload` butuh izin kunci API yang berbeda sejak 7.8.0 |
| `roblox-tooling` | Kode client di `StarterPlayerScripts` | Plugin ini memakai `ReplicatedStorage/Client` |

## 2. Skrip pemeriksa Blender dari EL4CTEO/blender-skills

- Sumber: https://github.com/EL4CTEO/blender-skills, commit `b41afe28b202d88502666979493aaf093e3fccef`, skill `blender-asset-qa`
- Lisensi: MIT, `LICENSES/blender-skills-MIT.txt`
- Yang disalin tanpa diubah: `qa_check.py`, `review_shots.py`, dan `_bpyx.py`, ke `skills/roblox-asset-pipeline/scripts/`
- Skrip ini tidak memakai jaringan dan tidak menjalankan shell. Di plugin ini dijalankan lewat MCP Blender, bukan baris perintah.

## 3. Mesin dan model suara

Tidak ikut di repo ini. `suara/suara.py pasang` mengunduhnya ke komputer owner setelah ia setuju, dari versi yang dikunci, lalu mencocokkan SHA-256-nya. Yang tidak cocok dibuang. Periksa lisensi per komponen dan hak acuan secara terpisah. Label Apache-2.0 model sumber bukan bukti izin suara atau hak distribusi hasil. Diperiksa 1 Januari 2027.

| Bagian | Sumber | Dipakai untuk |
| --- | --- | --- |
| audio.cpp 0.9.9 | https://github.com/0xShug0/audio.cpp | Mesinnya, lewat Vulkan |
| VoxCPM2 | https://huggingface.co/openbmb/VoxCPM2 | Ucapan tokoh |
| MOSS-SoundEffect v2 | https://huggingface.co/OpenMOSS-Team/MOSS-SoundEffect-v2.0 | Efek suara |
| MossFormer2 SE 48K | https://huggingface.co/alibabasglab/MossFormer2_SE_48K | Membuang desis |
| Qwen3-ASR 0.6B | https://huggingface.co/Qwen/Qwen3-ASR-0.6B | Mencocokkan kata |

Modelnya diambil dalam bentuk GGUF dari `audio-cpp/audio.cpp-gguf`, revisi `0dc9c9307387635eb7731ae879671026c6994824`.

Tidak dipakai: OmniVoice, Fish Audio, dan Higgs Audio (lisensinya membatasi komersial), serta Stable Audio 3 (wajib mendaftar untuk komersial).

## 4. Hasil tinjauan skill dari internet

Sembilan kandidat dari skills.sh dibaca isi dan skripnya. Tidak ada yang meminta kredensial, mengirim data, atau memakai jaringan. Halaman skills.sh menunjukkan lulus audit Gen, Socket, dan Snyk untuk semuanya, tetapi belum dipastikan versi yang diaudit sama dengan commit di bawah.

| Kandidat | Commit dan lisensi | Keputusan |
| --- | --- | --- |
| `blender-asset-qa` (el4cteo/blender-skills) | `b41afe28b202d88502666979493aaf093e3fccef`, MIT | **Skripnya dipakai**, lihat bagian 2 |
| `game-feel` (gamedev-skills/awesome-gamedev-agent-skills) | `87a50afff22be42be0deb8f60c85fac1189794e4`, Apache-2.0 | **Idenya disesuaikan** ke `standar-visual`: guncangan, henti sekejap, pantulan |
| `level-design` (gamedev-skills/awesome-gamedev-agent-skills) | `87a50afff22be42be0deb8f60c85fac1189794e4`, Apache-2.0 | **Idenya disesuaikan** ke `standar-visual`: jarak lompat, peta ruang, tempo |
| `roblox-game-design` (tabooharmony/roblox-brain) | `4d85e61a00be7f55a2741f691aeccd1b4bf5ca2b`, MIT. Sudah dihapus dari versi terbaru repo pada 29 November 2026 | **Idenya disesuaikan** ke `psikologi-pemain`: tutorial dan menit pertama. Saran kasino, FOMO, dan popup beli tidak diambil |
| `better-colors` dan `better-typography` (jakubkrehel/skills) | `46f3c57bdbdf8667df2722cd2ae8a2ea6fde9df6`, MIT | **Idenya disesuaikan** ke `standar-hud`: warna, kontras, dan huruf |
| `frontend-design` (anthropics/skills) | `719bc4d770751e89b8937629f83a2f87bcdef070`, Apache-2.0 | **Ditolak.** Khusus web |
| `blender-modeling` (roble3/cc-blender-skill) | `a2634b588e80265e796aa53f8ab178d75105c2af`, MIT | **Ditolak.** Melewati batas segitiga, ada contoh yang gagal, dan meminta izin shell umum |
| `build-game-audio-feedback` (mengto/skills) | `e822e1e038c94172ed35ecf986c81249795bb7a8`, MIT | **Ditolak.** Isinya sudah tercakup `selera-audio` |

Yang "disesuaikan" ditulis ulang untuk Roblox dengan kata sendiri, bukan disalin.

## 5. Pustaka tampilan dashboard

Dibundel di `dashboard/web/`, supaya jalan tanpa internet. Versi dan cara membuat ulang ada di `dashboard/pustaka/README.md`.

| Pustaka | Versi | Lisensi |
| --- | --- | --- |
| three.js, dengan fflate di dalamnya | 0.188.0 | MIT, `LICENSES/three-MIT.txt` |
| marked | 18.4.5 | MIT, `LICENSES/marked-MIT.txt` |
| DOMPurify | 3.5.2 | Apache-2.0 atau MPL-2.0, `LICENSES/dompurify-Apache-2.0-MPL-2.0.txt` |
| Atkinson Hyperlegible Next | dari @fontsource-variable 6.0.1 | OFL-1.1, `LICENSES/atkinson-hyperlegible-next-OFL-1.1.txt` |

## 6. ProfileStore di Kit dasar

- Sumber: https://github.com/MadStudioRoblox/ProfileStore, commit `45c9847cbcf1fc260369c50eb335aba7c35aecdd`
- Lisensi: Apache-2.0, `LICENSES/ProfileStore-Apache-2.0.txt`
- Disalin tanpa diubah ke `kit/src/server/Server/Kit/ThirdParty/ProfileStore.luau`. Ikut tersalin ke setiap game yang memasang kit.

## Memperbarui

Baca perbedaan antara commit yang tercatat dan commit baru sebelum menyalin. Perlakukan seperti perubahan kode: terapkan lagi semua perubahan di tabel atas, lalu jalankan `python tests/cek_isi.py`.
