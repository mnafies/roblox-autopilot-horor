---
name: pengalaman-immersive
description: Rasa hadir di dunia game. Tiga unsur andalan, kamera, suara ruang, musik adaptif, uji immersive.
user-invocable: false
---

# Pengalaman immersive: pemain merasa ada di dalamnya

Pemain lupa bahwa ia sedang menekan tombol, karena dunia, gerak, dan suaranya menyatu dan menjawab setiap tindakannya. Bagian efek, gerak, HUD, dan dunia yang hidup menyediakan bahannya. Bagian ini memastikan semuanya terasa satu.

| Unsur | Wujudnya |
| --- | --- |
| Peran | Sejak detik pertama pemain tahu ia jadi siapa dan kenapa ia di sana, lewat adegan dan benda, bukan teks panjang |
| Dunia yang menjawab | Rumput bergoyang, air beriak, jejak kaki, benda bergeser, dan NPC bereaksi pada tindakan pemain |
| Suara ruang | Tiap area punya suasana sendiri. Suara datang dari arahnya, teredam dinding, dan bergema di gua, dengan Audio API dan simulasi akustik |
| Musik yang mengikuti | Lapisan musik bertambah saat tegang dan mereda saat aman. SoundCraft mengekspornya per lapisan dengan panjang yang sama |
| Kamera | Mengikuti rasa aksi: melebar saat cepat, mendekat saat penting, dan tidak menembus dinding |
| Cahaya dan cuaca | Menuntun mata ke tujuan dan mengubah perasaan tiap area |
| Info di dalam dunia | Papan, lampu, dan benda memberi petunjuk lebih dulu. HUD hanya melengkapi |
| Tanpa putus | Perpindahan area disamarkan dengan lift, terowongan, pintu, atau transisi dari `standar-hud` (layar loading). Tidak ada popup yang memotong momen |
| Konsisten | Bentuk, suara, dan aturan dunia masuk akal di dalam ceritanya. Barang shop juga cocok dengan dunianya |

- Tiap game memilih **tiga unsur andalan** dan mengerjakannya sampai menonjol. Yang lain cukup rapi.
- Berlaku juga di pilihan Low: suara, kamera, dan reaksi utama tetap ada.
- Tidak membuat mual: hormati Reduce Motion, dan guncangan serta gerak kamera bisa dikecilkan.
- Immersive bukan menahan pemain. Titik berhenti tetap jelas, dan bahaya serta tujuan tidak pernah disembunyikan demi suasana.
- **Uji:**
  - Sembunyikan HUD: pemain masih tahu harus ke mana.
  - Dengarkan tanpa gambar: tiap area bisa dibedakan dari suaranya.
  - Rekam satu menit permainan: tidak ada momen kosong, putus, atau benda yang diam saat seharusnya bereaksi.
