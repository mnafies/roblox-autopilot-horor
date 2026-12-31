---
name: performa-game
description: Target FPS, memori, draw call, jatah aset, dan pilihan grafis Low, Medium, High.
user-invocable: false
---

# Performa: mulus sejak dirancang

Performa dirancang dari awal, bukan diperbaiki di akhir. Game harus tetap mulus di HP murah, karena banyak pemain memakainya.

**Target awal, disetel setelah diukur di perangkat asli**

| Ukuran | Target |
| --- | --- |
| FPS | 60 di PC dan HP menengah, tidak pernah lama di bawah 30 di HP murah |
| Draw call | Di bawah 1.000 di tempat paling ramai |
| Segitiga di layar | Di bawah 1.000.000 |
| Memori di HP murah | Di bawah 1 GB, dan tidak terus naik selama bermain |
| Klik Play sampai bisa bergerak | Di bawah 15 detik |

**Cara merancangnya**

- Tulis jatah tiap map dan tiap aset di TDD.md sebelum membuatnya. Yang melebihi jatah diringankan sebelum diunggah.
- Pakai Instance Streaming, mesh yang dipakai berulang, tekstur bersama, dan bayangan hanya untuk benda besar.
- Kerja berat dihitung bertahap atau berdasarkan kejadian, bukan setiap frame. Efek dan suara dipakai ulang, bukan dibuat dan dihapus terus.
- Uji di keadaan terburuk: server penuh, tempat paling ramai, dan efek terbesar bersamaan. Ulangi setelah 30 menit bermain untuk mencari kebocoran memori.
- Ukur di akhir tiap tahap dan catat angkanya di STATUS.md. Penurunan yang jelas diperbaiki sebelum menambah konten.
- **Emulator HP di Studio hanya untuk ukuran layar dan sentuhan. FPS dan memorinya tidak mewakili HP asli.** Minta owner mencoba game DEV di HP saat prototipe siap dan saat review akhir, dengan angka FPS dan memori yang mudah owner foto. Tanyakan HP apa yang owner punya di langkah A.

Pilihan Low, Medium, dan High yang dilihat pemain ada di [pilihan-grafis](references/pilihan-grafis.md). Teknik mengukur dan memperbaiki ada di `roblox-performance`.
