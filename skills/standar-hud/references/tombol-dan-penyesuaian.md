# Info tombol, penyesuaian pemain, dan semua perangkat

**Info tombol (keybind) mengikuti perangkat**

- Semua aksi dibuat dengan Input Action System, dan tiap aksi punya tombol untuk keyboard, gamepad, dan sentuhan.
- Tampilkan ikon tombol dengan `Ui.key` dari Kit dasar. `InputActionLabel` bawaan Roblox tidak menampilkan apa pun saat dicoba di Studio 31 Desember 2026. Ikonnya otomatis berganti saat pemain pindah perangkat atau mengganti tombol. Jangan menulis huruf tombol langsung di teks atau gambar.

| Perangkat | Yang terlihat |
| --- | --- |
| Keyboard dan mouse | Ikon huruf di tiap tombol dan kemampuan, sesuai tata letak keyboard pemain |
| Gamepad | Ikon tombol Xbox atau PlayStation sesuai yang terhubung |
| HP dan tablet | Tombol sentuh dengan ikon aksi. Tanpa huruf keyboard. Gerakan geser atau tahan ditunjukkan dengan animasi jari |

- Petunjuk aksi muncul di dekat bendanya, misalnya ikon tombol dan kata "Open".
- Petunjuk untuk pemain baru hilang setelah aksinya berhasil dilakukan tiga kali, dan bisa ditampilkan lagi dari setelan.
- Halaman **Controls** menampilkan semua tombol dalam gambar perangkat yang sedang dipakai, dan bisa dibuka kapan saja.
- Kalau pemain menyambungkan gamepad atau keyboard di tengah permainan, seluruh HUD ikut berganti tanpa keluar atau memuat ulang.

**Yang bisa disesuaikan pemain**

| Pilihan | Isi |
| --- | --- |
| Gaya HUD | **Simple**, **Normal**, atau **Detailed**. Normal menjadi bawaan |
| Ukuran dan transparansi | Penggeser untuk ukuran HUD dan ketebalan latarnya |
| Tampil atau sembunyi | Info tombol, tujuan, dan nama teman, satu per satu |
| Atur tombol sentuh | Geser, perbesar, dan perkecil tombol di HP, dengan mode kidal |
| Ganti tombol | Keyboard dan gamepad, dengan peringatan kalau bentrok atau sudah dipakai Roblox |
| Mode foto | Sembunyikan semua HUD dengan satu tombol |

- Ada pratinjau langsung, tombol **Reset**, dan penyimpanan terpisah untuk HP, PC, dan konsol.
- Pemain baru tidak perlu mengatur apa pun. Bawaannya sudah nyaman, dan saat pertama masuk hanya ada pilihan Low, Medium, High dan pilihan nyaman.
- Info penting seperti hitung mundur kelompok dan tombol keluar tidak bisa disembunyikan sampai membuat pemain bingung. Semua pilihan tetap adil.
- Halaman setelan dibagi tab: **Graphics, Sound, HUD, Controls, Comfort**.

**Cocok di semua perangkat**

- Susunan berubah menurut ukuran layar dan input yang sedang dipakai, bukan dari tebakan jenis perangkat. Pakai `PreferredInput` dan `ViewportDisplaySize`.
- Semua tombol berada di area aman: bebas dari takik HP, tombol Roblox, stik gerak, tombol lompat, dan tepi TV.
- Patokan awal: tombol sentuh minimal 48x48 poin dengan jarak 8, dan teks terkecil 14 di HP. Di TV semuanya lebih besar. Setel setelah dicoba di perangkat asli.
- Semua menu bisa dijelajahi dengan gamepad: pilihan yang aktif terlihat jelas, dan B selalu kembali.
- Tidak ada info yang hanya muncul saat kursor diarahkan, karena HP tidak punya kursor.
- HUD hanya diperbarui saat nilainya berubah, bukan setiap frame.
