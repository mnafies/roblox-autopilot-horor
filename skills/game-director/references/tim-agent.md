# Tim agent: director membagi, subagent mengerjakan

Berlaku di semua perintah. Sesi utama adalah **director**: menyusun tugas, membagi, memutuskan, mencatat, dan berbicara dengan owner. Membuat dan memeriksa dikerjakan subagent yang konteksnya baru, supaya pekerjaan panjang tidak saling tercampur dan pembuat tidak menilai dirinya sendiri.

| Agent | Tugasnya | Dipanggil |
| --- | --- | --- |
| `roblox-autopilot-horor:roblox-pembuat` | Mengerjakan satu lembar tugas dan mencobanya | Setiap tugas |
| `roblox-autopilot-horor:roblox-peninjau` | Mencocokkan hasil dengan lembar tugas | Setiap tugas yang tidak masuk QA, termasuk naskah dan rancangan yang belum ada di dalam game |
| `roblox-autopilot-horor:roblox-qa` | Menguji di Studio: bug, cheat, monster, data | Data, pembelian, remote, monster, titik simpan, teks yang sudah tampil di game, akhir tahap, dan `uji` |

Caranya sama dengan `superpowers:subagent-driven-development`, disesuaikan dengan Studio. Jangan memuat skill itu: worktree dan skrip bash-nya memutus Script Sync, dan hanya satu salinan kode yang tersambung ke Studio.

## Yang tetap dikerjakan director

- Berbicara dengan owner: pertanyaan langkah A, gambar konsep, persetujuan, dan laporan. Subagent tidak bisa bertanya ke owner.
- `status`, `cek`, `dashboard`, dan menjalankan `gerbang.py`, `terbitkan.py`, `sambungkan.py`, `cadangan.py`, dan pemasangan kit dengan `pasang.py`.
- **Mengunggah ke Roblox** hanya setelah izin owner untuk lingkup aset, tujuan, biaya dan sifat permanennya tercatat, lalu setelah asetnya lulus pemeriksaan, karena unggahan permanen. Caranya di `roblox-asset-pipeline`. Jadi aset baru menjadi dua tugas: membuatnya, lalu memasangnya di Studio dengan ID hasil unggahanmu.
- STATUS.md, BACKLOG.md, KEPUTUSAN.md, `art-source/ASSETS.md`, dan commit. Baris untuk ASSETS.md dan AUDIO.md disalin dari laporan pembuat.
- Perbaikan satu baris di dokumen. Kode, aset, dan isi game tidak, sekecil apa pun.

## Di tiap perintah

| Perintah | Satu tugas berarti | Setelah semuanya selesai |
| --- | --- | --- |
| `ide` langkah B | Satu jenis bahan untuk semua pilihan, misalnya semua logo. Terakhir, satu tugas menyusun `index.html` | Peninjau membandingkan semua pilihan dan mengulang pencocokan harapan |
| `ide` langkah C | Satu dokumen atau satu bagian galeri | Peninjau memeriksa apakah semua dokumen saling cocok |
| `buat` | Satu tugas BACKLOG.md | QA akhir tahap |
| `revisi` | Satu catatan owner, atau beberapa yang menyentuh bagian yang sama | QA satu putaran |
| `rombak` | Bedah: satu bidang (kode, map, UI, shop, data, aset) untuk satu `roblox-pembuat`, dengan "Boleh mengubah: hanya laporan". Sesudah itu seperti `buat` | Peninjau mencocokkan rapor dengan buktinya |
| `update`, `rilis` | Satu perubahan, atau satu jenis bahan toko | QA, lalu uji klik |
| `uji` | Satu bagian ujian untuk satu `roblox-qa`. Yang memakai Studio bergantian. Laporannya di `bukti/uji-<tanggal>/<bagian>/qa-1.md` | Director menggabungkan temuannya |

## Lembar tugas

Ditulis director di `docs/studio/tugas/<nomor>.md` sebelum memanggil siapa pun. Di `ide`, sebelum ada BACKLOG.md, nomornya `B01`, `C01`, dan seterusnya. Pembuat tidak melihat percakapanmu, jadi yang tidak tertulis di sini tidak ia ketahui.

```text
# T04: Layar toko

Tujuan: <satu kalimat, dan tempatnya di game>
Selesai jika: <tiap butir bisa dilihat atau diukur, dengan angka persisnya>
Folder plugin: <alamat lengkap. `<PLUGIN>` di semua panduan berarti folder ini>
Baca dulu: <dokumen dan nomor rancangan, bukan semuanya. Untuk kode gunakan bagian kit dari actions.kit menurut bagian Model>
Skill: <hanya yang dibutuhkan, dari tabel di SKILL.md>
Boleh mengubah: <berkas, folder, atau bagian place>
Alat: <Studio | Blender | FigCraft | ... | tidak ada>
Sudah diputuskan: <nama, modul, ID aset, dan keputusan dari tugas lain yang dipakai tugas ini>
Laporan: docs/studio/bukti/T04/laporan.md
```

