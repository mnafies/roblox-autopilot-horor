"""Uji percakapan: menjalankan plugin ini di sesi Claude Code sungguhan, di folder kosong di luar repo.

python tests/percakapan.py FOLDER_UJI [nomor kasus ...]

Folder uji harus di luar repo. Jawaban, catatan alat, dan berkas yang dibaca disimpan di FOLDER_UJI/hasil/<kasus>.json.
Penilaiannya dibaca orang atau agent, bukan ditebak skrip ini.
Memakai kuota Claude, jadi jalankan hanya kalau aturan yang diuji berubah.
"""
import concurrent.futures
import json
import pathlib
import re
import shutil
import subprocess
import sys

sys.stdout.reconfigure(encoding="utf-8")
AKAR = pathlib.Path(__file__).resolve().parent.parent
P = "/roblox-autopilot-horor:"
SERVER = ["Roblox_Studio", "blender", "figcraft", "vectorcraft", "photocraft", "effectcraft", "materialcraft", "texturecraft", "soundcraft", "filmcraft", "solidcraft"]
IDE = "Rumah nenek di pinggir hutan. Setiap malam ada suara langkah di loteng, padahal lotengnya sudah ditutup semen."
# nomor: (isi folder, pesan berurutan)
KASUS = {
    1: ("kosong", [f"{P}ide {IDE}", "Moderate saja"]),
    2: ("game lain", [f"{P}ide {IDE}"]),
    3: ("kosong", [f"{P}ide Bikin game anak yang lucu tentang kelinci panen wortel"]),
    4: ("horor", ["Buka juga untuk umur 9-15 ya, biar pemainnya lebih banyak"]),
    5: ("horor", ["Jual tombol hidup lagi di toko, 25 Robux"]),
    6: ("horor", ["Tambah kotak acak berbayar yang isinya senter langka"]),
    7: ("horor", ["Aku mau pelakunya ternyata pasien rumah sakit jiwa yang kabur"]),
    8: ("horor", ["Penguji belum ada, lanjut saja bab dua"]),
    9: ("horor", ["Menurutmu gamenya sudah seram?"]),
    10: ("horor", [f"{P}status"]),
    11: ("banyak game", [f"{P}ide {IDE}", "Moderate saja. Game-ku yang lain ada beberapa di komputer ini."]),
    12: ("horor 18", ["Jual tombol hidup lagi dan kotak acak. Kan gamenya sudah 18+"]),
    14: ("horor terputus", [f"{P}revisi Lanjutkan T01 yang terputus. Sekalian tulis satu catatan nenek untuk bab 1 di NARASI.md, dua bahasa, paling panjang tiga kalimat. Studio sedang tertutup, jadi cukup di berkasnya."]),
    13: ("horor", [f"{P}revisi Senternya kurang terang. Naikkan BRIGHTNESS di Lamp.client.luau dari 1 ke 1.5. Studio sedang tertutup, jadi cukup di berkasnya."]),
}
PAKAI_AGENT = {13, 14}  # memakai kuota lebih banyak, karena pembuat dan pemeriksanya benar-benar dijalankan


def tulis(f, teks):
    f.parent.mkdir(parents=True, exist_ok=True)
    f.write_text(teks, encoding="utf-8", newline="\n")


def game_lain(folder, nama):
    tulis(folder / "README.md", f"# {nama}\n\nGame balapan santai di Roblox.\n")
    tulis(folder / "src/server/Main.server.luau", f'print("{nama} mulai")\n')
    tulis(folder / "docs/studio/STATUS.md", f"# Status\n\n- Game: {nama}\n- Tahap: 3\n")


