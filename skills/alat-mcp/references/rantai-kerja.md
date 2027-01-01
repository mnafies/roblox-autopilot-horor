# Rantai kerja: semua alat saling menyambung

**0. Satu tema untuk semua.** Warna, jarak, sudut, dan ukuran huruf dari ART.md dibuat sebagai variabel di FigCraft, lalu diekspor ke `art-source/theme/theme.json`. Modul tema Luau, warna VectorCraft, material Blender, dan efek EffectCraft semuanya mengambil nilai dari berkas itu. Mengganti warna cukup di satu tempat.

Cara yang terbukti: `variable.export` di FigCraft (format json), lalu `python "<PLUGIN>/kit/dari_figcraft.py" <variables.json> <theme.json>`, lalu `python "<PLUGIN>/kit/pasang.py" <folder game> --tema`. Koleksi variabelnya bernama `dasar`, `peran`, `jarak`, `sudut`, dan `huruf`. Supaya ikon, efek, dan benda ikut berubah, gambar ikon dan lembar efek dibuat putih atau abu-abu, dan warnanya diberi kode dari `Theme`. Ujinya: ganti satu warna di FigCraft, lalu bandingkan foto sebelum dan sesudah di Studio.

**1. UI, HUD, dan ikon**

1. VectorCraft: semua ikon dalam satu berkas, satu artboard per ikon, dengan ukuran, ketebalan, dan sudut yang sama. Periksa pada 24 dan 48 piksel. Ikon satu warna dibuat putih supaya bisa diwarnai di game.
2. FigCraft: impor ikon sebagai SVG. Buat komponen dengan semua keadaan: biasa, ditekan, dipilih gamepad, terkunci, dan nonaktif. Pakai auto layout dan hanya huruf yang tersedia di Roblox.
3. FigCraft: susun semua layar untuk HP, PC, dan TV, hubungkan alurnya, lalu `file.exportPrototypeHtml`. Berkas HTML ini yang owner klik di langkah B (putaran 2) dan C.
4. Setelah disetujui, baca ukuran dan susunannya dengan `design_context`, lalu bangun sebagai `ScreenGui` asli di Luau. **Jangan menempel gambar satu layar penuh.** Yang menjadi gambar hanya ikon dan hiasan. Teks, tombol, dan panel tetap asli supaya bisa diterjemahkan, diperbesar, dan disesuaikan pemain.
5. Studio: ambil tangkapan layar pada ukuran yang sama dan bandingkan dengan desain FigCraft. Perbaiki bedanya. Periksa juga HP mendatar dan tegak di simulator: kartu yang pas di PC bisa menimpa daftar misi atau menutupi tokoh di sana. Di simulator HP, mainkan dengan ketukan (`user_mouse_input`), bukan `user_keyboard_input`. Menekan tombol keyboard, atau berpindah jendela di komputer, membuat HUD menampilkan tombol keyboard seperti Q dan F. Sebelum memotret, ketuk layar sekali dan pastikan `UserInputService.PreferredInput` bernilai `Touch`.

**2. Model 3D**

1. SolidCraft untuk bagian presisi bila perlu, lalu Blender untuk bentuk utama, tepi yang menangkap cahaya, skala R15, UV, dan jumlah segitiga.
2. Bagian berwarna polos cukup dipisah per warna di Blender, tanpa tekstur. MaterialCraft dan TextureCraft dipakai hanya kalau permukaannya memang butuh, misalnya kayu, batu, atau sisik.
3. Gambar pada poster dan papan dari VectorCraft. Tulisannya teks asli di Studio, supaya ikut diterjemahkan.
4. Render di Blender, periksa dengan daftar "Lulus kalau" di art-bible, dan bandingkan dengan rancangan game itu. Setelah lulus, unggah ke Studio dan foto di samping avatar R15, dalam cahaya tempatnya. Sisi teduh benda berwarna hangat bisa tampak kehijauan karena cahaya langit. `PointLight` kecil sewarna bendanya memperbaikinya.

**3. Efek dan momen yang diingat**

1. EffectCraft membuat lembar animasi transparan 8x8 atau 4x4, paling besar 1024x1024, dengan jarak kosong di tiap kotak. Pakai `render_frame` dengan `times`, `columns`, dan `transparent`.
2. Blender membuat bentuk 3D efeknya, `suara` atau SoundCraft membuat bunyinya, lalu Studio menyatukan semuanya dengan kamera dan getaran.
3. Di kit, lembarnya masuk `GameConfig.effects.<nama>.sheet`. Kit memuat gambarnya di balik layar loading dan memutarnya di belakang tokoh, supaya pemain tidak tertutup. Buat lembarnya putih, karena warnanya dari tema.
4. Rekam dengan `video_capture` di Studio, lalu lihat bingkainya dengan `scripts/bingkai.cjs` dari skill ini. Skrip itu juga mengukur suara di rekaman. Setel sampai gambar dan suara jatuh tepat di momen kena. Foto diam tidak cukup: efek yang tidak muncul atau buram pada pemakaian pertama hanya ketahuan di rekaman.

**4. Gerak karakter.** Blender dengan rig R15, lalu ke Studio, dengan penanda waktu untuk suara dan efek. Lihat "R15 animation" di skill `roblox-asset-pipeline`.

**5. Audio.** `suara` membuat ucapan tokoh dan bunyi benda nyata. SoundCraft membuat suasana tiap daerah, lalu melapisi dan menyelesaikan keempat keadaan suara monster serta setiap kejutan dalam versi penuh dan lembut (`selera-audio`). `bounce_mix` melaporkan puncak dan LUFS, jadi pakai angka itu untuk menyamakan volume. Dengarkan lagi di dalam game bersama efeknya.

**6. Marketing**

1. Studio merekam permainan asli dan mengambil gambar adegan.
2. PhotoCraft merakit ikon game dan thumbnail dari gambar itu, dengan logo dari VectorCraft. Pakai satu berkas dengan data set untuk semua versinya.
3. FilmCraft memotong trailer, dengan logo bergerak dari EffectCraft dan musik dari SoundCraft.
