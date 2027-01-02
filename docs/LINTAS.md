# Satu game di Claude Code dan Codex

Panduan ini berasal dari 0.7.0. Untuk [Autopilot Studio 0.8.0](PUSAT.md) gunakan cabang feature/studio-command-center dan checkout yang sama pada kedua host.

Gunakan satu folder game, satu profil Windows dan satu sesi penulis. Kamu bisa pindah saat kuota habis tanpa memulai desain dari nol. Perpindahan dilakukan dari terminal owner. Jangan jalankan kedua aplikasi bersamaan untuk game itu.

## Pasang di Windows

Siapkan Git for Windows, Git LFS, Python 3.11 atau lebih baru dengan perintah `python`, dan Node.js dengan npm. Pilih identitas Git untuk commit game. Gunakan PowerShell. Lewati pemasangan aplikasi yang sudah ada. Masuk sendiri dengan akun dan paket yang sudah kamu miliki. Jangan aktifkan API, pembelian kuota, atau pengaturan izin penuh.

```powershell
winget install Anthropic.ClaudeCode
npm.cmd install -g @openai/codex@0.180.0
```

Buka PowerShell baru. Gunakan lokasi permanen yang kamu percayai. Jika repo privat, pastikan Git sudah punya akses. Lewati clone bila checkout cabang ini sudah ada dan sesuaikan variabel Plugin.

```powershell
$Plugin = Join-Path $HOME "horor-plugin"
git clone --branch feature/studio-command-center https://github.com/mnafies/roblox-autopilot-horor.git "$Plugin"
python --version
git lfs version
claude --version
codex.cmd --version
```

Claude bisa langsung memuat checkout lewat `--plugin-dir`. Hindari memuat dua versi plugin sekaligus. Untuk sesi Claude pasang Superpowers lewat `/plugin install superpowers@claude-plugins-official` bila belum ada. Instalasi marketplace Claude lama tetap dijelaskan di [README](../README.md).

Untuk Codex, buat marketplace lokal dan pasang satu plugin. Biarkan folder marketplace, Python dan checkout di tempatnya. Adapter merujuk langsung ke checkout. Jangan bagikan hasil build karena memuat jalur lokal.

```powershell
$Market = Join-Path $HOME ("horor-market-" + [guid]::NewGuid().ToString('N'))
python "$Plugin\codex\build.py" "$Market"
codex.cmd plugin marketplace add "$Market"
codex.cmd plugin add roblox-autopilot-horor@horor-local
codex.cmd plugin list
```

Periksa kode sebelum memberi kepercayaan pada checkout, proyek dan hook di `/hooks`. Pastikan PreToolUse untuk writer aktif. Biarkan sandbox dan pemeriksaan izin host berlaku. Jika akses baca checkout atau akses pencatatan lokal tertahan, tinjau permintaan spesifik atau hentikan produksi. Jangan menonaktifkan proteksi.

## Mulai game

Pada setiap PowerShell baru tetapkan kembali dua variabel ini. Ganti jalur Game sesuai foldermu.

```powershell
$Plugin = Join-Path $HOME "horor-plugin"
$Game = Join-Path $HOME "StasiunTerakhir"
```

**Game baru** memakai folder kosong di luar plugin. Jalankan sekali. Skrip membuat dokumen, repo, commit awal, instruksi kedua host dan pendaftaran dashboard.

```powershell
python "$Plugin\templat\siapkan.py" "$Game" --nama "Stasiun Terakhir"
Set-Location "$Game"
git log -1 --oneline
```

**Game lama** memakai folder Git asli dengan commit awal. Simpan cadangan dahulu dan hentikan agent. Jika belum ada `docs/studio/STATUS.md`, jalankan `python "$Plugin\templat\siapkan.py" "$Game" --hanya-dokumen` lalu gunakan alur rombak. Untuk game 0.6.0 cukup tambahkan instruksi Codex yang belum ada.

```powershell
Set-Location "$Game"
python "$Plugin\studio.py" attach
git status --short
```

Jika muncul `preserved`, satukan aturan owner dengan templat di `templat/isi` secara manual. Tinjau dan commit hanya file yang disetujui. Jangan menjalankan ulang inisialisasi game.

**Pilih satu host** untuk pembukaan pertama. Jalankan dari root game.

```powershell
python "$Plugin\studio.py" open claude
claude --plugin-dir "$Plugin"
```

Di Claude ketik `/roblox-autopilot-horor:ide Setiap malam, stasiun kosong mengumumkan nama orang yang akan hilang.` Jika mulai dari Codex, gunakan dua baris berikut sebagai pilihan awal.

```powershell
python "$Plugin\studio.py" open codex
codex.cmd
```