Butir "Selesai jika" yang hanya berisi "bagus" atau "rapi" diperbaiki dulu. Tugas yang butuh lebih dari satu alat pemilik atau hasilnya lebih dari satu dipecah.

## Satu putaran tugas

1. **Tulis** lembar tugasnya.
2. **Panggil `roblox-pembuat`** dengan alamat lembar itu dan satu kalimat konteks. Jangan menempel isi dokumen, riwayat, atau laporan tugas lain. Simpan ID agent-nya.
3. **Baca jawabannya:**

   | Keadaan | Lakukan |
   | --- | --- |
   | SELESAI | Lanjut ke langkah 4 |
   | SELESAI DENGAN CATATAN | Jawab catatannya dulu, lalu langkah 4 |
   | BUTUH JAWABAN | Putuskan sendiri menurut rancangan, tulis di lembar tugas dan KEPUTUSAN.md, lalu lanjutkan agent yang sama. Ke owner hanya kalau termasuk "Berhenti dan menunggu owner" |
   | TERHAMBAT | Ubah sesuatu: tugasnya lebih kecil, keterangannya lebih lengkap, atau modelnya lebih kuat. Jangan mengirim ulang hal yang sama. Kalau tetap terhambat, jalankan "Tugas yang gagal" |

4. **Panggil pemeriksanya**, peninjau atau QA menurut tabel di atas. Kirim alamat lembar tugas, alamat laporan, dan nomor putaran. Kalau hasilnya ada di place (map, cahaya, model terpasang), tunggu Studio bebas, lalu tulis "Studio boleh dipakai, hanya untuk melihat". Jangan menyebut apa yang kamu harapkan atau melarangnya menemukan sesuatu. Simpan jawabannya apa adanya di `docs/studio/bukti/<nomor>/tinjau-1.md`, atau `qa-1.md` untuk QA. **BELUM BISA DINILAI bukan lulus:** lengkapi yang kurang, lalu periksa lagi. Kalau alatnya memang tidak ada, tugasnya masuk Terhambat.
5. **Temuan Berat atau Sedang** dikirim kata demi kata ke pembuat yang sama lewat `SendMessage`, lalu diperiksa lagi sebagai putaran 2. Kalau agent itu sudah tidak ada, panggil pembuat baru dengan lembar tugas, laporan, dan temuannya. Paling banyak dua putaran. Sesudahnya, temuan Berat berarti "Tugas yang gagal", dan yang lain menjadi tugas baru di BACKLOG.md. Tidak ada temuan yang dibuang diam-diam: yang keliru ditulis alasannya.
6. **Tutup temuannya.** Di bawah tiap temuan yang sudah ditangani, tambahkan baris yang menjorok dua spasi: `  Status: diperbaiki (putaran 2)`. Tanpa itu dashboard tetap menghitungnya terbuka.
7. **Catat dan commit** hanya berkas milik tugas itu: `git add <berkas>`, lalu `git commit -m "T04: ..." -- <berkas>`. Lalu lanjutkan tugas berikutnya tanpa bertanya.

Director tidak memperbaiki sendiri, juga saat perubahannya kecil. Perbaikan tanpa pemeriksa adalah asal kerusakan baru.

### Tugas yang gagal

Hasil yang rusak tidak boleh tertinggal di `src/` atau di place, karena tugas berikutnya dites di atasnya. Minta pembuatnya menyimpan perubahannya sebagai `bukti/<nomor>/gagal.patch`, lalu mengembalikan `src/` dan place seperti sebelum tugas itu, hanya untuk perubahannya sendiri. Pastikan dengan `git status`, lalu pindahkan tugasnya ke Terhambat.

## Bekerja bersamaan

Saat produksi jalankan `python "<PLUGIN>/dashboard/rencana.py" . N --brief` dengan N tahap yang sudah dibuka menurut produksi.md, sebelum dispatch dan sesudah review. Gunakan format BACKLOG templat juga untuk proyek lama. Setelah berisi ID prasyarat dipisah koma atau tanda minus. Akses berisi semua alat eksklusif dan jalur relatif berkas atau folder dipisah koma, termasuk studio untuk semua operasi Studio. Pemilik roblox-pembuat dan Pemeriksa roblox-peninjau atau roblox-qa. Catat satu tautan bukti lokal yang nyata per tugas selesai. Hasil kosong tidak meluluskan tahap.

