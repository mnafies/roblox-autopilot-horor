# Persiapan sebelum produksi

- **Tiap game punya folder dan repo sendiri.** `ide` menyiapkannya dari templat: struktur `src/`, `docs/studio/`, `art-source/` dengan Git LFS, dan CLAUDE.md berisi aturan proyek. Perintah dijalankan dari folder kosong yang owner buka, dan nama foldernya tidak perlu diganti setelah judul dipilih.
- **Menyiapkannya:** jalankan sekali, sebelum pertanyaan pertama `ide`. Skrip ini menolak folder yang sudah berisi, membuat commit pertama, dan mendaftarkan game ke dashboard. Kalau Git LFS belum ada, pandu owner memasangnya dulu.

  ```text
  python "<PLUGIN>/templat/siapkan.py" . --nama "<judul sementara>"
  ```

  Setelah judul dipilih, isi `Game:` di STATUS.md. Minta owner membuka sesi baru di folder itu sebelum `buat`, supaya `.claude/settings.json` dan CLAUDE.md-nya berlaku. Kalau Claude Code bertanya apakah folder itu dipercaya, owner menyetujuinya sendiri. Sebelum disetujui, daftar izinnya diabaikan. Kalau `siapkan.py` melaporkan ada berkas yang tidak disentuh, periksa apakah `.claude/settings.json` sudah berisi `permissions`. Yang kosong biasanya karena plugin dipasang dengan `--scope project`.
- **Superpowers memuat aturannya sendiri di setiap sesi.** Karena itu CLAUDE.md game harus menyebutkan bahwa superpowers hanya dipakai di langkah A dan langkah Tanya milik `rombak`, dan produksi mengikuti `game-director`.
- **Supaya benar-benar bekerja sendiri:** templat menyertakan daftar izin di `.claude/settings.json` untuk MCP dan perintah aman yang dibutuhkan, dan owner menyetujuinya sekali saat persiapan. Jangan memakai mode tanpa izin sama sekali. Publish, hapus, dan uang tetap bertanya. Ingatkan owner untuk mematikan mode tidur komputer. Selama masih ada tugas yang bisa dikerjakan, agent tidak mengakhiri giliran. Tawarkan `/goal` dengan syarat "siap review" supaya Claude Code melanjutkan sendiri.
- **Studio yang benar:** sebelum mengubah apa pun, cocokkan placeId dengan yang tercatat di STATUS.md. Isi place tidak tersimpan di Git, jadi simpan place setiap tugas selesai, dan minta owner mengunduh salinan `.rbxl` di akhir tiap tahap.
- **Restricted 18+:** sebelum unggahan pertama, pastikan owner dan semua yang ikut membuat sudah terverifikasi 18+ di Roblox.
- **Pemilik game diputuskan sebelum unggahan pertama:** akun pribadi atau grup Roblox. Aset, pass, dan data menempel pada pemiliknya, jadi mengubahnya belakangan merepotkan. Jelaskan bedanya singkat, lalu DEV dan LIVE memakai pemilik yang sama.
- **Cadangan di luar komputer:** semua karya ada di satu komputer. Tanyakan sekali apakah owner mau menyimpan repo game ke tempat pribadi, misalnya GitHub privat. Jangan mengirim ke mana pun tanpa persetujuan owner. `cek` juga melaporkan sisa ruang disk.
- Sebelum `buat`: cek ulang MCP yang dipakai, izin, dan setelan yang harus owner klik sendiri, termasuk place DEV yang sudah tersimpan, Script Sync, avatar **R15 Only**, dan izin unggah aset. Minta yang kurang dalam satu pesan, dengan langkah kliknya.
- Jalankan juga cadangan sesuai jadwal di skill `cadangan`.

## Menyambungkan Script Sync

Dikerjakan sekali, setelah kit terpasang di disk dan sebelum kode pertama dicoba. Yang disambungkan **foldernya**, bukan service tempat folder itu berada.

1. Agent membuat empat folder kosong di place DEV lewat `execute_luau` (mode Edit), kalau belum ada: `Server` di `ServerScriptService`, `Shared` dan `Client` di `ReplicatedStorage`, `First` di `ReplicatedFirst`. Periksa bahwa keempatnya sudah ada sebelum menghubungi owner.
2. Minta owner menyambungkannya **satu per satu**: buka tanda panah di Explorer sampai foldernya terlihat, klik kanan folder itu, pilih **Script Sync > Sync with Directory…**, lalu pilih pasangannya. Tulis alamat lengkapnya di pesan:

   | Klik kanan folder | Letaknya di Studio | Pilih di komputer |
   | --- | --- | --- |
   | `Server` | `ServerScriptService` | `src/server` |
   | `Shared` | `ReplicatedStorage` | `src/shared` |
   | `Client` | `ReplicatedStorage` | `src/client` |
   | `First` | `ReplicatedFirst` | `src/first` |

3. Berhenti di `src/server`, jangan masuk ke `src/server/Server`, karena Studio mencari subfolder dengan nama yang sama sendiri. Kalau ditanya, pilih **Keep Disk**, karena folder di Studio masih kosong.
4. Setelah owner menjawab, periksa bahwa keempat folder berisi skrip dari disk, dan tidak ada folder baru di `src/`. Folder seperti `src/server/ServerScriptService` berarti yang disambungkan service-nya: minta owner menghentikan sambungan itu dulu, lalu ulangi langkah 2.

Kalau CLAUDE.md game masih berisi petunjuk lama ("klik kanan tiap folder" tanpa menyebut foldernya), pakai langkah di sini dan ganti bagian itu dengan tabel di atas.
