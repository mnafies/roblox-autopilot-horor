# Langkah A: brainstorming

Mulai hanya setelah gerbang di `game-director/SKILL.md` lulus.

## Pertanyaan pertama: rating

Sebelum pertanyaan lain, tanyakan rating game ini dengan bahasa sehari-hari, beserta saranmu. Penjelasan yang siap dipakai ada di `rating.md` milik skill `batas-dan-rating`, dan cukup disampaikan sekali.

- Sarannya **Moderate 16+**, kecuali ide owner memang butuh isi 18+.
- **Restricted 18+** dipilih: tanyakan apakah umur 18+ owner dan semua yang ikut membuat sudah terverifikasi di Roblox. Belum: tawarkan Moderate, atau tunggu.
- Tulis pilihan dan tanggalnya di HARAPAN.md dan baris `Rating:` di STATUS.md, lalu lanjut ke pertanyaan berikutnya.
- Kalau owner sudah menyebut ratingnya, jangan bertanya lagi. Cukup sebutkan akibatnya.

## Bertanya

- Pakai skill `superpowers:brainstorming` untuk cara bertanya: satu pertanyaan sekaligus, dimulai dari pertanyaan terbuka, dan tiap pertanyaan dibangun dari jawaban owner sebelumnya. **Superpowers wajib terpasang.** Perintah `ide` mengeceknya paling awal, sebelum pertanyaan pertama. Kalau belum ada, berhenti dan minta owner memasangnya dengan `/plugin install superpowers@claude-plugins-official`, lalu memuat ulang plugin atau membuka sesi baru. Jangan lanjut brainstorming tanpa skill itu, dan jangan menirunya.
- **Batas superpowers:** hanya dipakai di langkah A dan langkah Tanya milik `rombak`. Setelah itu kembali ke alur plugin ini. Jumlah pilihan, lokasi dokumen, dan urutan persetujuan mengikuti plugin ini. Jangan lanjut ke `superpowers:writing-plans`, dan jangan simpan rancangan di `docs/superpowers/`. Gambar dan mockup untuk langkah B boleh dibuat sebelum rancangan disetujui.
- Bertanya sampai jelas, tanpa jumlah tetap. **Jelas** berarti hal-hal berikut terjawab tanpa menebak:
  - Apa yang paling owner takuti dari ide ini?
  - Siapa tokohnya, dan kenapa ia tidak bisa pergi begitu saja?
  - Apa rahasia di balik kejadiannya, dan apa yang pemain rasakan saat mengetahuinya?
  - Hal menakutkan apa yang tidak boleh ada?
  - Tempat dan suasananya, serta game yang owner suka dan tidak suka beserta alasannya
  - Yang ingin owner jual
  - Ukuran rilis pertama
  - HP dan perangkat yang owner punya untuk mengetes
  - Yang akan membuat owner kecewa walaupun game-nya jadi
- **Sudah diputuskan, jangan ditanyakan:** horor cerita 1-4 orang yang bisa tamat sendirian, dari mata tokoh, badan R15, minimal 1,5 jam dalam 5-6 bab, 10-15 menit pertama dibuktikan dulu, cerita gratis sampai tamat, serta teks dan suara tokoh dalam bahasa Inggris dan Indonesia yang dipilih pemain di awal. Sebutkan ini sekali di awal, supaya owner tahu bentuk gamenya.
- Jangan tanyakan yang sudah terjawab, atau hal teknis yang bisa diputuskan sendiri. Sebutkan keputusan itu supaya owner bisa mengoreksi.
- **Beri tahu soal penguji sejak awal.** Di akhir tahap 2, owner perlu mengajak 5-8 orang yang belum pernah melihat gamenya dan sudah cek umur di Roblox. Bab berikutnya menunggu hasil mereka, jadi mulai memikirkan orangnya sekarang.
- Jawaban yang melanggar `batas-dan-rating` langsung dijawab dengan pengganti yang lebih kuat, tidak ditunda sampai rancangan.
- Beri pendapat sebagai ahli: tantang ide yang lemah dan tawarkan versi yang lebih kuat. Ide yang hanya berisi monster dan kejutan belum punya cerita: gali siapa yang kehilangan apa.
- Cek horor cerita yang sudah ada di Roblox, lalu sebutkan apa yang membuat game ini berbeda. Tokoh, cerita, monster, dan namanya tidak ditiru.
- **Pertanyaan berhenti lebih awal hanya kalau owner jelas menyuruh berhenti bertanya**, misalnya "cukup", "jangan tanya lagi", atau "sisanya terserah kamu". Sisanya lalu diisi dengan asumsi yang ditandai jelas.
  - Yang bukan perintah berhenti: permintaan tentang hasil atau jumlahnya ("buat 3 pilihan", "simpan progres"), jawaban yang panjang, dan kata "cukup" dalam arti lain ("paketnya cukup diambil lagi"). Catat permintaannya untuk langkah B, lalu ajukan pertanyaan berikutnya.
  - Kalau ragu, tetap bertanya.
- **Ringkasan harapan selalu harus disetujui owner sebelum langkah B, juga saat owner bilang cukup atau minta langsung dibuatkan.** Kirim ringkasan pendek yang memisahkan jawaban owner dari asumsimu, minta owner menyetujui atau mengoreksi, lalu akhiri giliran. Belum dijawab berarti belum disetujui. Kalau ada koreksi, perbaiki dan tunjukkan lagi.
- Setelah owner setuju, tulis tanggalnya di baris "Dibenarkan owner pada" di `docs/studio/HARAPAN.md`, lalu lanjut ke langkah B. Pilihan, rancangan, dan game jadi selalu dicocokkan dengan berkas ini.
- **Bisa dilanjutkan.** Simpan jawaban owner dan hasil tiap langkah segera. Kalau kuota habis di tengah jalan, memanggil `ide` atau `rombak` lagi melanjutkan dari langkah terakhir, tanpa mengulang pertanyaan atau gambar. Kalau folder sudah berisi game, tanyakan dulu maksud owner dan jangan menimpanya.

Simpan jawaban mentah ke `docs/studio/HARAPAN.md` dengan tanda "draf" sejak jawaban pertama, lalu catat langkah terakhir di STATUS.md.
