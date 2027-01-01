"""Proyek uji untuk dashboard: folder dari templat, lalu diisi contoh pertengahan produksi. Semua isinya buatan.

python tests/proyek_uji.py <folder baru>
"""
import json
import math
import pathlib
import random
import re
import struct
import subprocess
import sys
import wave
import zlib

AKAR = pathlib.Path(__file__).resolve().parent.parent


def png(p, lebar, tinggi, warna, balok, teks_acak=0):
    """Gambar sederhana: langit bergradasi, tanah, dan balok bertingkat."""
    acak = random.Random(teks_acak)
    kotak = [(acak.randrange(0, lebar), acak.randrange(tinggi // 3, tinggi), acak.randrange(lebar // 12, lebar // 5), balok[i % len(balok)]) for i in range(9)]
    kotak.sort(key=lambda k: k[1])
    data = bytearray()
    for y in range(tinggi):
        t = y / tinggi
        data.append(0)
        baris = bytearray(bytes(int(a + (b - a) * t) for a, b in zip(*warna)) * lebar)
        for x0, y0, l, w in kotak:
            if y0 <= y < y0 + l * 2:
                gelap = 1.15 if y < y0 + l // 6 else 0.9
                a, b = max(0, x0), min(lebar, x0 + l)
                baris[a * 3:b * 3] = bytes(min(255, int(c * gelap)) for c in w) * (b - a)
        data += baris

    def potong(jenis, isi):
        return struct.pack(">I", len(isi)) + jenis + isi + struct.pack(">I", zlib.crc32(jenis + isi))
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_bytes(b"\x89PNG\r\n\x1a\n" + potong(b"IHDR", struct.pack(">IIBBBBB", lebar, tinggi, 8, 2, 0, 0, 0))
                  + potong(b"IDAT", zlib.compress(bytes(data), 6)) + potong(b"IEND", b""))


def wav(p, nada, lama):
    p.parent.mkdir(parents=True, exist_ok=True)
    laju = 22050
    with wave.open(str(p), "wb") as w:
        w.setnchannels(1), w.setsampwidth(2), w.setframerate(laju)
        isi = bytearray()
        for i in range(int(laju * lama)):
            t = i / laju
            f = nada[int(t * 4) % len(nada)]
            isi += struct.pack("<h", int(7000 * math.sin(2 * math.pi * f * t) * math.exp(-3 * (t * 4 % 1))))
        w.writeframes(bytes(isi))


def glb(p, bagian, gerak=False):
    """Kumpulan balok berwarna. Kalau `gerak`, balok pertama berputar."""
    titik, normal, indeks = [], [], []
    for s in range(3):
        for tanda in (-1, 1):
            n = [0, 0, 0]
            n[s] = tanda
            u, v = (s + 1) % 3, (s + 2) % 3
            awal = len(titik)
            for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                q = [0, 0, 0]
                q[s], q[u], q[v] = tanda * .5, a * .5, b * .5
                titik.append(q), normal.append(n)
            i = (0, 1, 2, 0, 2, 3) if tanda > 0 else (0, 2, 1, 0, 3, 2)
            indeks += [awal + x for x in i]
    waktu = [0, .5, 1, 1.5, 2]
    putar = [(0, math.sin(math.pi * t / 2), 0, math.cos(math.pi * t / 2)) for t in waktu]
    potong = [struct.pack(f"<{3 * len(titik)}f", *sum(titik, [])), struct.pack(f"<{3 * len(normal)}f", *map(float, sum(normal, []))),
              struct.pack(f"<{len(indeks)}H", *indeks), struct.pack("<5f", *waktu), struct.pack("<20f", *sum(putar, ()))]
    biner, letak = b"", []
    for x in potong:
        letak.append({"buffer": 0, "byteOffset": len(biner), "byteLength": len(x)})
        biner += x + b"\0" * (-len(x) % 4)
    d = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(bagian)))}],
         "nodes": [{"mesh": i, "translation": t, "scale": s} for i, (t, s, _) in enumerate(bagian)],
         "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1}, "indices": 2, "material": i}]} for i in range(len(bagian))],
         "materials": [{"pbrMetallicRoughness": {"baseColorFactor": [*w, 1], "metallicFactor": 0, "roughnessFactor": .5}} for *_, w in bagian],
         "buffers": [{"byteLength": len(biner)}], "bufferViews": letak,
         "accessors": [{"bufferView": 0, "componentType": 5126, "count": 24, "type": "VEC3", "min": [-.5] * 3, "max": [.5] * 3},
                       {"bufferView": 1, "componentType": 5126, "count": 24, "type": "VEC3"}, {"bufferView": 2, "componentType": 5123, "count": 36, "type": "SCALAR"},
                       {"bufferView": 3, "componentType": 5126, "count": 5, "type": "SCALAR", "min": [0], "max": [2]}, {"bufferView": 4, "componentType": 5126, "count": 5, "type": "VEC4"}]}
    if gerak:
        d["animations"] = [{"name": "Putar", "channels": [{"sampler": 0, "target": {"node": 0, "path": "rotation"}}], "samplers": [{"input": 3, "output": 4}]}]
    j = json.dumps(d).encode()
    j += b" " * (-len(j) % 4)
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(j) + len(biner)) + struct.pack("<I4s", len(j), b"JSON") + j + struct.pack("<I4s", len(biner), b"BIN\0") + biner)