Di Codex tulis `Gunakan skill roblox-autopilot-horor:horor-ide. Setiap malam, stasiun kosong mengumumkan nama orang yang akan hilang.` Untuk proyek berjalan mulai dengan `horor-status`. Sepuluh akhiran sama di kedua host, yaitu ide, buat, revisi, rombak, status, cek, dashboard, uji, rilis dan update. Lihat [alur director](../skills/game-director/SKILL.md). Rilis hanya menyiapkan bahan. Owner mengendalikan publikasi.

## Saat kuota habis atau sesi terputus

1. Simpan DEV lokal dan hentikan Play, Script Sync yang sedang menulis, semua agent dan aplikasi AI lama. Jangan mengirim apa pun ke LIVE. Jika masih sempat, minta director mencatat tahap, keputusan, bukti dan `python "$Plugin\studio.py" checkpoint claude` (atau `codex`) sebelum berhenti. Checkpoint ini boleh terlewat jika kuota habis.
2. Dari terminal owner di folder game, periksa perubahan. Perintah ini juga berlaku setelah crash.

```powershell
git status --short
git diff --stat
git diff --cached --stat
python "$Plugin\studio.py" inspect
```

3. Cocokkan HEAD, branch, perubahan lokal, tugas aktif, bukti di `docs/studio/bukti`, persetujuan dan aset dengan pekerjaan terakhir. Jika `matches` salah, selidiki perubahan termasuk file yang diabaikan Git. Simpan salinan pekerjaan yang belum aman. Jangan reset. Setelah yakin semua penulis lama berhenti dan perubahan benar, salin nilai `confirmation` dari pemeriksaan tadi ke prompt berikut.

```powershell
$Konfirmasi = Read-Host "Tempel nilai confirmation setelah pemeriksaan"
python "$Plugin\studio.py" transfer codex --stopped "$Konfirmasi"
python "$Plugin\studio.py" inspect
```

4. Lanjut hanya jika `owner.platform` sudah benar dan `matches` benar. Jalankan `codex.cmd`, minta status lalu lanjutkan tugas valid. Setelah panggilan alat pertama periksa `owner.bound` dari terminal. Jika tetap salah, hentikan pekerjaan dan periksa hook. Untuk kembali, ulangi pemeriksaan dengan nilai baru dan ganti target menjadi `transfer claude`, lalu jalankan `claude --plugin-dir "$Plugin"`. Untuk sesi baru di host sama, transfer ke nama yang sama.
5. Untuk menutup akses sebelum mengganti game, hentikan semua penulis, periksa lagi dan gunakan `python "$Plugin\studio.py" release --stopped "$Konfirmasi"` dengan nilai baru. Ini hanya melepaskan kunci lokal. Gunakan `open` saat kembali jika disk tetap sama. Jika disk berubah gunakan prosedur transfer.

**Tugas macet.** `claimed` mencegah pengulangan. Cocokkan laporan pembuat dan hasil pemeriksa. Untuk tugas yang benar-benar ditinggalkan tanpa hasil, setelah menghentikan semua agent gunakan `python "$Plugin\dashboard\rencana.py" . --recover T01` dengan ID yang sesuai. Ini hanya menghapus klaim tugas tersebut. `reconcile` memerlukan keputusan director, termasuk bila bukti gagal atau kurang. Jangan tutup tugas dari status saja. `missing_evidence` menandai tugas selesai tanpa berkas bukti. Tinjau mutu bukti secara terpisah.

**Batas kunci.** SQLite di `~/.roblox-autopilot-horor/usage` mengatur satu penulis lokal untuk game yang diaktifkan. Kunci tidak kedaluwarsa otomatis. Jangan hapus basis data atau pindahkan folder. Hook tepercaya mengikat sesi pertama dari folder game, memeriksa identitas sebelum alat dan menolak konflik. Sesi anak yang melaporkan ID terpisah bisa tertahan. Hentikan delegasi itu dan pertahankan gerbang independen. Kunci tidak dapat mematikan proses lama, editor eksternal, host tanpa hook, komputer lain atau perintah langsung di luar alur ini. Nilai konfirmasi mengikat hasil pemeriksaan dan bukan bukti proses berhenti. Jangan serahkan terminal perpindahan ke agent.

Checkpoint memeriksa commit, indeks, file kerja Git dan file termasuk WAV lokal di docs/studio, src dan art-source. Direktori privat, blind dan cache Python yang diabaikan Git dikecualikan. Repo sangat besar bisa membuat pemeriksaan lambat. Tautan keluar proyek ditolak. Checkpoint menyimpan sidik data, tanpa menyalin file, percakapan atau perubahan Studio yang belum disimpan. Cadangan tetap diperlukan.

## Periksa alat lokal

