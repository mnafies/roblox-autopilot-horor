# Cara membangun plugin ini

Untuk sesi yang melanjutkan pembuatan plugin. Tidak dibaca saat plugin dipakai.

- Rancangannya di [prompt](prompt-roblox-autopilot-horor.md), sumbernya di [riset](riset-horor.md), dan kemajuannya di [STATUS.md](../STATUS.md).
- Kalau isi salinan bertentangan dengan prompt, prompt yang menang. Ganti isinya, jangan biarkan dua aturan hidup bersamaan.
- `roblox-autopilot` tidak diubah dan tidak dipakai.
- Plugin untuk genre lain dibuat menurut [POLA-GENRE.md](POLA-GENRE.md), bukan ditambahkan ke sini.

## Aturan isi

- Setiap SKILL.md pendek dan hanya berisi yang selalu dibutuhkan. Rincian ditaruh di berkas referensi. Cek beban tokennya dengan `claude plugin details`.
- Setiap aturan hanya ada di satu tempat. Skill lain menautkannya.
- Deskripsi skill pendek, dengan kata kunci di depan, karena jatah daftar skill terbatas. Cek dengan `/doctor`.
- Menu `/` hanya menampilkan sepuluh perintah. Skill pendukung memakai `user-invocable: false`.

## Bahan dari luar

- Baca seluruh isi dan skripnya, cek lisensinya, kunci ke satu commit, dan catat di `THIRD_PARTY.md`.
- Tolak yang menjalankan shell tanpa alasan, meminta kredensial, mengirim data, atau berlisensi tidak jelas.

## GitHub

- Repo privat `mnafies/roblox-autopilot-horor` dibuat setelah owner setuju. Jangan mengubahnya menjadi publik.
- Sebelum setiap push: `python tests/cek_isi.py --riwayat`, `python -m unittest discover tests`, dan `claude plugin validate --strict .`.
- Lokasi folder pengguna tidak ditulis mati di plugin.
- Jangan memakai Git LFS di repo plugin, dan jaga berkasnya tetap kecil.