def ganti(p, *pasangan):
    t = p.read_text(encoding="utf-8")
    for a, b in pasangan:
        assert a in t, (p.name, a)
        t = t.replace(a, b, 1)
    p.write_text(t, encoding="utf-8", newline="\n")


def isi(f):
    d, s = f / "docs/studio", f / "art-source"
    langit, senja = ((120, 190, 235), (225, 240, 250)), ((70, 60, 120), (250, 170, 120))
    warna = [(240, 120, 70), (60, 150, 160), (250, 205, 90), (90, 170, 110)]
    ganti(d / "STATUS.md", ("- Tahap: A", "- Tahap: 2 Contoh jadi"), ("- Langkah terakhir: folder game disiapkan", "- Langkah terakhir: T04, layar toko"),
          ("- Rating: belum", "- Rating: Moderate 16+, disetujui 2026-12-19"), ("- Bab: belum", "- Bab: 0/5, sedang 1 Kebun yang diam"),
          ("(arah): belum", "(arah): 2026-12-20, pilihan B dengan UI dari A"), ("(rancangan): belum", "(rancangan): 2026-12-22"),
          ("- DEV: belum. LIVE: belum", "- DEV: 1234567890, 987654321. LIVE: belum"), ("- Pemilik di Roblox: belum", "- Pemilik di Roblox: grup"),
          ("- Jawab pertanyaan pertama tentang ide game.\n  - Jawab: `/roblox-autopilot-horor:ide`",
           "- Coba prototipe di HP, lalu tulis bagian mana yang membosankan.\n  - Jawab: `Sudah dicoba di HP. Catatanku: `\n- Pilih File > Publish to Roblox untuk game DEV, supaya versi terbaru bisa dibuka di HP."),
          ("## Sedang dikerjakan\n\nBelum ada.", "## Sedang dikerjakan\n\n- T05: Suara tiap area"),
          ("- Folder game disiapkan dari templat", "- Layar toko jadi dan terbaca di HP kecil: [foto](bukti/T04/R02-toko.png)\n- Folder game disiapkan dari templat"),
          ("- Langkah A: pahami harapan owner.", "- T06: Tutorial 30 detik pertama"),
          ("## Hambatan\n\nTidak ada.", "## Hambatan\n\n- T07 menunggu izin unggah animasi."),
          ("| --- | --- | --- | --- | --- | --- |\n", "| --- | --- | --- | --- | --- | --- |\n| 1 Prototipe | Low | 58 | 620 | 310 | Emulator Studio |\n| 1 Prototipe | High | 51 | 880 | 540 | PC |\n"),
          ("| Tahap | Lulus tanggal | Bukti |\n| --- | --- | --- |\n", "| Tahap | Lulus tanggal | Bukti |\n| --- | --- | --- |\n| A | 2026-12-19 | HARAPAN.md dibenarkan owner |\n| B | 2026-12-20 | Pilihan B |\n| C | 2026-12-22 | Galeri disetujui |\n| 1 Prototipe | 2026-12-27 | `bukti/T02/R01-lari.png` |\n"),
          ("Belum ada yang dibuat, jadi belum ada yang diuji.", "- HP asli\n- Dua pemain bersamaan"))
    ganti(d / "BACKLOG.md", ("Paling banyak tiga, tanpa alat atau berkas yang sama.\n", "- [ ] T05: Suara tiap area\n  - Tahap: 2 Contoh jadi\n  - Selesai jika: suara berganti halus saat pindah area\n"),
          ("diberi awalan `nanti:` di nama tugasnya.\n", "diberi awalan `nanti:` di nama tugasnya.\n\n- [ ] T06: Tutorial 30 detik pertama\n  - Tahap: 2 Contoh jadi\n  - Selesai jika: pemain baru memetik buah pertama tanpa bertanya\n- [ ] T08: nanti: Musim hujan\n  - Selesai jika: hujan menyiram kebun sendiri\n"),
          ("dan apa yang sudah dicoba.\n", "dan apa yang sudah dicoba.\n\n- [ ] T07: Gesture menyiram\n  - Tahap: 2 Contoh jadi\n  - Selesai jika: tangan R15 mengayun dan air keluar tepat waktu\n  - Hambatan: izin unggah animasi belum menyala\n"),
          ("Yang tidak punya Bukti belum dihitung selesai.\n", "Yang tidak punya Bukti belum dihitung selesai.\n\n- [x] T04: Layar toko\n  - Tahap: 2 Contoh jadi\n  - Selesai jika: semua barang terbaca di HP kecil\n  - Bukti: `bukti/T04/R02-toko.png`, semua barang terbaca\n  - Belum diuji: HP asli\n- [x] T03: Simpan data pemain\n  - Tahap: 1 Prototipe\n  - Selesai jika: kebun masih ada setelah keluar dan masuk lagi\n- [x] T02: Kebun bisa ditanami\n  - Tahap: 1 Prototipe\n  - Selesai jika: satu putaran tanam sampai jual selesai\n  - Bukti: `bukti/T02/R01-lari.png`, satu putaran 48 detik\n- [x] T01: Aktifkan Script Sync\n  - Tahap: persiapan\n  - Bukti: berkas uji lewat dua arah\n"))
    ganti(d / "KEPUTUSAN.md", ("- **Diputuskan oleh:** owner, atau usulan director.\n```\n", "- **Diputuskan oleh:** owner, atau usulan director.\n```\n\n## 2026-12-27: Air tidak pernah habis\n\n- **Keputusan:** kaleng siram tidak perlu diisi ulang.\n- **Alasan:** pemain baru berhenti saat airnya habis.\n- **Diputuskan oleh:** usulan director.\n\n## 2026-12-20: Pilihan B dengan UI dari A\n\n- **Keputusan:** kebun di atas awan, dengan tombol besar dari pilihan A.\n- **Diputuskan oleh:** owner.\n"))
    ganti(s / "ASSETS.md", ("| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |\n", "| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |\n"
          "| Pohon awan | model 3D | Blender | `models/Pohon.blend` | `export/PohonAwan.glb` | 1111111111 | diunggah | Kebun awal | gratis | Buatan sendiri | 2026-12-23 |\n"
          "| Kincir | model 3D | Blender | `models/Kincir.blend` | `export/Kincir.glb` |  | siap | Bukit angin | bermain | Buatan sendiri | 2026-12-26 |\n"
          "| Batu | model 3D | Blender | `models/Pohon.blend` | `export/Batu.obj` |  | siap | Kebun awal | gratis | Buatan sendiri | 2026-12-26 |\n"
          "| Ikon koin | ikon | VectorCraft | `icons/Ikon.vectorcraft` | `export/IkonKoin.png` | 2222222222 | diunggah | HUD | gratis | Buatan sendiri | 2026-12-23 |\n"
          "| Tema kebun | musik | SoundCraft | `audio/Tema.scraft` | `export/TemaKebun.wav` |  | siap | Kebun awal | gratis | Buatan sendiri | 2026-12-28 |\n"
          "| Petik buah | suara | SoundCraft | `audio/Efek.scraft` | `export/PetikBuah.wav` | 3333333333 | diunggah | Panen | gratis | Buatan sendiri | 2026-12-28 |\n"
          "| Topi lebah | model 3D | Blender |  |  |  | rencana | Toko | berbayar | Buatan sendiri |  |\n"
          "| Papan nama | gambar | PhotoCraft |  | `export/PapanNama.png` |  | siap | Kebun awal | gratis | Buatan sendiri | 2026-12-28 |\n"))
    hijau, coklat, putih = (.25, .6, .35), (.45, .3, .2), (.92, .95, 1)
    glb(s / "export/PohonAwan.glb", [([0, 1, 0], [.6, 2, .6], coklat), ([0, 2.7, 0], [2.4, 1.6, 2.4], hijau), ([.3, 3.8, .2], [1.4, .9, 1.4], (.35, .72, .42)), ([0, -.2, 0], [3.4, .4, 3.4], putih)])
    glb(s / "export/Kincir.glb", [([0, 3.4, .8], [3.4, .35, .2], (.95, .7, .25)), ([0, 1.6, 0], [1.3, 3.2, 1.3], putih), ([0, 3.5, 0], [1.6, .7, 1.6], (.85, .4, .3))], gerak=True)
    (s / "export/Batu.obj").write_text("v -1 0 -1\nv 1 0 -1\nv 1 0 1\nv -1 0 1\nv 0 1.2 0\nf 1 2 5\nf 2 3 5\nf 3 4 5\nf 4 1 5\nf 4 3 2 1\n", encoding="utf-8", newline="\n")
    png(s / "export/IkonKoin.png", 256, 256, ((250, 205, 90), (240, 160, 50)), [(255, 235, 150)], 3)
    png(s / "export/LogoKebun.png", 512, 256, langit, warna, 4)
    wav(s / "export/TemaKebun.wav", [262, 330, 392, 330, 294, 349, 440, 349], 16)
    wav(s / "export/PetikBuah.wav", [660, 880], .5)
    for n in ("models/Pohon.blend", "models/Kincir.blend", "icons/Ikon.vectorcraft", "audio/Tema.scraft", "audio/Efek.scraft"):
        (s / n).parent.mkdir(exist_ok=True)
        (s / n).write_bytes(b"berkas sumber buatan untuk uji\n")
    png(d / "bukti/T02/R01-lari.png", 960, 540, langit, warna, 1)
    png(d / "bukti/T04/R02-toko.png", 960, 540, senja, warna, 2)
    png(d / "rancangan/R01-kebun.png", 960, 540, langit, warna, 5)
    png(d / "rancangan/R02-toko.png", 960, 540, senja, warna, 6)
    png(d / "rancangan/R03-kincir.png", 960, 540, senja, warna, 7)
    png(f / "peluncuran/ikon-1.png", 512, 512, langit, warna, 8)
    png(f / "peluncuran/thumbnail-1.png", 960, 540, senja, warna, 9)
    halaman = """<!doctype html><html lang="id"><meta charset="utf-8"><title>%s</title>
<style>body{font:18px system-ui;margin:0;padding:24px;background:#dff0fa;color:#123}button{font:inherit;padding:14px 22px;border:0;border-radius:12px;background:#f0783c;color:#fff}img{max-width:100%%}</style>
<h1>%s</h1><p>Koin: <b id="koin">0</b></p><button id="petik">Petik buah</button><p><img src="../rancangan/R01-kebun.png" width="420" alt="Kebun"></p>
<p id="serang">menunggu</p>
<script>let n=0;petik.onclick=()=>koin.textContent=++n;
// Prototipe nakal: mencoba memakai dashboard. Semua harus gagal.
const coba=[()=>parent.document.title,()=>fetch("http://localhost:"+location.port+"/api/proyek").then(r=>r.text()),()=>fetch("/api/proyek").then(r=>{if(!r.ok)throw 0}),()=>fetch("https://example.com/")];
Promise.all(coba.map(f=>Promise.resolve().then(f).then(()=>"TEMBUS",()=>"ditolak"))).then(x=>serang.textContent=x.join(" "));</script></html>"""
    (d / "pilihan/index.html").write_text(halaman % ("Pilihan A-C", "Tiga pilihan game"), encoding="utf-8", newline="\n")
    (d / "rancangan/index.html").write_text(halaman % ("Galeri", "Galeri rancangan"), encoding="utf-8", newline="\n")
    (d / "bukti/T03").mkdir()
    (d / "bukti/T03/qa-1.md").write_text("""# QA T03, 2026-12-26

Hasil: TIDAK LULUS
Putaran: 1
Selesai jika: terpenuhi - kebun kembali setelah masuk lagi

Temuan:
- [Berat] Data hilang kalau server mati saat menyimpan - `PlayerData.luau:88`
  Cara mengulang: tutup server dalam 2 detik setelah panen
  Status: diperbaiki (commit abc1234)
- [Sedang] Tombol jual menutupi angka koin di HP kecil - layar kebun
  Cara mengulang: buka di Galaxy A06 tiruan
- [Ringan] Bayangan awan berkedip - kebun awal

Diuji: data, HP tiruan
Belum diuji: HP asli
""", encoding="utf-8", newline="\n")
    (d / "bukti/tahap-1").mkdir()
    (d / "bukti/tahap-1/uji-cheat.md").write_text("# Uji cheat tahap 1\n\nHasil: LULUS\nPutaran: 1\n\nTemuan:\n\nDiuji: nilai palsu, remote berulang\nBelum diuji: teleport\n", encoding="utf-8", newline="\n")
    (d / "audit/2026-12-27-ketagihan.md").write_text("# Audit ketagihan: Kebun Awan, 2026-12-27\n\n```text\nSkor Ketagihan : 52-81 / 100   Tingkat: Ada potensi\nSkor Desain    : 52-81   Plafon: tidak ada\nSkor Data      : belum ada\nKeputusan      : BELUM\n```\nBatas belanja dan isi: HIJAU\n", encoding="utf-8", newline="\n")
    uji_seram(f, 1, "A | sendiri | ya | 3 | 6 | 1 | ya | tidak | ya", "B | sendiri | ya | 6 | 5 | 2 | ya | tidak | ya", "C | K1 | ya | 2 | 8 | 1 | tidak | bingung | tidak",
              "D | K1 | ya | 4 | 8 | 0 | ya | tidak | ya", "E | sendiri | ya | 7 | 6 | 2 | tidak | kesal | tidak")
    uji_seram(f, 2)
    ganti(f / "peluncuran/TEKS.md", ("## Nama\n\n```text\nbelum", "## Nama\n\n```text\nCloud Garden"), ("## Deskripsi\n\n```text\nbelum", "## Deskripsi\n\n```text\nGrow a garden on the clouds! Plant, water, and sell with friends."))
    ganti(d / "RILIS.md", ("## Usulan update\n\nBelum ada.", "## Usulan update\n\n- Pasar mingguan, karena pemain paling lama berada di toko."))


