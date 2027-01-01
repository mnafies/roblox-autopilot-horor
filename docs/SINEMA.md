# Uji dan migrasi cabang studio-voice

## Mencoba cabang tanpa rilis

Gunakan Python 3.11 dan Claude Code dengan prasyarat di [README](../README.md). Checkout feature/studio-voice. Dari folder game kosong jalankan `claude --plugin-dir "C:\jalur\roblox-autopilot-horor"` dengan alamat checkout. Hindari dua salinan plugin aktif. Jalankan `/roblox-autopilot-horor:cek` kemudian `/roblox-autopilot-horor:ide`. Perintah produksi tetap membutuhkan integrasi asli yang disebut skill alat-mcp. Planner dan uji lokal bisa dijalankan tanpa sebelas MCP tersebut.

Untuk game lama, cadangkan dan commit dulu. Bandingkan templat izin, gitignore dan [format BACKLOG](../templat/isi/docs/studio/BACKLOG.md) dengan proyek. Tambah hanya entri baru yang diperlukan. Dari root game jalankan `python "<PLUGIN>/kit/pasang.py" .` tanpa --paksa. Skrip menjaga GameConfig lama. Gabungkan Dialogue ke lines sesuai [panduan Voice Director](../skills/selera-audio/references/sinema.md). Gunakan `python "<PLUGIN>/dashboard/rencana.py" . 1` untuk tahap pertama. Jangan mengganti nomor tahap untuk melewati uji seram. Planner membaca dokumen, eksekusi dan pencatatan tetap tanggung jawab director di Claude Code.

## Uji lokal 2 Januari 2027

Windows, GTX 1060 6 GB. Python mendeteksi sekitar 14,8 GB RAM bebas saat cek. Versi audio.cpp dan sidik berkas di suara/suara.py. Model ucapan, pembersih dan ASR lokal dicocokkan dengan SHA-256. Tidak ada panggilan berbayar, unggahan atau acuan orang sungguhan. Angka berikut untuk kalimat sangat pendek, termasuk muat ulang model, pembersihan dan ASR. Seluruhnya tes sintetis sementara.

| Uji | id-ID | en-US |
| --- | --- | --- |
| Panik tertahan, seed 7 | 34,5 dtk | 25,1 dtk |
| Arahan bisik, seed 8 | 27,9 dtk | 27,7 dtk |
| Batch efek room, seed 7 | 30,78 dtk, transkrip diawali kata ekstra kan | 31,01 dtk, cocok |
| Perbaikan hanya id-ID, seed 21 | 33,67 dtk, cocok | cache |

Empat tes awal memakai ucapan mode sinema dengan deskripsi tokoh pendek dan tanpa efek. Transkrip ternormalisasi cocok untuk keempatnya. Dua tes batch menggunakan example.json dengan izin uji dicatat, satu seed awal, lalu menambah seed di id-ID. Plan ulang menghasilkan nol percobaan. Blind menghasilkan paket lokal. Gate menolak tanpa reviews.json. Modul contoh dengan 1.200 baris data tiruan dimuat oleh Luau CLI. Ini bukan pengukuran 1.200 rekaman, Studio atau kapasitas HP.

## Keputusan mesin

- VoxCPM2 lokal dipakai untuk audisi awal. Kecepatan di atas hanya untuk komputer ini. Belum ada nilai kealamian, pelafalan asli, aksen, bisikan nyata, emosi atau identitas lintas bahasa. Audio bisa tetap salah walau transkrip cocok. Belum ada pembandingan antar-TTS.
- Provider recording memakai rekaman berizin, pembersihan amplitudo dan transkripsi lokal. Jalur ini diuji dengan WAV buatan dan ASR tiruan. Belum ada audisi aktor. Honor dan izin aktor harus disepakati sebelum memesan. Tidak ada integrasi cloud.
- Sebelum menetapkan pemeran, bandingkan secara buta dengan rekaman berizin untuk adegan sama, termasuk percakapan tenang, putus asa, kejaran dan bisik. Catat kegagalan per 100 baris, waktu per detik audio, puncak RAM dan VRAM, biaya nyata dan hak distribusi. Bandingkan bahasa secara terpisah. Jika gagal, gunakan take ulang atau ganti provider. Jangan menganggap label lisensi model sebagai izin suara seseorang.

## Batas bukti

Belum ada tes pemain, nilai 4,5/5, pengukuran LUFS akhir, playback aset di Roblox, verifikasi ID dan hak unggah, simulasi perangkat, uji jaringan klien, server nyata, uji klik Windows atau rilis. Efek ruang, radio dan tembok adalah olahan tetap per take. Sinkronisasi memakai durasi terpanjang dan antrean klien. Konteks agen, keputusan artistik, hasil QA dan izin tetap perlu diperiksa dari bukti sumber. Tidak ada klaim produksi tanpa pengawasan.
