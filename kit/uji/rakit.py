"""Rakit kit dan game ujinya: ke folder untuk Script Sync, atau langsung ke satu berkas place.

python kit/uji/rakit.py <folder> [theme.json]                 folder untuk Script Sync, misalnya ../roblox-autopilot-horor-uji/kit-studio
python kit/uji/rakit.py --place <berkas.rbxlx>                berkas place baru yang tinggal dibuka di Studio
Tambahkan --game horor untuk ruang uji horor (kit/uji/horor). Tanpa itu, game uji kit (kit/uji/game).

Isi foldernya empat: Server, Shared, Client, First. Jalankan lagi setiap kali kit berubah. Hanya berkas yang berubah ditulis,
dan Studio langsung mengikutinya. Jangan disambungkan ke game sungguhan.
"""
import argparse
import pathlib
import shutil
import subprocess
import sys
import tempfile
from xml.sax.saxutils import escape

sys.stdout.reconfigure(encoding="utf-8")
SINI = pathlib.Path(__file__).resolve().parent
KIT = SINI.parent
SISI = {"server/Server": "Server", "shared/Shared": "Shared", "client/Client": "Client", "first/First": "First"}
LAYANAN = {"Server": "ServerScriptService", "Shared": "ReplicatedStorage", "Client": "ReplicatedStorage", "First": "ReplicatedFirst"}


def rakit(game, tema=None, uji="game"):
    """Kit terpasang ditambah game uji, di folder game."""
    for f in ("docs/studio/STATUS.md", "art-source/theme/theme.json"):
        (game / f).parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(KIT.parent / "templat/isi" / f, game / f)
    if tema:
        shutil.copyfile(tema, game / "art-source/theme/theme.json")
    subprocess.run([sys.executable, KIT / "pasang.py", game], check=True, stdout=subprocess.DEVNULL)
    shutil.copytree(SINI / uji, game / "src", dirs_exist_ok=True)
    shutil.copyfile(SINI / "murni.luau", game / "src/server/Server/PureTests.luau")


def isi_folder(game):
    return {f"{ke}/{p.relative_to(game / 'src' / dari).as_posix()}": p.read_bytes()
            for dari, ke in SISI.items() for p in (game / "src" / dari).rglob("*.luau")}


def tulis_place(isi, tujuan):
    """Satu berkas .rbxlx berisi semua skrip, sama dengan hasil Script Sync."""
    if tujuan.suffix != ".rbxlx":
        sys.exit("GAGAL: nama berkas place harus berakhiran .rbxlx")
    pohon = {}
    for rel, teks in isi.items():
        tempat = pohon.setdefault(LAYANAN[rel.split("/")[0]], {})
        *folder, nama = rel.split("/")
        for f in folder:
            tempat = tempat.setdefault(f, {})
        tempat[nama] = teks.decode("utf-8")

    def butir(kelas, nama, sifat="", anak=""):
        return f'<Item class="{kelas}"><Properties><string name="Name">{escape(nama)}</string>{sifat}</Properties>{anak}</Item>'

    def cabang(simpul):
        hasil = ""
        for nama, x in sorted(simpul.items()):
            if isinstance(x, dict):
                hasil += butir("Folder", nama, anak=cabang(x))
                continue
            polos = nama[:-len(".luau")]
            sumber = f'<ProtectedString name="Source">{escape(x)}</ProtectedString>'
            for akhir, konteks in ((".server", 1), (".client", 2)):  # Enum.RunContext
                if polos.endswith(akhir):
                    hasil += butir("Script", polos[:-len(akhir)], f'{sumber}<token name="RunContext">{konteks}</token>')
                    break
            else:
                hasil += butir("ModuleScript", polos, sumber)
        return hasil

    tujuan.parent.mkdir(parents=True, exist_ok=True)
    tujuan.write_text('<roblox version="4">' + butir("Workspace", "Workspace") + "".join(butir(n, n, anak=cabang(s)) for n, s in pohon.items()) + "</roblox>",
                      encoding="utf-8", newline="\n")
    print(f"{len(isi)} skrip di {tujuan}")


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("folder", nargs="?", type=pathlib.Path)
    p.add_argument("tema", nargs="?", type=pathlib.Path)
    p.add_argument("--game", choices=("game", "horor"), default="game")
    p.add_argument("--place", type=pathlib.Path)
    a = p.parse_args()
    if not a.folder and not a.place:
        sys.exit(__doc__)
    tujuan = (a.place or a.folder).resolve()
    if tujuan.is_relative_to(KIT.parent):
        sys.exit("GAGAL: hasil uji tidak boleh di dalam folder plugin")
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as t:
        game = pathlib.Path(t) / "game"
        game.mkdir()
        rakit(game, a.tema, a.game)
        baru = isi_folder(game)
    if a.place:
        return tulis_place(baru, tujuan)
    tanda = tujuan / "FOLDER-UJI-KIT.txt"
    if tujuan.exists() and any(tujuan.iterdir()) and not tanda.exists():
        sys.exit(f"GAGAL: {tujuan} sudah berisi berkas lain")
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