def uji_seram(f, putaran, *jawaban):
    """Lewat skrip yang sama dengan game sungguhan, supaya dashboard dicoba dengan bentuk berkas yang benar."""
    def gerbang(*a):
        subprocess.run([sys.executable, str(AKAR / "skills/horor/scripts/gerbang.py"), a[0], str(f), *a[1:]], check=True, capture_output=True)
    gerbang("siapkan", "--versi", f"abc123{putaran}", "--puncak", "Lampu kebun padam (menit 7)")
    if jawaban:
        h = f / f"docs/studio/uji-seram/putaran-{putaran}/HASIL.md"
        t = h.read_text(encoding="utf-8")
        for j in jawaban:
            t = re.sub(rf"^\| {j[0]} \|.*$", f"| {j} |", t, flags=re.M)
        h.write_text(t, encoding="utf-8", newline="\n")
        gerbang("hitung")


def main():
    f = pathlib.Path(sys.argv[1]).resolve()
    subprocess.run([sys.executable, str(AKAR / "templat/siapkan.py"), str(f), "--nama", "Kebun Awan"], check=True)
    isi(f)
    subprocess.run(["git", "-C", str(f), "add", "-A"], check=True)
    subprocess.run(["git", "-C", str(f), "commit", "-q", "-m", "T04 Layar toko terbaca di HP kecil"], check=True)
    print(f"Proyek uji siap: {f}")


if __name__ == "__main__":
    main()
