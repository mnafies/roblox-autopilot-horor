# Pilihan nyaman

Memberi pemain cara menurunkan rasa takut tidak merusak horornya. Orang yang menekan rasa takutnya hampir sama puasnya dengan yang mencarinya, sedangkan peringatan tanpa pilihan tidak menolong siapa pun.

## Muncul kapan

Singkat, saat pertama kali main, di satu layar bersama pilihan grafis. Selalu ada di setelan, tab **Comfort**. Bawaannya sudah nyaman, jadi pemain bisa langsung menekan lanjut.

**Peringatan isi** pendek dan jujur, langsung di sebelah tombol pilihannya. Contoh: "This game has jump scares, darkness, and chases. You can soften them here."

## Pilihannya

| Pilihan | Isi | Bawaan |
| --- | --- | --- |
| Language | English atau Indonesian, untuk menu. Voice language dan Subtitle language bisa diubah terpisah. Ditanyakan paling awal, sebelum yang lain | Bahasa Roblox pemain |
| Jump scares | Full, Softer, Reduced | Full |
| Scare volume | 0-100% terpisah | 100% |
| Camera shake | 0-100% | 50% |
| Head bob | Mati atau menyala | Menyala, kecil |
| Field of view | 60-90 | 75 |
| Reduce flashing | Mati atau menyala | Mati. Tanpa ini pun tetap dalam batas di bawah |
| Brightness | Dengan gambar contoh: "adjust until the symbol is barely visible" | Tengah |
| Captions | Ucapan, dan suara penting beserta arahnya | Menyala |
| Story Mode | Monster lebih jinak, cerita dan akhirnya sama | Mati |

- **Softer** mengganti suara mendadak dengan yang naik pelan. **Reduced** juga menjauhkan gambarnya dan memberi tanda sebelumnya. Akibat ceritanya tetap terjadi.
- `GuiService.ReducedMotionEnabled` milik Roblox menyala: guncangan dan ayunan mulai dari mati.
- **Kedipan** tidak pernah lebih dari tiga kali per detik, dan tidak pernah memenuhi layar, di semua setelan. Batasnya sekitar seperlima layar.
- Terang yang dinaikkan tidak boleh memperlihatkan sesuatu yang tidak adil. Yang penting tetap bergantung pada bentuk dan suara.

## Aturannya

- Memilih yang lebih ringan tidak mengurangi hadiah, badge, atau akhir cerita, dan tidak diejek. Namanya netral, bukan "easy" atau "coward".
- Di kelompok, pilihan tampilan dan suara berlaku **per orang**. **Mode Cerita berlaku untuk kelompok** dan terlihat sebelum mulai.
- Setelannya tersimpan, dan bisa diubah di tengah bab tanpa mengulang.
- Tidak pernah dijual (`batas-dan-rating`).

**Uji:** setiap pilihan dinyalakan satu per satu dan dibuktikan mengubah sesuatu yang terukur, misalnya puncak suara atau jumlah kedipan per detik.
