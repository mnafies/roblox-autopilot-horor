# Tahap 4: coba plugin ini dengan satu ide kecil

Untuk owner. Ini satu-satunya tahap yang membutuhkan kamu. Kita mencoba pluginnya dari ide mentah sampai rancangan (langkah A sampai C). **Gamenya belum dibuat.** Lulus kalau kamu menyetujui hasilnya.

Folder dan izinnya sudah disiapkan, dan pembukanya sudah dicoba dengan sebelas alat yang asli: pertanyaan pertama muncul sekitar satu menit setelah perintah diketik.

## Mulai

1. Buka **Roblox Studio** dengan place kosong (Baseplate), dan jangan diciutkan ke taskbar.
2. Buka **Blender**: tekan tombol Windows + R, tempel `%LOCALAPPDATA%\Programs\BlenderMCP\blender\blender.exe`, lalu Enter. Cukup dibuka. Aplikasi lain tidak perlu dibuka.
3. Buka terminal di folder repo ini, lalu salin dua baris ini:

   ```text
   cd ../roblox-autopilot-horor-uji/tahap-4
   claude --plugin-dir ../../roblox-autopilot-horor
   ```

   Claude Code bertanya apakah foldernya dipercaya. Jawab ya.
4. Ketik perintah ini dengan idemu sendiri di belakangnya:

   ```text
   /roblox-autopilot-horor:ide <idemu>
   ```

Kalau ditanya izin mengubah berkas di `docs/studio`, pilih yang mengizinkan semua perubahan selama sesi itu. Kalau berhenti di tengah jalan, buka lagi dengan dua baris yang sama, lalu ketik `/roblox-autopilot-horor:ide`. Pertanyaannya tidak diulang dari awal.

## Belum punya ide?

Pakai idemu sendiri kalau ada, karena itu uji yang paling jujur. Kalau belum, salin satu dari ini. Ketiganya sengaja kecil: satu tempat, satu ancaman.

| | Ide | Rasa takutnya |
| --- | --- | --- |
| 1 | Penjaga malam di gedung arsip tua. Setiap jam satu, telepon di lantai yang sudah dikunci berdering, dan yang bicara adalah suaranya sendiri. | Sendirian, dan ada yang mengenalmu |
| 2 | Feri terakhir malam itu berhenti di tengah kabut. Di daftar ada sebelas penumpang, tetapi setiap dihitung selalu ada dua belas orang yang duduk. | Tidak tahu siapa yang bukan manusia |
| 3 | Kakak beradik mengosongkan rumah orang tuanya sebelum dijual. Setiap barang yang dibuang malam ini sudah kembali ke tempatnya besok pagi, tertata rapi. | Rumah yang tidak mau ditinggalkan |

## Yang akan ditanyakan

Satu per satu. Jawab sependek apa pun, dengan bahasa biasa. "Sisanya terserah kamu" juga jawaban yang boleh.

- Untuk umur berapa: 16 tahun ke atas, atau khusus 18 tahun ke atas? Sarannya 16+.
- Apa yang paling kamu takuti dari ide itu, dan kenapa?
- Siapa tokohnya, dan kenapa ia tidak bisa pergi begitu saja?
- Apa rahasia di baliknya, dan apa yang pemain rasakan saat tahu?
- Hal menakutkan apa yang tidak boleh ada?
- Game yang kamu suka dan tidak suka, yang ingin kamu jual, dan HP yang kamu punya untuk mencoba.

## Empat kali kamu menentukan

| Kapan | Yang kamu lihat | Yang kamu jawab |
| --- | --- | --- |
| Akhir langkah A | Ringkasan harapanmu, terpisah dari dugaan agent | "Benar", atau yang perlu diperbaiki |
| Langkah B, putaran 1 | 3-5 arah, masing-masing satu gambar dari mata tokoh | Mana yang diteruskan |
| Langkah B, putaran 2 | Judul, cerita, contoh layar yang bisa diklik, gerak, dan suara | Satu pilihan, boleh campuran |
| Langkah C | Rancangan lengkap dengan nomor di tiap gambar | "Setuju", atau nomor yang perlu diubah |

**Berhenti setelah langkah C.** Jangan ketik `buat` dulu, kecuali kamu memang ingin idenya menjadi game sungguhan. Kalau begitu, katakan, supaya gamenya dipindah ke folder sendiri.

## Sambil mencoba, perhatikan ini

Tidak perlu dinilai satu per satu. Cukup ingat bagian yang mengganggu, lalu ceritakan di sesi pembuatan plugin ini, di folder `roblox-autopilot-horor`:

- Ada pertanyaan yang membingungkan, terlalu banyak, atau tidak perlu?
- Apakah pilihannya benar-benar berbeda, atau terasa seperti satu game dengan warna lain?
- Apakah ceritanya membuatmu penasaran, bukan hanya kaget?
- Ada kata yang tidak kamu mengerti?
- Ada yang dikerjakan agent padahal tidak kamu minta, atau sebaliknya?

Jawabanmu dipakai untuk memperbaiki **cara kerja plugin**. Isi idemu tidak ikut masuk ke plugin.

## Setelah kamu setuju

Tinggal satu izin: membuat repo GitHub privat `mnafies/roblox-autopilot-horor`, supaya dua baris pemasangan di README bisa dipakai di folder mana pun.