Pakai hanya di Windows lokal. Mulai dengan daftar server yang sudah ada. Hindari pendaftaran ganda. Jika launcher Studio tersedia dan disetujui, daftarkan pada host yang belum memilikinya.

```powershell
Test-Path "$env:LOCALAPPDATA\Roblox\mcp.bat"
claude mcp add --scope user Roblox_Studio -- cmd.exe /c "$env:LOCALAPPDATA\Roblox\mcp.bat"
codex.cmd mcp add Roblox_Studio -- cmd.exe /c "$env:LOCALAPPDATA\Roblox\mcp.bat"
```

Lihat [daftar executable Blender dan ArtCraft](../README.md#sebelas-mcp). Untuk Codex ganti awalan `claude mcp add --scope user` dengan `codex.cmd mcp add` dan pertahankan nama, pemisah `--`, executable dan argumen yang benar untuk komputer itu. Batasi folder baca/tulis ke folder aset yang disetujui. Tambahkan hanya integrasi yang kamu percaya. Hindari memasukkan kredensial ke perintah. `suara` sudah dibundel. Periksa dengan perintah sesuai host berikut dari root game.

```powershell
codex.cmd mcp list --json | python "$Plugin\studio.py" doctor codex --local --listing
claude --plugin-dir "$Plugin" mcp list | python "$Plugin\studio.py" doctor claude --local --listing
```

Tanpa daftar gunakan `python "$Plugin\studio.py" doctor codex`. Hanya berikan `--local` saat benar-benar berada di komputer pemilik. Laporan mencatat nama yang dikenal, lokasi instalasi standar yang terdeteksi dan kapasitas komputer. Entri terdaftar bisa saja belum tersambung. `live_mcp_verified` sengaja kosong. Verifikasi dengan alur cek dan [pemeriksaan baca-saja](../skills/alat-mcp/references/cek-mcp.md) sebelum produksi. Selesaikan prasyarat sebelum ide atau rombak. Tanpa koneksi lokal resmi jangan menganggap Codex cloud atau ChatGPT dapat memakai Studio, berkas, GPU, atau MCP Windows. Batasi kegiatan jarak jauh pada tinjauan salinan yang disetujui.

Gunakan [panduan suara](SINEMA.md) untuk model dan lisensi VoxCPM2, profil id-ID dan en-US, take yang telah disetujui, uji buta penutur asli dan playback. Gunakan mode lokal hemat RAM untuk mesin 16 GB. Script Sync harus cocok dengan ID DEV privat di STATUS. Hentikan jika ada konflik LIVE. Build, review independen, uji manusia, penilaian suara, uji HP dan multipemain tetap diperlukan sebelum siap rilis. Bab contoh tetap menjadi patokan seluruh kampanye.

## Pemakaian dan biaya

[Aturan efisiensi](EFISIENSI.md) tetap berlaku. Pada `docs/studio/EFISIENSI.json`, billing, batas token, cadangan token dan harga per model di tingkat atas berlaku untuk Claude. Untuk Codex tambahkan properti berikut dalam objek yang sama jika belum ada.

```json
"codex": {"billing":"unknown","monthly_tokens":0,"reserve_tokens":0,"idr_per_million":{}}
```

Gunakan kategori `subscription`, `api` atau `unknown` sesuai sumber. Tanpa batas (0) tidak ada pemblokiran dari batas itu. Jika batas positif, pemakaian dan cadangan wajib tersedia. Tetapkan anggaran bersama sesuai kemampuan owner (sekitar Rp300.000–700.000 per bulan), pengeluaran aktual bulan UTC beserta cadangan rupiah. Jadwal memakai nilai terbesar antara pengeluaran yang dilaporkan dan estimasi API yang tersedia. Estimasi membutuhkan tarif per sejuta token untuk semua model API (masuk tanpa cache, keluar, baca cache, tulis cache). Jangan ubah harga atau kuota menjadi izin belanja.

Claude membaca hitungan yang dilaporkan melalui hook sesi lokal. Untuk Codex gunakan hanya file JSONL lengkap dari satu eksekusi `codex exec --json` yang sudah disetujui. File mentah bisa mengandung pesan privat. Simpan di luar repo. Gunakan ID unik yang sama setiap mengimpor ulang eksekusi itu. Isi nama model aktual dan bulan pemakaian UTC. Contoh berikut tidak memanggil model.

```powershell
$File = Read-Host "Jalur JSONL lokal"
$Model = Read-Host "Model"
$Bulan = Read-Host "Bulan UTC YYYY-MM"
Get-Content -Encoding utf8 -LiteralPath "$File" | python "$Plugin\studio.py" import-codex sesi-001 --model "$Model" --month "$Bulan"
python "$Plugin\dashboard\rencana.py" . --usage
```

Importir menghitung `turn.completed.usage` sekali per thread, ID eksekusi dan urutan giliran. Input Codex sudah mencakup cache baca. Tulis cache tidak dilaporkan. Total di dashboard hanya yang teramati per platform. Angka tidak menunjukkan sisa kuota langganan, biaya aktual, atau penggunaan Codex interaktif. Jangan menganggap batas proyek sebagai jaminan pembatasan tagihan. Ledger per folder lokal tidak menjumlahkan game lain.

## Perbarui dan pulihkan

Saat semua agent berhenti, lepaskan kunci sesuai langkah di atas. Pastikan checkout plugin bersih. Periksa sumber baru sebelum mengaktifkannya.

```powershell
git -C "$Plugin" pull --ff-only
codex.cmd plugin remove roblox-autopilot-horor@horor-local
codex.cmd plugin marketplace remove horor-local
```

Ulangi blok marketplace dengan folder baru, tinjau kembali hook dan jalankan `attach` untuk memeriksa konflik templat. Mulai ulang aplikasi. Jika `horor-status` tidak ditemukan, periksa `codex.cmd plugin list`, jalur checkout, versi CLI dan kepercayaan folder. Jika pemeriksaan Git gagal, periksa commit awal, tautan folder dan root game. Jika sidik berubah selama perpindahan, hentikan penulis yang tersisa dan periksa ulang dari awal.

## Kontrak teknis dan sumber resmi

| Bagian | Claude Code | Codex lokal |
| --- | --- | --- |
| Distribusi | [Plugin](https://code.claude.com/docs/en/plugins), [skills](https://code.claude.com/docs/en/skills), [CLAUDE.md](https://code.claude.com/docs/en/memory) | [Marketplace lokal dan plugin](https://developers.openai.com/codex/plugins/), [skills](https://developers.openai.com/codex/skills/), [AGENTS.md](https://learn.chatgpt.com/docs/agent-configuration/agents-md) |
| Tim | [Agent Markdown](https://code.claude.com/docs/en/sub-agents) dan [model](https://code.claude.com/docs/en/model-config), dispatch otomatis untuk tugas bertanda | [Agent TOML proyek](https://developers.openai.com/codex/subagents/) dan [model](https://developers.openai.com/codex/models/) warisan host, klaim eksplisit sebelum delegasi |
| Alat dan izin | [MCP](https://code.claude.com/docs/en/mcp), [hook](https://code.claude.com/docs/en/hooks), [izin](https://code.claude.com/docs/en/permissions) dan [sandbox](https://code.claude.com/docs/en/sandboxing) | [MCP](https://developers.openai.com/codex/mcp/), [hook](https://developers.openai.com/codex/hooks/) dan [izin](https://developers.openai.com/codex/permissions/) host. Aturan allow Claude tidak disalin |
| Pengukuran | [Pemakaian](https://code.claude.com/docs/en/monitoring-usage), hook Stop dan SubagentStop | [Eksekusi noninteraktif](https://developers.openai.com/codex/noninteractive/) dengan impor eksplisit |
| Instalasi dan pemulihan sesi | [Instalasi](https://code.claude.com/docs/en/quickstart) dan [CLI](https://code.claude.com/docs/en/cli-reference) | [Windows](https://developers.openai.com/codex/windows/) dan [CLI](https://developers.openai.com/codex/cli/reference/). Riwayat native hanya pada host asal |

[Adapter Codex](../codex/ADAPTER.md) mengarahkan sepuluh skill ke director, referensi, peran dan skrip yang sama. Langkah tanya Codex mengikuti protokol director mandiri. Superpowers tetap wajib di Claude. Klaim Codex memeriksa tahap, persetujuan, peran, kapasitas, ketergantungan dan bukti melalui scheduler Python. TOML sendiri tidak memaksakan isolasi akses. Jika izin untuk reviewer independen tidak dapat dijamin, tahan gerbang.

Untuk mengulang pemeriksaan native dari root plugin, gunakan `python tests/native_codex.py` dengan Codex di PATH atau sertakan jalur lengkap codex.exe sebagai argumen. Tes memasang dan melepas plugin pada CODEX_HOME sementara tanpa menjalankan model. Untuk Claude jalankan `claude plugin validate --strict .`.

**Bukti pengembangan** mencakup instalasi lokal Codex CLI 0.180.0 dan penemuan sepuluh skill, PreToolUse serta lima alat suara melalui app-server, dan validasi manifest Claude Code 2.1.358. [Tes perpindahan](../tests/test_cross_platform.py) menjalankan Git, Python, hook dan SQLite lokal dengan peristiwa host sintetis. Delegasi model langsung, pemblokiran oleh host saat berinteraksi, otomasi UI, playback DEV, HP fisik dan server multipemain belum diverifikasi di kedua host.
