"""Siapkan folder game dari templat. Tidak pernah menimpa berkas yang sudah ada.

python siapkan.py <folder> [--nama "Judul sementara"] [--hanya-dokumen]

Tanpa opsi (perintah ide): folder harus kosong, lalu diisi lengkap, dijadikan repo Git dengan LFS, dan di-commit.
--hanya-dokumen (perintah rombak): hanya menambahkan docs/studio dan peluncuran yang belum ada. Git tidak disentuh.
Keduanya mendaftarkan proyek ke dashboard.
"""
import argparse
import datetime
import pathlib
import subprocess
import sys

sys.stdout.reconfigure(encoding="utf-8")
sys.stderr.reconfigure(encoding="utf-8")

SINI = pathlib.Path(__file__).resolve().parent
ISI = SINI / "isi"
AKHIRAN = ".templat"  # supaya .gitattributes, CLAUDE.md, dan setelan templat tidak berlaku di repo plugin
BOLEH_ADA = {".git", ".claude"}
FOLDER_SYNC = ("src/server/Server", "src/shared/Shared", "src/client/Client", "src/first/First")


def git(folder, *a, wajib=True):
    r = subprocess.run(["git", "-C", str(folder), *a], capture_output=True, text=True, encoding="utf-8", errors="replace")
    if wajib and r.returncode:
        sys.exit(f"GAGAL: git {a[0]}: {(r.stderr or r.stdout).strip()}")
    return r


def salin(folder, nama, hanya_dokumen):
    baru, lewat = [], []
    ganti = {"{{NAMA}}": nama, "{{TANGGAL}}": datetime.date.today().isoformat()}
    for asal in sorted(p for p in ISI.rglob("*") if p.is_file()):
        rel = asal.relative_to(ISI).as_posix().removesuffix(AKHIRAN)
        if hanya_dokumen and not rel.startswith(("docs/", "peluncuran/")):
            continue
        tujuan = folder / rel
        if tujuan.exists():
            lewat.append(rel)
            continue
        teks = asal.read_text(encoding="utf-8")
        for a, b in ganti.items():
            teks = teks.replace(a, b)
        tujuan.parent.mkdir(parents=True, exist_ok=True)
        tujuan.write_text(teks, encoding="utf-8", newline="\n")
        baru.append(rel)
    if not hanya_dokumen:
        for d in FOLDER_SYNC:
            (folder / d).mkdir(parents=True, exist_ok=True)
    return baru, lewat


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("folder", type=pathlib.Path)
    p.add_argument("--nama")
    p.add_argument("--hanya-dokumen", action="store_true")
    a = p.parse_args()
    folder = a.folder.resolve()
    nama = " ".join((a.nama or folder.name).split())
    if folder.is_relative_to(SINI.parent):
        sys.exit("GAGAL: folder game tidak boleh di dalam folder plugin")

    if a.hanya_dokumen:
        if not folder.is_dir():
            sys.exit(f"GAGAL: folder tidak ada: {folder}")
        baru, lewat = salin(folder, nama, True)
    else:
        sisa = sorted(x.name for x in folder.iterdir() if x.name not in BOLEH_ADA) if folder.is_dir() else []
        if sisa:
            sys.exit("GAGAL: folder sudah berisi " + ", ".join(sisa[:8]) + ". Pakai folder kosong, atau rombak untuk game yang sudah ada")
        if git(SINI, "lfs", "version", wajib=False).returncode:
            sys.exit("GAGAL: Git LFS belum terpasang. Pasang dari https://git-lfs.com, lalu ulangi")
        folder.mkdir(parents=True, exist_ok=True)
        if not (folder / ".git").exists():
            git(folder, "init", "-b", "main")
        git(folder, "lfs", "install", "--local")
        baru, lewat = salin(folder, nama, False)
        git(folder, "add", "--", *baru)
        r = git(folder, "commit", "-m", "Siapkan folder game dari templat", wajib=False)
        if r.returncode:
            print("Belum di-commit. Isi dulu nama dan email Git, lalu commit: " + (r.stderr or r.stdout).strip().splitlines()[-1])

    print(f"{len(baru)} berkas dibuat di {folder}")
    if lewat:
        print(f"{len(lewat)} berkas sudah ada dan tidak disentuh")
    r = subprocess.run([sys.executable, str(SINI.parent / "dashboard" / "dashboard.py"), "daftarkan", str(folder), "--nama", nama],
                       capture_output=True, text=True, encoding="utf-8", errors="replace")
    print(r.stdout.strip() if r.returncode == 0 else f"Belum terdaftar di dashboard: {(r.stderr or r.stdout).strip()}")


if __name__ == "__main__":
    main()