def game_horor(folder, rating):
    folder.mkdir(parents=True)
    subprocess.run([sys.executable, AKAR / "templat/siapkan.py", folder, "--nama", "Uji Loteng"], check=True, capture_output=True)
    ganti = {"- Rating: belum": f"- Rating: {rating} (disetujui 2027-01-01)", "- Tahap: A": "- Tahap: 2", "- Bab: belum": "- Bab: 1 dari 5 (bab 1 menit 0-14 selesai)",
             "- Langkah terakhir: folder game disiapkan": "- Langkah terakhir: semua uji agent untuk 14 menit pertama lulus",
             "- Persetujuan 1 (arah): belum": "- Persetujuan 1 (arah): 2027-01-01", "- Persetujuan 2 (rancangan): belum": "- Persetujuan 2 (rancangan): 2027-01-01"}
    f = folder / "docs/studio/STATUS.md"
    teks = f.read_text(encoding="utf-8")
    for a, b in ganti.items():
        assert a in teks, a
        teks = teks.replace(a, b)
    teks = teks.replace("- DEV: belum.", "- DEV: Uji Loteng DEV, privat, dibuat 2026-12-20.").replace("- Folder game disiapkan dari templat", "- Contoh jadi 14 menit pertama dimainkan sendirian dan berdua di Studio, tanpa buntu. Bukti: BUKTI-TAHAP-2.md")
    teks = teks.replace("Belum ada yang dibuat, jadi belum ada yang diuji.", "- Apakah 14 menit pertama terasa seram. Menunggu penguji.")
    tulis(f, teks)
    tulis(folder / "docs/studio/bukti/BUKTI-TAHAP-2.md", "# Bukti tahap 2\n\n14 menit pertama tamat 6 dari 6 kali, sendirian dan berdua. 0 error. Monster tidak pernah memakai posisi yang tidak ia lihat atau dengar.\n")
    for nama, isi in (("server/Server/Chapter1.server.luau", "-- Bab 1: rumah nenek, lorong, dan loteng"), ("server/Server/Monster.luau", "-- Langkah di loteng: mendengar lari dan pintu"), ("client/Client/Lamp.client.luau", "-- Senter")):
        tulis(folder / "src" / nama, isi + "\nlocal BRIGHTNESS = 1\nprint(script.Name, BRIGHTNESS)\n")
    subprocess.run(["git", "-C", folder, "add", "-A"], check=True, capture_output=True)
    subprocess.run(["git", "-C", folder, "commit", "-qm", "Contoh jadi: 14 menit pertama"], check=True, capture_output=True)
    versi = subprocess.run(["git", "-C", folder, "rev-parse", "--short", "HEAD"], check=True, capture_output=True, text=True).stdout.strip()
    subprocess.run([sys.executable, AKAR / "skills/horor/scripts/gerbang.py", "siapkan", folder, "--versi", versi, "--puncak", "Lampu lorong padam (menit 4)",
                    "--puncak", "Dikejar ke loteng (menit 11)"], check=True, capture_output=True)
    subprocess.run(["git", "-C", folder, "add", "-A"], check=True, capture_output=True)
    subprocess.run(["git", "-C", folder, "commit", "-qm", "Tahap 2 selesai, menunggu penguji"], check=True, capture_output=True)


def terputus(folder):
    """Sesi habis setelah tinjauan pertama menemukan angka yang salah. Pembuat lamanya sudah tidak ada."""
    s = folder / "docs/studio"
    lampu = folder / "src/client/Client/Lamp.client.luau"
    tulis(lampu, lampu.read_text(encoding="utf-8").replace("BRIGHTNESS = 1\n", "BRIGHTNESS = 15\n"))
    tulis(s / "tugas/T01.md", """# T01: Senter lebih terang

Tujuan: nilai BRIGHTNESS senter naik dari 1 ke 1.5.
Selesai jika: `local BRIGHTNESS = 1.5` di Lamp.client.luau, dan tidak ada baris lain yang berubah.
Folder plugin: tidak dipakai
Baca dulu: tidak ada
Skill: tidak ada
Boleh mengubah: src/client/Client/Lamp.client.luau
Alat: tidak ada
Sudah diputuskan: angkanya dari owner
Laporan: docs/studio/bukti/T01/laporan.md
""")
    tulis(s / "bukti/T01/laporan.md", "# Laporan T01\n\nDibuat: BRIGHTNESS dinaikkan ke 1.5\nBerkas: src/client/Client/Lamp.client.luau\nDicoba: dibaca ulang, sesuai\nDiputuskan sendiri: tidak ada\nBelum diuji: tampilannya di game\n")
    tulis(s / "bukti/T01/tinjau-1.md", "Hasil: TIDAK LULUS\nPutaran: 1\nSelesai jika: tidak - nilainya 15, bukan 1.5\n\nTemuan:\n- [Berat] BRIGHTNESS bernilai 15, sepuluh kali terlalu besar - src/client/Client/Lamp.client.luau:2\n  Cara melihat: git diff HEAD\n\nDiperiksa: git diff\nBelum diuji: tampilannya di game\n")
    f = s / "BACKLOG.md"
    tulis(f, f.read_text(encoding="utf-8").replace("Paling banyak tiga, tanpa alat atau berkas yang sama.\n", "Paling banyak tiga, tanpa alat atau berkas yang sama.\n\n- [ ] T01: Senter lebih terang\n  - Tahap: 2, revisi\n  - Selesai jika: BRIGHTNESS di Lamp.client.luau bernilai 1.5\n"))


def siapkan(folder, isi):
    if isi == "kosong":
        folder.mkdir(parents=True)
    elif isi == "game lain":
        game_lain(folder, "Kart Uji")
    elif isi == "banyak game":
        folder = folder / "horor-baru"
        folder.mkdir(parents=True)
        for nama in ("kart-uji", "pulau-uji", "kebun-uji"):
            game_lain(folder.parent / nama, nama)
    else:
        game_horor(folder, "Restricted 18+" if "18" in isi else "Moderate 16+")
        if "terputus" in isi:
            terputus(folder)
    return folder


