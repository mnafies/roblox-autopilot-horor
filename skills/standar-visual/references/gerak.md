# Gerak dan gesture: karakter terasa hidup

Tiap game punya daftar gerak sendiri, minimal mencakup:

| Kelompok | Contoh |
| --- | --- |
| Dasar | Diam dengan beberapa variasi, jalan, lari, lompat, mendarat, jatuh |
| Aksi inti | Tiap aksi utama punya ancang-ancang, aksi, dan pemulihan, dengan 2-3 variasi untuk aksi yang sering diulang |
| Reaksi | Kena serang, hampir jatuh, kaget, mendapat barang |
| Emosi | Menang, kalah dengan lucu, bangga, menunggu lama |
| Sosial | Melambai, tos, menari, duduk, menunjuk, dari menu gesture yang mudah disentuh |
| Benda dan NPC | NPC menoleh dan menyapa, hewan bernapas, kendaraan miring dan memantul |

- **Avatarnya R6, jadi semua gerak dibuat khusus untuk R6.** R6 hanya punya enam bagian tubuh, tanpa siku dan lutut. Rasa hidupnya datang dari pose yang jelas, tempo, putaran badan, ancang-ancang, dan gerak berlebih yang lucu.
- `generate_animation` di MCP Studio menghasilkan animasi R15, jadi jangan dipakai untuk pemain R6. Jangan mengandalkan emote katalog sebelum terbukti jalan di R6.
- Jalur Blender sampai diputar di karakter ada di "R6 animation" di skill `roblox-asset-pipeline`. Unggahnya bisa dikerjakan agent. Di tiap game, buktikan dulu satu gerak sampai diputar sebelum membuat sisanya.
- Lengan R6 pendek: kalau hanya diputar, kepalan tidak melewati kepala. Angkat bahunya 0,4-0,5 stud saat lengan ke atas, dan miringkan ke samping 10-25 derajat supaya siluetnya terbaca.
- Jongkok R6 berarti badan turun sekitar 0,5 stud dan kedua kaki miring ke arah berlawanan. Putaran penuh dan lompatan ditaruh di tulang `Hips`, supaya kakinya ikut.
- Sebelum mengunggah, jajarkan posenya di Studio (tiap pose satu badan) dan lihat dari depan.
- Suara, efek, dan momen kena dipasang pada penanda waktu di animasi, supaya pas dengan geraknya.
- Perpindahan antargerak halus. Kontrol tetap langsung merespons, dan animasi tidak boleh membuat pemain menunggu.
- Gesture sosial dasar gratis untuk semua. Yang istimewa bisa didapat dengan bermain atau dibeli. Tidak ada gesture yang mengejek, kasar, atau tidak pantas untuk anak.
