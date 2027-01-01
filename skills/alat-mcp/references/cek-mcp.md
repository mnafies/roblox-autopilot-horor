# Pastikan MCP ada dulu

Di awal `ide` dan `rombak`, setelah cek superpowers dan sebelum pertanyaan pertama:

1. Cek semua MCP di tabel. Status "Connected" belum cukup, karena servernya bisa hidup walaupun aplikasinya tertutup. Buktikan dengan satu panggilan baca-saja ke tiap alat.
2. Tampilkan hasilnya dalam satu tabel: siap, aplikasinya belum dibuka, belum terdaftar, atau belum terpasang.
3. Kalau ada yang belum siap, berhenti dan minta owner membereskan semuanya dalam satu pesan, dengan perintah atau langkah klik yang tepat. Setelah MCP baru didaftarkan, minta owner membuka sesi baru, lalu cek ulang.
4. Jangan mengganti alat diam-diam, melewatinya, atau memakai CLI sebagai pengganti MCP. Kalau owner memilih melanjutkan tanpa satu alat, catat di KEPUTUSAN.md.

**`suara` berbeda dari yang lain.** Servernya ikut plugin, jadi tidak perlu didaftarkan. Yang belum tentu ada hanya mesin dan modelnya. Kalau `cek` menjawab `"siap": false`, sebutkan ke owner: gratis, sekali unduh sekitar 8,4 GB, tersimpan di komputer, dan berjalan tanpa internet. Setelah owner setuju, jalankan perintah di `cara`, di latar belakang. Ini tidak menahan `ide`, karena baru dipakai saat membuat suara. Tanpa `suara`, ucapan tetap bisa direkam orang dan efeknya dibuat di SoundCraft.

Ulangi cek ini di awal `buat` dan setiap sesi baru, cukup untuk alat yang dipakai tahap itu. Kalau MCP mati di tengah kerja, coba sambungkan sekali lagi, lalu kerjakan tugas lain yang tidak membutuhkannya.

## Panggilan baca-saja untuk pembuktian

| Alat | Panggilan |
| --- | --- |
| `Roblox_Studio` | `list_roblox_studios`, lalu `get_studio_state` |
| `blender` | `get_objects_summary` |
| `figcraft`, `vectorcraft`, `photocraft`, `effectcraft`, `materialcraft`, `texturecraft` | `agent_folders`, lalu daftar perintah (`list_commands` atau `command_list`) |
| `soundcraft` | `inspect_session` |
| `filmcraft` | `project_inspect` |
| `solidcraft` | `inspect_design` |
| `suara` (bawaan plugin) | `cek` |

Nama alat bisa berubah. Kalau tidak ada, baca daftar alat server itu dan pilih yang hanya membaca. Panggilan di tabel ini sudah diizinkan di `ide`, `cek`, dan `rombak`, jadi pakai ini supaya owner tidak ditanya satu per satu. Alat lain bertanya. Sebagian alat ditunda, jadi muat skemanya dulu lewat ToolSearch.

## Yang sudah dicoba dan berhasil

- EffectCraft membuat lembar 8x8 transparan 1024x1024. `run_script` di EffectCraft tidak tersedia selama akses foldernya dibatasi, jadi pakai `command_run` dan `command_batch`.
- FigCraft mengekspor prototipe HTML serta variabel tema.

- **Blender tanpa jendela:** add-on MCP-nya punya mode latar resmi. Jalankan `"<BLENDER_PATH>" --background <berkas>.blend --command blender_mcp` di latar belakang, dengan masukan kosong. Lokasi `BLENDER_PATH` ada di pengaturan MCP `blender`. Semua kerja tetap lewat MCP, dan memorinya lebih hemat. Kalau owner sedang membuka Blender sendiri, pakai yang itu. Di mode ini `bpy.ops` butuh `temp_override` dengan `active_object`.
- Di Blender tanpa jendela, `bpy.ops.export_scene.gltf` butuh `temp_override` dengan `window`, `active_object`, `object`, dan `selected_objects`, dan adegannya dipasang dulu ke jendela itu (`window.scene`). Operator mode edit tidak jalan, jadi buat UV lewat data mesh.
- **Jendela Studio tidak boleh diciutkan ke taskbar.** Dunia 3D di tangkapan layar jadi putih polos dan tangkapan mode Edit macet. Itu bukan cacat game. Minta owner membukanya lagi.
- **Tangkapan dan rekaman dari MCP Studio tidak menggambar `BillboardGui` dengan `AlwaysOnTop`**, termasuk tombol `ProximityPrompt` bawaan. Jangan menganggapnya rusak: periksa isinya lewat `PlayerGui.ProximityPrompts`, atau potret jendela Studio.
- "Reduce Motion" tidak bisa dinyalakan lewat skrip. Itu setelan Roblox milik pemain, jadi minta owner menyalakannya untuk uji itu.
- FigCraft bisa membuka beberapa berkas sekaligus. Cocokkan nama dengan `doc.list` dan selalu isi `document`, supaya desain lain milik owner tidak berubah.
- `execute_blender_code_for_cli` macet sampai batas waktu di Windows, jadi jangan dipakai.

Tetap buktikan dengan panggilan sungguhan di setiap komputer.

## Mendaftarkan lagi

Kalau `effectcraft`, `materialcraft`, atau `texturecraft` hilang, daftarkan lagi dengan persetujuan owner memakai pola ini. `AGENTS` adalah folder `ArtCraft\Agents` di Documents milik pengguna. Letaknya bisa dibaca dari `agent_folders` milik aplikasi Craft lain, karena Documents bisa berada di OneDrive:

```text
claude mcp add --scope user effectcraft -- "C:\Program Files\ArtCraft\EffectCraft\effectcraft-cli.exe" mcp --automation-read-root "AGENTS\EffectCraft" --automation-write-root "AGENTS\EffectCraft"
claude mcp add --scope user materialcraft -- "C:\Program Files\MaterialCraft\materialcraft-cli.exe" mcp --automation-read-root "AGENTS\MaterialCraft" --automation-write-root "AGENTS\MaterialCraft"
claude mcp add --scope user texturecraft -- "C:\Program Files\TextureCraft\texturecraft-cli.exe" mcp --automation-read-root "AGENTS\TextureCraft" --automation-write-root "AGENTS\TextureCraft"
```

Setelah mendaftar, minta owner membuka sesi baru, lalu cek ulang.
