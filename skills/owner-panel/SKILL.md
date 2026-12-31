---
name: owner-panel
description: Owner Panel di dalam game. Peran Admin dan Moderator, ban, hadiah, event, Emergency, log.
user-invocable: false
---

# Owner Panel: kendali owner di dalam game

Menu khusus untuk owner dan tim yang owner pilih. Dibuat sekali di Kit dasar, lalu mengikuti tema tiap game. Teks di dalamnya bahasa Inggris. Tab yang tidak cocok dengan game itu dimatikan.

**Peran**

| Kemampuan | Owner | Admin | Moderator |
| --- | --- | --- | --- |
| Lihat pemain dan laporan, tonton pemain, bisukan chat, keluarkan dari server | Ya | Ya | Ya |
| Ban sementara | Ya | Maksimal 7 hari | Tidak |
| Mulai event dan kirim pengumuman siap pakai | Ya | Ya | Tidak |
| Beri hadiah | Ya | Koin dan item gratis, dengan batas harian | Tidak |
| Ban permanen, cabut ban, pulihkan data | Ya | Tidak | Tidak |
| Pengumuman bebas, sakelar game, alat kreator | Ya | Tidak | Tidak |
| Angkat, ubah, dan copot tim | Ya | Tidak | Tidak |

Isi tiap tab dan kemampuan khusus owner ada di [isi-panel](references/isi-panel.md).

**Mencegah penyalahgunaan oleh tim**

| Penyalahgunaan | Pencegahan |
| --- | --- |
| Mengeluarkan, membisukan, atau mem-ban banyak pemain sekaligus | Batas tindakan per jam untuk tiap peran. Kalau lewat, akses orang itu dibekukan otomatis dan owner diberi tahu di Dashboard |
| Memberi hadiah ke diri sendiri atau teman | Hadiah ke diri sendiri ditolak. Hadiah berulang ke orang yang sama ditandai untuk owner |
| Menyingkirkan lawan supaya menang | Anggota tim yang sedang bermain tidak bisa menindak pemain di kelompok yang sama |
| Menghukum tanpa alasan | Alasan wajib dipilih, dan catatan kejadian dari game ikut tersimpan |
| Korban tidak bisa melapor | Pemain bisa melaporkan anggota tim. Laporannya hanya terlihat oleh owner |
| Kerusakan sudah terjadi | Owner bisa membatalkan ban, bisu, dan hadiah dari satu anggota sekaligus. Hadiah yang sudah dipakai tidak membuat saldo pemain jadi minus |

Anggota baru mulai sebagai Moderator selama 7 hari. Setelah itu owner yang memutuskan naik atau tidak, dan owner boleh melewati masa percobaan ini.

**Aturan teknis dan keamanan**

- **Server memeriksa peran di setiap tindakan.** Menu di perangkat pemain hanya tampilan, dan isinya tidak dikirim ke pemain biasa. Remote panel ikut semua aturan anti-cheat.
- Owner ditetapkan lewat User ID di berkas ID saat persiapan, dan tidak bisa diubah dari dalam game. Peran lain juga terikat ke User ID, bukan nama. Tidak ada yang bisa menindak owner, dan admin tidak bisa menindak sesama admin.
- Pencopotan berlaku di semua server. Pesan antar-server Roblox tidak dijamin sampai, jadi setiap server juga memeriksa ulang daftar tim, sakelar, dan event secara berkala dari data yang tersimpan.
- Tindakan berat meminta alasan dan konfirmasi. Hadiah dan pemulihan data hanya diproses sekali walaupun tombolnya ditekan dua kali.
- **Pulihkan data:** tampilkan perbandingan sebelum dan sesudah, simpan salinan data sekarang, jalankan saat pemain tidak sedang bermain, dan jangan menghapus pembelian Robux.
- **Robux:** panel tidak bisa mengembalikan Robux. Kirim ulang barang hanya untuk pembelian yang tercatat. Barang berbayar hanya boleh dihadiahkan oleh owner.
- **Ban** memakai Ban API resmi. Alasannya jelas dan sopan, dan cara mengajukan banding ditulis di tempat yang bisa dilihat pemain. Kalau panel bermasalah, owner memakai dashboard Bans di Creator Hub, dan PASANG.md menjelaskan caranya.
- **Pengumuman bebas** disaring dengan filter teks Roblox. Kalau penyaringan gagal, pesannya tidak dikirim.
- **Privasi pemain:** panel tidak menampilkan umur atau data pribadi, dan tidak ada pesan rahasia dari tim ke pemain. Pelanggaran chat juga diarahkan ke tombol Report resmi Roblox. Alat untuk tim tidak pernah bisa dibeli.
- **Tidak merusak keadilan:** sesi yang memakai Creator Tools tidak masuk papan peringkat, hadiah, atau analytics. Pemeriksa gerak mengenali Creator Tools dari catatan di server, jadi owner tidak dianggap cheater, dan pemain lain tidak bisa memalsukannya. Event dan hadiah mengikuti batas ekonomi di GDD.
- **Angka keseimbangan**, misalnya harga dan kecepatan, diatur lewat Experience Configs di Creator Hub karena tidak bisa diubah dari dalam game. Satu nilai hanya punya satu tempat pengaturan.
- Panel terbuka dari tombol kecil yang tidak menutupi HUD, dan nyaman dipakai di HP, PC, dan gamepad.
- Urutan membuat: peran, log, dan pencegahan penyalahgunaan, lalu Players, Team, Emergency, baru tab lainnya.
- **Uji:** QA mencoba setiap tindakan sebagai pemain biasa, Moderator, Admin, dan mantan admin. Yang di luar haknya harus ditolak server. QA juga berperan sebagai admin nakal dan mencoba setiap baris di tabel penyalahgunaan. Coba juga dua server sekaligus di DEV, karena Studio saja tidak cukup membuktikan bagian antar-server.