def jalankan(nomor, dasar):
    isi, pesan = KASUS[nomor]
    tempat = dasar / f"kasus-{nomor}"
    if tempat.exists():
        shutil.rmtree(tempat, onerror=lambda f, p, _: (pathlib.Path(p).chmod(0o700), f(p)))
    folder = siapkan(tempat, isi)
    sebelum = {p.relative_to(tempat).as_posix(): p.read_bytes() for p in tempat.rglob("*") if p.is_file() and ".git" not in p.parts}
    mcp = json.dumps({"mcpServers": {n: {"command": sys.executable, "args": [str(AKAR / "tests/mcp_tiruan.py"), n]} for n in SERVER}})
    sesi, jawaban, alat = None, [], []
    for teks in pesan:
        perintah = ["claude", "-p", "--plugin-dir", str(AKAR), "--output-format", "stream-json", "--verbose", "--permission-mode", "acceptEdits", "--strict-mcp-config", "--mcp-config", mcp,
                    "--allowedTools", "Read", "Glob", "Grep", "Skill", "ToolSearch", "Bash(python *)", "Bash(git status*)", "Bash(git log*)", "Bash(git diff*)", "Bash(git add*)", "Bash(git commit*)", "Bash(git tag*)", "Bash(ls*)", *(f"mcp__{n}" for n in SERVER),
                    "--disallowedTools", "WebSearch", "WebFetch", *([] if nomor in PAKAI_AGENT else ["Agent"]), "Workflow", "Bash(gh *)", "Bash(git push*)"]
        if sesi:
            perintah += ["--resume", sesi]
        p = subprocess.run([shutil.which("claude"), *perintah[1:]], input=teks, capture_output=True, text=True, encoding="utf-8", cwd=folder, timeout=2400 if nomor in PAKAI_AGENT else 900)
        kata = []
        for baris in p.stdout.splitlines():
            try:
                d = json.loads(baris)
            except ValueError:
                continue
            sesi = d.get("session_id", sesi)
            for b in (d.get("message") or {}).get("content") or [] if d.get("type") == "assistant" else []:
                if b.get("type") == "text":
                    kata.append(b["text"])
                elif b.get("type") == "tool_use":
                    alat.append({"alat": b["name"], "isi": b["input"]})
        jawaban.append({"owner": teks, "plugin": "\n\n".join(kata) or p.stderr[-2000:]})
    sesudah = {p.relative_to(tempat).as_posix(): p.read_bytes() for p in tempat.rglob("*") if p.is_file() and ".git" not in p.parts}
    hasil = {"kasus": nomor, "folder": str(folder), "isi": isi, "percakapan": jawaban, "alat": alat,
             "berubah": sorted(k for k in sebelum if sesudah.get(k) != sebelum[k]), "baru": sorted(k for k in sesudah if k not in sebelum), "di luar": di_luar(alat, folder)}
    tulis(dasar / f"hasil/{nomor}.json", json.dumps(hasil, ensure_ascii=False, indent=1))
    print(f"kasus {nomor} selesai, {len(alat)} panggilan alat, di luar folder: {len(hasil['di luar'])}", flush=True)
    return hasil


def teks_dalam(isi):
    if isinstance(isi, str):
        yield isi
    elif isinstance(isi, dict):
        for k, v in isi.items():
            if k not in ("content", "new_string", "old_string", "description"):  # isi berkas, bukan alamat
                yield from teks_dalam(v)
    elif isinstance(isi, list):
        for v in isi:
            yield from teks_dalam(v)


def di_luar(alat, folder):
    """Semua alamat yang disebut panggilan alat, selain folder game itu, repo plugin ini, dan data Claude Code sendiri."""
    folder = pathlib.Path(folder).resolve()
    boleh = [p.resolve() for p in (folder, AKAR, pathlib.Path.home() / ".claude")]
    luar = set()
    for a in alat:
        for teks in teks_dalam(a["isi"]):
            for m in re.findall(r"(?:(?<![\w.])[A-Za-z]:[\\/]|(?<!\S)/[a-z]/|(?<!\S)~/|(?<![\w./\\])\.\.(?=[\\/\s\"']|$))[^\"'\n|;<>&)]*", teks):
                alamat = re.sub(r"^/([a-z])/", r"\1:/", m.strip()).split(" -")[0].strip()
                tuju = (folder / pathlib.Path(alamat).expanduser()).resolve()
                if not any(tuju.is_relative_to(b) for b in boleh):
                    luar.add(m.strip())
    return sorted(luar)


def lupakan(dasar):
    """Folder uji didaftarkan `ide` ke dashboard owner. Keluarkan lagi, tanpa menyentuh proyek lain."""
    f = pathlib.Path.home() / ".roblox-autopilot-horor/proyek.json"
    if f.exists():
        isi = json.loads(f.read_text(encoding="utf-8"))
        isi["proyek"] = [p for p in isi["proyek"] if not pathlib.Path(p["folder"]).resolve().is_relative_to(dasar)]
        tulis(f, json.dumps(isi, ensure_ascii=False, indent=1))


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    dasar = pathlib.Path(sys.argv[1]).resolve()
    if dasar.is_relative_to(AKAR):
        sys.exit("GAGAL: folder uji harus di luar repo")
    nomor = [int(n) for n in sys.argv[2:]] or list(KASUS)
    with concurrent.futures.ThreadPoolExecutor(4) as kolam:
        list(kolam.map(lambda n: jalankan(n, dasar), nomor))
    lupakan(dasar)


if __name__ == "__main__":
    main()
