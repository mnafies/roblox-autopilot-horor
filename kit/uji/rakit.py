"""Rakit kit dan game ujinya ke satu folder yang disambungkan ke place uji dengan Script Sync.

python kit/uji/rakit.py <folder> [theme.json]      misalnya ../roblox-autopilot-horor-uji/kit-studio

Isinya empat folder: Server, Shared, Client, First. Jalankan lagi setiap kali kit berubah. Hanya berkas yang berubah ditulis,
dan Studio langsung mengikutinya. Jangan disambungkan ke game sungguhan.
"""
import pathlib
import shutil
import subprocess
import sys
import tempfile

sys.stdout.reconfigure(encoding="utf-8")
SINI = pathlib.Path(__file__).resolve().parent
KIT = SINI.parent
SISI = {"server/Server": "Server", "shared/Shared": "Shared", "client/Client": "Client", "first/First": "First"}


def rakit(game, tema=None):
    """Kit terpasang ditambah game uji, di folder game."""
    for f in ("docs/studio/STATUS.md", "art-source/theme/theme.json"):
        (game / f).parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(KIT.parent / "templat/isi" / f, game / f)
    if tema:
        shutil.copyfile(tema, game / "art-source/theme/theme.json")
    subprocess.run([sys.executable, KIT / "pasang.py", game], check=True, stdout=subprocess.DEVNULL)
    shutil.copytree(SINI / "game", game / "src", dirs_exist_ok=True)
    shutil.copyfile(SINI / "murni.luau", game / "src/server/Server/PureTests.luau")


def main():
    if len(sys.argv) not in (2, 3):
        sys.exit(__doc__)
    tujuan = pathlib.Path(sys.argv[1]).resolve()
    if tujuan.is_relative_to(KIT.parent):
        sys.exit("GAGAL: folder uji tidak boleh di dalam folder plugin")
    tanda = tujuan / "FOLDER-UJI-KIT.txt"
    if tujuan.exists() and any(tujuan.iterdir()) and not tanda.exists():
        sys.exit(f"GAGAL: {tujuan} sudah berisi berkas lain")
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as t:
        game = pathlib.Path(t) / "game"
        game.mkdir()
        rakit(game, sys.argv[2] if len(sys.argv) == 3 else None)
        baru = {f"{ke}/{p.relative_to(game / 'src' / dari).as_posix()}": p.read_bytes()
                for dari, ke in SISI.items() for p in (game / "src" / dari).rglob("*.luau")}
    tujuan.mkdir(parents=True, exist_ok=True)
    tanda.write_text("Dibuat kit/uji/rakit.py. Isinya ditimpa setiap kali dirakit.\n", encoding="utf-8")
    ubah = 0
    for rel, isi in baru.items():
        p = tujuan / rel
        if not p.is_file() or p.read_bytes() != isi:
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_bytes(isi)
            ubah += 1
    buang = [p for ke in SISI.values() for p in (tujuan / ke).rglob("*.luau") if p.relative_to(tujuan).as_posix() not in baru]
    for p in buang:
        p.unlink()
    print(f"{ubah} berkas ditulis, {len(buang)} dibuang, {len(baru)} semuanya di {tujuan}")


if __name__ == "__main__":
    main()
