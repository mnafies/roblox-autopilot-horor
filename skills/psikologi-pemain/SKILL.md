---
name: psikologi-pemain
description: Kenapa pemain cemas, penasaran, puas, dan melanjutkan. Menit pertama, tujuan, tamat, alasan kembali, syarat audit.
user-invocable: false
---

# Psikologi pemain: cemas, penasaran, puas, lanjut

Targetnya pemain **ingin** tahu kelanjutannya, bukan merasa rugi kalau berhenti. Kalau bertabrakan dengan `batas-dan-rating`, batas itu yang menang. Cara membuat rasa takutnya ada di `horor`.

| Tujuan | Prinsip | Wujudnya di game |
| --- | --- | --- |
| Percaya | Beban pikiran rendah, aturannya adil | Paham tanpa membaca, kendali langsung merespons, pilihan nyaman di awal |
| Cemas | Tahu ada yang salah, belum tahu apa | Rasa cemas pertama dalam 60 detik, sebelum ada monster |
| Penasaran | Pertanyaan yang belum terjawab | Selalu ada satu pertanyaan terbuka, dan pemain bisa menyebutkannya |
| Mampu | Makin mengerti, makin selamat (self-determination theory) | Aturan monster bisa dipelajari, dan pengetahuan itu terasa menolong |
| Terikat | Peduli pada tokoh dan teman | Tokohnya bereaksi, dan teman bisa ditolong |
| Lega | Puncak dan akhir (peak-end rule) | Setelah puncak selalu ada lega, dan setiap bab ditutup dengan jawaban |
| Lanjut | Tujuan yang hampir selesai (goal gradient) | Akhir bab memperlihatkan pertanyaan berikutnya, dan tombol lanjutnya satu |
| Kembali | Rasa ingin tahu, sudut pandang baru | Titik simpan yang mudah dilanjutkan, dan satu alasan kembali setelah tamat |

## Aturan kerja

- **Uji polos dulu.** Ruang kosong, satu monster, dan suara harus sudah menegangkan tanpa hiasan. Kalau tidak, perbaiki monster dan ritmenya, jangan ditambal kejutan.
- Tiap fitur menyebut satu tujuan di tabel yang dipenuhinya. Kalau tidak ada, jangan dibuat.
- Jalankan `audit-ketagihan` dua kali: pada rancangan sebelum owner menyetujuinya di langkah C, dan pada game jadi sebelum review akhir. Untuk rancangan, sebut hasilnya perkiraan. Syarat game jadi: **tanpa tanda merah** dan minimal **48 dari 60 poin** yang bisa dibuktikan dari kode. Sisa 40 poin butuh pemain sungguhan: ambil dari hasil uji seram dan uji tamat, atau laporkan "belum diuji". Jangan dikarang.
- Pasang analytics sejak awal: bertahan lewat 60 detik dan 3 menit, mulai dan tamat tiap bab, tempat mati, tempat berhenti, sendirian atau bersama, dan pilihan nyaman yang dipakai.

Saat merancang 10-15 menit pertama, petunjuk, atau kesulitan main bareng, baca [menit-pertama](references/menit-pertama.md).

## Yang mengubah keputusan, menurut bukti

Sumber, kekuatan bukti, dan daftar dugaan ada di [bukti](references/bukti.md), dan khusus horor di `bukti.md` milik `horor`. Baca saat menulis PEMAIN.md, atau saat akan menyebut sesuatu "terbukti".

- **Ragu soal kesulitan, pilih lebih mudah.** Mati berulang menghapus rasa takut.
- **Bantu diam-diam saat pemain hampir berhenti**, bukan hanya setelah gagal.
- **Umpan balik sedang mengalahkan yang berlebihan.** Efek paling kuat disimpan untuk puncak.
- **Rasa ingin tahu** termasuk pendorong waktu main terkuat. Perlihatkan sesuatu yang belum terjangkau.
- **Puncak dan akhir menguatkan ingatan, tetapi rata-rata pengalaman sama pentingnya.** Akhir yang hebat tidak menebus bab yang membosankan.
