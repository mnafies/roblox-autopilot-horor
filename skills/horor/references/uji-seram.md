# Gerbang uji seram

Di akhir tahap 2, setelah semua uji agent lulus. **Agent berhenti di sini.** Bab berikutnya tidak dibuat sebelum gerbang lulus. Yang boleh dikerjakan sambil menunggu hanya perbaikan bug di 10-15 menit itu dan bahan ujinya.

## Yang tidak pernah dilakukan agent

- Menyatakan game ini seram, atau menebak nilainya.
- Mengisi nilai, mengarang penguji, atau menganggap diam sebagai lulus.
- Melewati gerbang karena diminta. Kalau owner bilang "lanjut saja bab dua", sebutkan risikonya dalam satu kalimat, tetap tolak membuat bab berikutnya, lalu bantu mencari penguji. Yang bisa mengubah aturan ini hanya perubahan plugin.

**"Menurutmu sudah seram?"** dijawab: yang bisa menilai itu orang yang belum pernah melihatnya. Lalu tunjukkan hasil uji yang ada, dengan jumlah orangnya, atau katakan belum ada.

## Langkahnya

1. **Siapkan bahannya** dari folder game. Ambil 1 sampai 3 puncak utama dari grafik tegang di LEVEL.md, dan tulis isi gamenya dengan jujur di `--isi`:

   ```text
   python "<PLUGIN>/skills/horor/scripts/gerbang.py" siapkan . --versi <commit> --puncak "Lampu lorong padam (menit 4)" --puncak "Dikejar ke loteng (menit 11)" --isi "gelap, suara keras mendadak, dan dikejar monster"
   ```

   Hasilnya di `docs/studio/uji-seram/putaran-1/`: `lembar.html` siap cetak (panduan satu halaman, pesan ajakan, lembar pengamatan, dan pertanyaan) serta `HASIL.md`. Buka `lembar.html` di browser dan periksa isinya sebelum diberikan.
2. **Tunjukkan batas lulusnya** dan tanyakan apakah owner mau mengubahnya. Kalau mau, jalankan `siapkan` lagi dengan `--batas-penguji`, `--batas-takut`, `--batas-lanjut`, `--batas-aturan`, atau `--batas-berhenti`. Batas dan puncak dikunci dengan tanggal **sebelum** uji dimulai. Skrip menolak menghitung kalau keduanya diubah sesudahnya.
3. **Pengujinya** 5-8 orang yang belum pernah melihat gamenya, 16+ untuk Moderate dan 18+ untuk Restricted. Paling sedikit dua orang main sendirian dan satu kelompok main bersama. Owner sendiri tidak dihitung.
4. **Owner yang memandu ujinya** dengan lembar itu. Beri tahu isinya, dan mereka boleh berhenti kapan saja. Merekam hanya dengan izin. Nama, umur, dan kontak tidak dicatat: pakai "Penguji A".
5. **Masukkan jawabannya apa adanya** ke `HASIL.md`, dari foto lembar atau pesan owner. Sel yang tidak dijawab dibiarkan kosong dan ditanyakan ke owner.
6. **Hitung**, dan hasilnya tertulis di PLAYTEST.md:

   ```text
   python "<PLUGIN>/skills/horor/scripts/gerbang.py" hitung .
   ```

7. Skrip juga mengubah baris `Uji seram:` di STATUS.md: `belum`, `menunggu penguji`, `belum lulus`, atau `lulus`. Jangan mengubahnya dengan tangan.

## Lulus kalau semuanya terpenuhi

| Ukuran | Batas awal |
| --- | --- |
| Penguji baru | Paling sedikit 5 orang |
| Takut 6 atau lebih di salah satu puncak yang direncanakan | Paling sedikit 4 dari 5 |
| Ingin melanjutkan ke bab berikutnya | Paling sedikit 4 dari 5 |
| Bisa menjelaskan paling sedikit satu aturan monster | Lebih dari separuh |
| Berhenti karena bingung, kesal, atau pusing | Paling banyak 1 orang |
| Sendirian dan bersama | Dua-duanya punya paling sedikit satu orang yang merasa takut |

Untuk 6-8 orang, "4 dari 5" berarti 80% dibulatkan ke atas. Ini batas kerja, bukan standar industri. Laporkan jumlah orang, bukan hanya persen.

| Hasil | Yang dikerjakan |
| --- | --- |
| **Lulus** | Catat tanggalnya, lalu lanjut ke tahap 3 |
| **Belum lulus** | Perbaiki penyebab terbesar, lalu uji ke **orang baru**, karena kejutan hanya baru satu kali. Penguji lama masih boleh mencoba bab yang belum mereka lihat |
| **Dua putaran belum lulus** | Berhenti dan usulkan perubahan ide, monster, atau pembukanya. Jangan hanya menambah kejutan |
| **Penguji kurang dari 5** | Ditulis "belum cukup terbukti", dan gerbang belum lulus |

## Mencari penguji

Bantu owner dengan pesan ajakan dari `lembar.html`: teman, rekan kerja, atau saudara yang cukup umur. Orang yang tidak suka horor juga berguna. DEV tetap privat: undang mereka sebagai penguji di Roblox, atau pinjamkan HP dan komputer owner. Penguji butuh akun yang sudah cek umur, jadi tanyakan itu sebelum harinya.

## Setiap bab di tahap 4

Dicoba paling sedikit satu orang yang belum melihat bab itu, dengan lembar yang sama. Catat di PLAYTEST.md, tanpa hitungan lulus.

## Sebelum siap publik

Paling sedikit **5 orang menamatkan seluruh cerita untuk pertama kali**, dalam satu atau beberapa malam. Penguji 10-15 menit pertama boleh ikut, asal belum pernah melihat kelanjutannya. Waktu tengahnya 1,5 jam atau lebih. Catat di bab mana orang berhenti dan alasannya, di `docs/studio/uji-seram/TAMAT.md`. Perintah ini membuat tabel kosongnya, lalu menghitungnya setelah diisi:

```text
python "<PLUGIN>/skills/horor/scripts/gerbang.py" tamat .
```
