---
name: cadangan
description: Cadangan lengkap, titik kembali, dan mengembalikan proyek game ("kembalikan ke sebelum rombak").
user-invocable: false
---

# Cadangan dan titik kembali

Version History milik Roblox hanya menyimpan place. Kode, file Blender dan ArtCraft, dokumen, serta setelan di komputer harus dicadangkan sendiri.

| Yang dicadangkan | Caranya |
| --- | --- |
| Folder proyek | Salinan utuh, termasuk `.git`, berkas yang belum di-commit, dan berkas yang diabaikan Git. Yang dilewati hanya cache dan paket yang bisa diunduh lagi |
| Karya di luar folder proyek | Berkas sumber di folder agent ArtCraft dan lokasi lain yang dipakai game ini. Tanyakan kalau letaknya tidak jelas |
| Place | Salinan `.rbxl` dari Studio, ditambah satu versi bernama di Version History |
| Setelan Roblox | Catatan ID, nama, dan harga pass dan produk, badge, izin, Experience Configs, serta teks dan gambar halaman game |
| Data pemain | Tidak disalin ke komputer. Pakai versi bawaan Data Store, yang hanya disimpan 30 hari setelah tertimpa, dan jangan menghapus data lama |

- **Kapan:** cadangan lengkap sebelum `rombak` mengubah apa pun dan sebelum `rilis`. Titik kembali yang ringan, yaitu tag Git dan salinan `.rbxl`, di akhir tiap tahap dan sebelum satu putaran `revisi`.
- **Di mana:** `<folder pengguna>\RobloxBackup\<nama game>\<tanggal dan jam>\`, di luar folder proyek dan tidak menimpa cadangan lama. Lokasinya bisa owner ganti. Karena masih di komputer yang sama, tawarkan salinan kedua ke disk luar atau penyimpanan pribadi owner.
- **Buktikan bisa dipakai.** Cocokkan jumlah berkas dan checksum dengan aslinya, cek `.git` dengan `git fsck`, dan buka salinan `.rbxl` di Studio. Berkas Git LFS harus berisi file aslinya, bukan hanya penunjuk. Cadangan yang gagal dicek dianggap tidak ada.
- Cek ruang disk dulu. Kalau tidak cukup, berhenti dan beri tahu owner. Jangan pernah menghapus cadangan tanpa persetujuan owner.
- Cadangan bisa berisi berkas rahasia, jadi tidak pernah masuk Git, dikirim ke internet, atau isinya ditampilkan di dashboard.
- **Mengembalikan:** owner cukup bilang "kembalikan ke sebelum rombak". Tunjukkan apa yang akan berubah, simpan keadaan sekarang sebagai cadangan baru, lalu kembalikan ke folder baru. Folder lama baru diganti setelah owner memeriksa dan setuju. Untuk place, pandu owner memakai Version History atau `.rbxl`.
- Dashboard menampilkan daftar cadangan: tanggal, isi, ukuran, lokasi, dan apakah sudah terbukti bisa dibuka.

## Skrip

`${CLAUDE_PLUGIN_ROOT}/skills/cadangan/scripts/cadangan.py` membuat, membuktikan, dan mengembalikan cadangan. Skrip ini tidak punya perintah hapus.

```text
python cadangan.py buat <folder proyek> --nama "<nama game>" --alasan "sebelum rombak" [--rbxl salinan.rbxl] [--setelan setelan-roblox.md] [--tambahan <folder agent ArtCraft>] [--lokasi <folder>]
python cadangan.py cek <folder cadangan>
python cadangan.py rbxl-terbuka <folder cadangan>
python cadangan.py daftar [--nama "<nama game>"]
python cadangan.py pulihkan <folder cadangan> <folder baru>
```

- `buat` mengecek ruang disk, menyalin, lalu langsung mencocokkan jumlah berkas, checksum, `git fsck`, dan isi Git LFS. Kode keluar 0 berarti lulus.
- Salinan `.rbxl` baru terbukti setelah kamu membukanya di Studio. Setelah itu jalankan `rbxl-terbuka`. Sampai saat itu statusnya "belum terbukti", dan `rombak` belum boleh mengubah apa pun.
- `pulihkan` selalu ke folder baru, dan menolak folder yang sudah berisi.
- Lokasi bawaannya diambil dari `folder_cadangan` di `~/.roblox-autopilot-horor/setelan.json`, atau `RobloxBackup` di folder pengguna.
- Titik kembali yang ringan cukup tag Git, misalnya `titik/tahap-2-2027-01-15`, dan satu salinan `.rbxl` di folder cadangan.
