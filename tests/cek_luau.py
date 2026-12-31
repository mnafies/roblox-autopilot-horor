"""Periksa jenis dan nama API semua kode kit dengan luau-lsp, lalu jalankan tes tanpa Studio.

python tests/cek_luau.py <folder alat>
Folder alat berisi luau-lsp, luau, dan globalTypes.d.luau. Asalnya ada di kit/SPEK.md. Tidak ikut plugin.
"""
import json
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

sys.stdout.reconfigure(encoding="utf-8")
AKAR = pathlib.Path(__file__).resolve().parent.parent
TEMPAT = {"server/Server": "ServerScriptService", "shared/Shared": "ReplicatedStorage", "client/Client": "ReplicatedStorage", "first/First": "ReplicatedFirst"}


def cari(folder, nama):
    ada = [p for p in folder.rglob("*") if p.is_file() and p.name in (nama, nama + ".exe")]
    return ada[0] if ada else sys.exit(f"{nama} tidak ada di {folder}")


def simpul(p, akar):
    if p.is_dir():
        return {"name": p.name, "className": "Folder", "children": [simpul(x, akar) for x in sorted(p.iterdir()) if x.is_dir() or x.suffix == ".luau"]}
    m = re.fullmatch(r"(.+?)(\.server|\.client)?\.luau", p.name)
    return {"name": m[1], "className": "Script" if m[2] else "ModuleScript", "filePaths": [p.relative_to(akar).as_posix()]}


def periksa(alat, lsp, uji=None):
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as t:
        game = pathlib.Path(t) / "game"
        for f in ("docs/studio/STATUS.md", "art-source/theme/theme.json"):
            (game / f).parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(AKAR / "templat/isi" / f, game / f)
        subprocess.run([sys.executable, AKAR / "kit/pasang.py", game], check=True, stdout=subprocess.DEVNULL)
        if uji:  # kit yang sama dengan game uji di kit/uji/game atau kit/uji/horor
            shutil.copytree(AKAR / "kit/uji" / uji, game / "src", dirs_exist_ok=True)
            shutil.copyfile(AKAR / "kit/uji/murni.luau", game / "src/server/Server/PureTests.luau")
        layanan = {}
        for d, s in TEMPAT.items():
            layanan.setdefault(s, []).append(simpul(game / "src" / d, game))
        (game / "peta.json").write_text(json.dumps({"name": "game", "className": "DataModel", "children": [{"name": s, "className": s, "children": k} for s, k in layanan.items()]}))
        r = subprocess.run([str(lsp), "analyze", f"--definitions=@roblox={alat / 'globalTypes.d.luau'}", "--sourcemap=peta.json", "--ignore=**/ThirdParty/**", "src"],
                           cwd=game, capture_output=True, text=True, encoding="utf-8")
        baris = [b for b in (r.stdout + r.stderr).splitlines() if re.match(r"\S+\.luau", b) or "rror" in b[:12]]
    baris = [re.sub(r"^.*?[\\/](?=src[\\/])| \[game[^\]]*\]", "", b) for b in baris]
    return (f"Kit dengan kit/uji/{uji}" if uji else "Kit"), baris


def main():
    alat = pathlib.Path(sys.argv[1]).resolve()
    lsp, luau = cari(alat, "luau-lsp"), cari(alat, "luau")
    salah = 0
    with ThreadPoolExecutor(3) as kerja:
        for nama, baris in kerja.map(lambda uji: periksa(alat, lsp, uji), (None, "game", "horor")):
            print(f"{nama}, jenis dan API: " + ("\n" + "\n".join(baris) if baris else "bersih"))
            salah += len(baris)
    u = subprocess.run([str(luau), "tanpa-studio.luau"], cwd=AKAR / "kit/uji", capture_output=True, text=True, encoding="utf-8")
    print((u.stdout + u.stderr).strip())
    sys.exit(1 if salah or u.returncode else 0)


if __name__ == "__main__":
    main()
