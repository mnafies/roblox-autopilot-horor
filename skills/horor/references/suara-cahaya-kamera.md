# Suasana: suara, cahaya, dan kamera

## Rasa hadir

Tiap game memilih **tiga unsur andalan** dari tabel ini dan mengerjakannya sampai menonjol. Yang lain cukup rapi.

| Unsur | Wujudnya |
| --- | --- |
| Peran | Sejak detik pertama pemain tahu ia jadi siapa dan kenapa ia di sana, lewat adegan dan benda, bukan teks panjang |
| Dunia yang menjawab | Lantai berderit, tirai bergerak, debu di sinar senter, benda bergeser saat tersenggol |
| Suara ruang | Tiap daerah punya suasana sendiri, teredam tembok dan bergema sesuai ruangnya |
| Cahaya | Menuntun mata, dan sekaligus menjadi rasa aman |
| Info di dalam dunia | Lampu, papan, dan benda memberi petunjuk lebih dulu. HUD hanya melengkapi |
| Tanpa putus | Perpindahan disamarkan dengan pintu, lorong, atau lift. Tidak ada popup yang memotong momen |
| Tempat yang berubah | Ruang yang sudah dikenal kembali dengan satu hal yang berbeda |

**Uji:** sembunyikan HUD, dan pemain masih tahu harus ke mana. Dengarkan tanpa gambar, dan tiap daerah bisa dibedakan. Rekam satu menit bermain: tidak ada momen putus atau benda yang diam saat seharusnya bereaksi.

## Suara

- Monster punya **empat keadaan suara**: jauh, mencari, curiga, mengejar. Penguji yang menutup mata harus bisa membedakannya.
- Suaranya selalu berasal dari tempat ia benar-benar berada. Tidak pernah dipalsukan untuk menakuti.
- Musik tidak membocorkan ancaman yang belum pemain ketahui. Musik tegang baru masuk setelah monster terlihat atau terdengar.
- Saat bersembunyi, suara sekitar mengecil, supaya napas pemain dan langkah monster menonjol.
- Sunyi adalah alat. Hilangkan satu suara yang selalu ada, dan pemain akan menyadarinya.
- Coba `SoundService.AcousticSimulationEnabled` (suara teredam tembok dan membelok di sudut), lalu ukur bebannya di HP. Kalau terlalu berat, matikan di Low.
- Suara tokoh dipakai hemat, dan tidak pernah menutupi langkah monster. Aturannya di `selera-audio`, bagian "Suara tokoh".
- **Diuji di speaker HP dengan volume setengah.** Suara sangat rendah tidak dijadikan andalan: tidak terbukti menakutkan, dan tidak terdengar di HP.
- Volume, puncak, dan cara membuatnya ada di `selera-audio`.

## Cahaya

- **Gelap menyembunyikan ancaman, bukan jalan.**
- Satu warna cahaya untuk jalan dan satu untuk bahaya, sama di seluruh game. Masing-masing didampingi bentuk atau suara, supaya tidak bergantung pada warna.
- Lorong gelap ditaruh saat pemain sedang **tidak sibuk**. Orang yang sibuk mengerjakan sesuatu tidak menjadi lebih takut karena gelap.
- Terlalu lama gelap melelahkan. Selingi dengan tempat terang setiap beberapa menit.
- Suasananya dibuat dari warna, kabut, dan sedikit lampu, supaya tetap terbaca di Low (`performa-game`).

## Kamera dan badan

- Dari mata tokoh. Tangan dan alat terlihat. Badan sendiri terlihat saat menunduk kalau tidak mengganggu.
- Guncangan dan ayunan bawaannya kecil, dan bisa dimatikan.
- **Kendali tidak pernah direbut saat pemain harus menghindar.** Mengarahkan pandangan memakai suara, cahaya, dan gerak di tempat yang dituju.
- Pemain lain melihat badan R15 yang utuh: arah senter, menunduk, dan jatuh.

## Adegan

Boleh lebih lama dari beberapa detik, dengan syarat:

- [ ] Pemain tetap bisa menoleh, kalau memungkinkan
- [ ] Yang sudah pernah dilihat bisa dilewati
- [ ] Bersama teman: dilewati kalau semua yang sudah pernah melihatnya setuju, dan yang baru pertama kali tidak kehilangan adegannya
- [ ] Tidak ada bahaya sampai kendali kembali dan pemain sempat melihat sekelilingnya