Pulihkan "lanjut" dulu menurut bagian sesi terputus. Pindahkan hanya "baru" ke Sedang dikerjakan sebelum memanggil pembuat. Tinjau "tunda" dan betulkan konflik. Perencana membaca keadaan. Hook Agent mengunci satu langkah produksi per ID di komputer ini. Simpan hash awal di lembar tugas. Bila gagal, hentikan penulis, bandingkan diff dengan hash dan cadangan. Batalkan hanya perubahan tugas itu di commit baru, uji ulang dependensi. Jangan menimpa karya owner. Temuan berulang menjadi kasus regresi.


Paling banyak **tiga pembuat** sekaligus, dan hanya kalau tidak ada yang sama di kolom "Alat" dan "Boleh mengubah".

- **Studio, satu agent.** Playtest, QA, menyimpan place, `sambungkan.py`, dan `terbitkan.py` memakai Studio yang sama. Selama dipakai, tidak ada yang mengubah `src/`, karena Script Sync langsung membawanya ke permainan yang sedang diuji.
- **Kode di `src/`, satu pembuat.** `art-source/teks/cerita.csv`, `theme.json`, dan `pasang.py . --teks` atau `--tema` termasuk di sini, karena hasilnya ditulis ke `src/`.
- **Satu aplikasi, satu agent:** Blender, tiap aplikasi Craft, dan `suara`.
- Yang biasanya aman bersamaan: satu kode, satu model di Blender, dan satu suara atau dokumen.
- Kalau memori komputer hampir habis, kurangi menjadi satu.

Subagent berjalan di latar. Sambil menunggu, siapkan lembar tugas berikutnya atau periksa hasil yang sudah masuk. Jangan mengulang pekerjaan yang sedang mereka kerjakan, jangan menebak hasilnya, dan jangan menyebutnya selesai sebelum jawabannya datang. Kalau semua yang tersisa sedang dikerjakan subagent, akhiri giliran dengan satu baris keadaan. Jawaban mereka membangunkanmu, jadi jangan memeriksa berulang-ulang.

## Model

Pada produksi, isi Profil di BACKLOG. Pakai dialogue, monster, save, hud atau full. Hanya pekerjaan mekanis di art-source/export boleh rename atau export. Untuk tugas kreatif, kode, data, QA dan perbaikan warisi model sesi. Hanya bila actions.model sonnet dan sesi Opus, pilih Sonnet. Jangan pindah akun atau memakai API berbayar.

- Untuk kode tulis `python "<PLUGIN>/dashboard/rencana.py" --kit PROFIL` di lembar tugas dengan PROFIL dari actions.kit. Baca hasil sekali per pembuat. Bila lintas sistem, perubahan arsitektur atau ada celah, pakai full. Baca sumber terkait. Jangan muat ulang skill yang otomatis tersedia. Pemeriksa tetap mandiri.
- Setelah memindahkan tugas ke Sedang dikerjakan, hitung ulang rencana. Untuk setiap Agent produksi awali description persis dengan `[S1:T01]` sesuai tahap dan ID. Gunakan actions.agent. Tag ini hanya untuk tugas produksi, bukan ide atau uji lepas. build memanggil pembuat. review dan review2 memanggil pemeriksa sesuai putaran. Jika agent null jangan panggil. reconcile berarti director mencocokkan laporan, temuan, git dan bukti sebelum langkah berikut. Jangan anggap adanya berkas sebagai persetujuan.
- Jika ditolak jangan mencoba tanpa tag. claimed berarti cek ID agent dan bukti. Hanya bila agent sudah berhenti atau peluncuran gagal, jalankan `python "<PLUGIN>/dashboard/rencana.py" . --recover T01` untuk melepaskan kunci, lalu rencanakan ulang. Jika laporan perbaikan siap, tulis judul `## Perbaikan putaran 1`. Saat ada temuan dan pembuat lama tidak tersedia, buka tugas koreksi dengan ID baru dan pemeriksaan mandiri. Jangan menghapus laporan lama.
- paused berarti tunda sampai kapasitas cukup. Periksa `python "<PLUGIN>/dashboard/rencana.py" . --usage` saat perlu. Ikuti [aturan biaya](../../../docs/EFISIENSI.md). Tidak boleh mengubah batas owner, melewati review, memotong bab, menghilangkan bahasa atau mengurangi uji. Tanpa hook aktif pakai rencana dan periksa manual sebelum setiap panggilan.

## Kalau sesi terputus

Lembar tugas ada tetapi tugasnya belum di Selesai: lihat `git status`, laporan, dan tinjauannya, lalu lanjutkan dari langkah yang belum ada. Jangan memulai ulang tugas yang sudah punya commit.

## Kalau subagent tidak bisa dipakai

Alat `Agent` tidak ada atau selalu ditolak: beri tahu owner sekali, kerjakan berurutan dengan lembar tugas yang sama, dan tulis "tanpa peninjau terpisah" di "Belum diuji" STATUS.md. Jangan mengaku sudah ditinjau.
