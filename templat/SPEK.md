# Templat folder game

Isinya di `isi/`, dan `siapkan.py` menyalinnya. Berkas berakhiran `.templat` (`.gitattributes`, `.gitignore`, `CLAUDE.md`, `settings.json`) kehilangan akhiran itu saat disalin. Tanpa akhiran, aturannya ikut berlaku di repo plugin ini.

- `siapkan.py <folder>`: folder kosong diisi lengkap, menjadi repo Git `main` dengan LFS, di-commit, lalu didaftarkan ke dashboard.
- `siapkan.py <folder> --hanya-dokumen`: untuk `rombak`. Hanya menambah `docs/studio/` dan `peluncuran/` yang belum ada, tanpa menyentuh Git.

Tesnya `tests/test_templat.py`.

`uji-seram/` bukan bagian folder game baru. Isinya lembar gerbang uji seram, yang diisi dan dihitung oleh `skills/horor/scripts/gerbang.py`. Tesnya `tests/test_gerbang.py`.

Dipakai `ide` untuk menyiapkan folder game baru. Aturan persiapannya ada di `skills/game-director/references/persiapan.md`.

| Isi | Syarat |
| --- | --- |
| `src/server/Server`, `src/shared/Shared`, `src/client/Client`, `src/first/First` | Disinkronkan dengan Studio Script Sync ke folder `Server` di `ServerScriptService`, `Shared` dan `Client` di `ReplicatedStorage`, dan `First` di `ReplicatedFirst`, satu per satu. Dikerjakan `kit/sambungkan.py`, langkahnya di `persiapan.md` milik `game-director`. `Nama.luau` ModuleScript, `Nama.server.luau` Script server, `Nama.client.luau` Script dengan RunContext Client |
| `docs/studio/` | Semua dokumen di `berkas-proyek.md`, dengan susunan tetap supaya bisa dibaca dashboard, termasuk `pilihan/`, `bukti/`, dan `fitur/` |
| `art-source/` | `ASSETS.md`, `theme/theme.json`, `export/`, dan `.gitattributes` Git LFS untuk blend, fbx, glb, obj, png, jpg, wav, flac, mp3, mp4, dan berkas sumber ArtCraft |
| `peluncuran/PASANG.md` | Daftar centang setelan LIVE dari `dev-ke-live.md` |
| `.claude/settings.json` | Daftar izin untuk MCP, perintah aman, dan membaca folder plugin (`Read(~/.claude/plugins/cache/roblox-autopilot-horor/**)`), supaya `buat` tidak berhenti meminta izin. Versi uji hanya lewat `terbitkan.py` ke DEV yang privat. Merilis ke umum, hapus, dan uang tetap bertanya. Tidak memakai mode tanpa izin |
| `.gitignore` | Cadangan, `.env`, kunci, dan `__pycache__/` |
| `CLAUDE.md` | Lihat di bawah |

## CLAUDE.md game

- Bahasa: Indonesia ke owner, Inggris dan Indonesia untuk pemain, dipilih di awal.
- Produksi mengikuti skill `game-director`, dan pekerjaannya dibagi ke subagent. Subagent ikut membaca CLAUDE.md, jadi di sana tertulis bahwa skill itu hanya untuk sesi utama. Superpowers hanya dipakai di langkah A dan langkah Tanya milik `rombak`, karena superpowers memuat aturannya sendiri di setiap sesi.
- Urutan yang menang: `batas-dan-rating`, dokumentasi resmi Roblox, aturan plugin, lalu skill pihak ketiga. Bawa daftar perbedaan dari `THIRD_PARTY.md`.
- Sumber kebenaran: kode di `src/`, map dan susunan UI di place, seni dan audio yang bisa diedit di `art-source/`.
- Kode diedit di disk, bukan dengan `multi_edit`. Setelah `git pull` atau pindah branch dengan Studio tertutup, pilih **Disk version**. Kalau ada skrip yang diedit di Studio sejak commit terakhir, tinjau dulu perbedaannya.
- Skrip yang disinkronkan tidak diberi attribute, tag, atau anak selain skrip, karena tidak tersimpan ke disk.
- Studio MCP hanya untuk game DEV. Cocokkan placeId dengan STATUS.md.
