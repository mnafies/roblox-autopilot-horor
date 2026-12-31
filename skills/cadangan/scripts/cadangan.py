"""Cadangan lengkap proyek game: buat, cek, rbxl-terbuka, daftar, pulihkan. Tidak ada perintah hapus.

Susunan: <lokasi>/<nama game>/<tanggal-jam>/{proyek, tambahan, place, setelan, cadangan.json}
"""
import argparse
import datetime
import hashlib
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys

sys.stdout.reconfigure(encoding="utf-8")
sys.stderr.reconfigure(encoding="utf-8")

LEWATI = {"node_modules", "__pycache__", ".pytest_cache", ".venv"}  # cache dan paket yang bisa diunduh lagi
CATATAN = "cadangan.json"
AWALAN_LFS = b"version https://git-lfs.github.com/spec/"
JENIS_LFS = {".blend", ".fbx", ".glb", ".obj", ".png", ".jpg", ".wav", ".flac", ".mp3", ".mp4", ".pcraft"}


def berhenti(pesan):
    sys.exit(f"GAGAL: {pesan}")


def panjang(p):
    """Jalur absolut yang boleh lebih dari 260 huruf di Windows."""
    p = os.path.abspath(p)
    return "\\\\?\\" + p if os.name == "nt" and not p.startswith("\\\\") else p


def tertaut(p):
    """Symlink atau junction Windows. os.path.isjunction baru ada di Python 3.12."""
    return os.path.islink(p) or bool(getattr(os.lstat(p), "st_reparse_tag", 0) == 0xA0000003)


def lokasi_bawaan():
    setelan = pathlib.Path.home() / ".roblox-autopilot-horor" / "setelan.json"
    if setelan.is_file():
        folder = json.loads(setelan.read_text(encoding="utf-8-sig")).get("folder_cadangan")
        if folder:
            return pathlib.Path(folder).expanduser()
    return pathlib.Path.home() / "RobloxBackup"


def telusuri(akar, lewati=True):
    """Hasil: berkas, folder, yang dilewati, dan tautan. Jalurnya relatif dengan garis miring biasa."""
    berkas, folder, dilewati, tautan = [], [], [], []

    def gagal(e):
        berhenti(f"tidak bisa membaca {e.filename}")

    for dari, sub, isi in os.walk(panjang(akar), onerror=gagal):
        rel = os.path.relpath(dari, panjang(akar)).replace("\\", "/")
        awal = "" if rel == "." else rel + "/"
        for d in list(sub):
            penuh = os.path.join(dari, d)
            if tertaut(penuh):
                tautan.append(awal + d)
                sub.remove(d)
            elif lewati and d in LEWATI and not awal.startswith(".git/"):
                dilewati.append(awal + d)
                sub.remove(d)
            else:
                folder.append(awal + d)
        for f in isi:
            (tautan if tertaut(os.path.join(dari, f)) else berkas).append(awal + f)
    return berkas, folder, dilewati, tautan


def sidik(p):
    h = hashlib.sha256()
    with open(panjang(p), "rb") as f:
        while blok := f.read(1 << 20):
            h.update(blok)
    return h.hexdigest()


def salin_folder(asal, tujuan, nama, m):
    berkas, folder, dilewati, tautan = telusuri(asal)
    os.makedirs(panjang(tujuan))
    for d in folder:
        os.makedirs(panjang(tujuan / d), exist_ok=True)
    for f in berkas:
        shutil.copy2(panjang(asal / f), panjang(tujuan / f))
        m["berkas"][f"{nama}/{f}"] = sidik(asal / f)
    m["folder"] += [f"{nama}/{d}" for d in folder]
    m["dilewati"] += [f"{nama}/{d}" for d in dilewati]
    m["tautan_tidak_disalin"] += [f"{nama}/{t}" for t in tautan]


def periksa(c, m):
    """Daftar masalah. Kosong berarti salinannya sama persis dan Git-nya utuh."""
    masalah = []
    ada = {f for f in telusuri(c, lewati=False)[0] if f != CATATAN}
    catat = set(m["berkas"])
    masalah += [f"hilang: {f}" for f in sorted(catat - ada)] + [f"tidak tercatat: {f}" for f in sorted(ada - catat)]
    for f in sorted(catat & ada):
        if sidik(c / f) != m["berkas"][f]:
            masalah.append(f"isinya berbeda: {f}")
        elif pathlib.PurePosixPath(f).suffix.lower() in JENIS_LFS and "/.git/" not in f:
            with open(panjang(c / f), "rb") as b:
                if b.read(len(AWALAN_LFS)) == AWALAN_LFS:
                    masalah.append(f"hanya penunjuk Git LFS, jalankan git lfs pull di proyek: {f}")
    if (c / "proyek" / ".git").is_dir():
        r = subprocess.run(["git", "-c", "safe.directory=*", "fsck", "--full", "--no-dangling"],
                           cwd=c / "proyek", capture_output=True, text=True, encoding="utf-8", errors="replace")
        if r.returncode:
            masalah.append("git fsck gagal: " + (r.stderr or r.stdout).strip()[:300])
    return masalah


def baca(c):
    try:
        return json.loads((c / CATATAN).read_text(encoding="utf-8"))
    except (OSError, ValueError):
        berhenti(f"{c} bukan cadangan yang selesai dibuat")


def tulis(c, m):
    (c / CATATAN).write_text(json.dumps(m, ensure_ascii=False, indent=1), encoding="utf-8")


def cek_dan_catat(c, m):
    masalah = periksa(c, m)
    m["dicek"] = datetime.datetime.now().isoformat(timespec="seconds")
    m["lulus"] = not masalah
    tulis(c, m)
    if masalah:
        berhenti(f"cadangan ini dianggap tidak ada.\n- " + "\n- ".join(masalah[:20]))
    return m


def status(m):
    if not m.get("lulus"):
        return "GAGAL dicek"
    if m["rbxl"] and not m["rbxl_terbuka"]:
        return "belum terbukti: .rbxl belum dibuka di Studio"
    return "terbukti" if m["rbxl"] else "terbukti, tanpa .rbxl"


def buat(a):
    proyek = a.proyek.resolve()
    lokasi = (a.lokasi or lokasi_bawaan()).resolve()
    if not proyek.is_dir():
        berhenti(f"folder proyek tidak ada: {proyek}")
    if not re.fullmatch(r"[^<>:\"/\\|?*\x00-\x1f]*[^<>:\"/\\|?*\x00-\x1f. ]", a.nama):
        berhenti("nama game tidak bisa dipakai sebagai nama folder")
    if (proyek / ".git").is_file():
        berhenti("folder ini worktree atau submodule, jadi riwayat Git-nya ada di tempat lain. Cadangkan repo utamanya")
    tambahan = [t.resolve() for t in a.tambahan]
    for asal in (proyek, *tambahan):
        if not asal.is_dir():
            berhenti(f"folder tidak ada: {asal}")
        if lokasi.is_relative_to(asal):
            berhenti(f"lokasi cadangan tidak boleh di dalam {asal}")
    if len({t.name.lower() for t in tambahan}) < len(tambahan):
        berhenti("dua folder tambahan bernama sama")
    satuan = [("place", f) for f in a.rbxl] + [("setelan", f) for f in a.setelan]
    for _, f in satuan:
        if not f.is_file():
            berhenti(f"berkas tidak ada: {f}")
    if len({(j, f.name.lower()) for j, f in satuan}) < len(satuan):
        berhenti("dua berkas bernama sama")

    besar = sum(os.path.getsize(panjang(asal / f)) for asal in (proyek, *tambahan) for f in telusuri(asal)[0])
    besar += sum(f.stat().st_size for _, f in satuan)
    ada = lokasi
    while not ada.exists():
        ada = ada.parent
    sisa = shutil.disk_usage(ada).free
    if sisa < besar * 1.05 + a.sisa_minimal_gb * 1e9:
        berhenti(f"ruang disk kurang. Butuh {besar / 1e9:.2f} GB ditambah cadangan {a.sisa_minimal_gb} GB, tersedia {sisa / 1e9:.2f} GB")

    kini = datetime.datetime.now()
    c = lokasi / a.nama / kini.strftime("%Y-%m-%d_%H-%M-%S")
    n = 2
    while c.exists():
        c = c.with_name(f"{kini:%Y-%m-%d_%H-%M-%S}_{n}")
        n += 1
    c.mkdir(parents=True)
    m = {"nama": a.nama, "dibuat": kini.isoformat(timespec="seconds"), "alasan": a.alasan, "ukuran_byte": besar,
         "asal": str(proyek), "asal_tambahan": [str(t) for t in tambahan], "rbxl": [f.name for f in a.rbxl],
         "rbxl_terbuka": False, "lulus": False, "dicek": None,
         "berkas": {}, "folder": [], "dilewati": [], "tautan_tidak_disalin": []}
    salin_folder(proyek, c / "proyek", "proyek", m)
    for t in tambahan:
        salin_folder(t, c / "tambahan" / t.name, f"tambahan/{t.name}", m)
    for jenis, f in satuan:
        (c / jenis).mkdir(exist_ok=True)
        shutil.copy2(f, c / jenis / f.name)
        m["berkas"][f"{jenis}/{f.name}"] = sidik(f)
    cek_dan_catat(c, m)
    print(f"Cadangan: {c}\n{len(m['berkas'])} berkas, {besar / 1e6:.1f} MB. Status: {status(m)}")
    for kunci, arti in (("dilewati", "Dilewati (bisa diunduh lagi)"), ("tautan_tidak_disalin", "Tautan yang TIDAK disalin")):
        if m[kunci]:
            print(f"{arti}: {', '.join(m[kunci][:10])}")
    if not a.rbxl:
        print("Belum ada salinan .rbxl. Place belum ikut dicadangkan.")


def cek(a):
    m = cek_dan_catat(a.cadangan, baca(a.cadangan))
    print(f"{len(m['berkas'])} berkas sama persis. Status: {status(m)}")


def rbxl_terbuka(a):
    m = baca(a.cadangan)
    if not m["rbxl"]:
        berhenti("cadangan ini tidak punya .rbxl")
    m["rbxl_terbuka"] = True
    tulis(a.cadangan, m)
    print(f"Status: {status(m)}")


def daftar(a):
    lokasi = a.lokasi or lokasi_bawaan()
    ada = [d for d in sorted(lokasi.glob("*/*")) if d.is_dir() and (not a.nama or d.parent.name == a.nama)]
    for d in ada:
        if not (d / CATATAN).is_file():
            print(f"{d} | GAGAL: tidak selesai dibuat")
            continue
        m = baca(d)
        print(f"{m['dibuat']} | {m['nama']} | {m['alasan']} | {m['ukuran_byte'] / 1e6:.1f} MB | {status(m)} | {d}")
    if not ada:
        print(f"Belum ada cadangan di {lokasi}")


def pulihkan(a):
    c, tujuan = a.cadangan.resolve(), a.tujuan.resolve()
    if tujuan.exists() and any(tujuan.iterdir()):
        berhenti("folder tujuan sudah berisi. Pilih folder baru")
    if tujuan.is_relative_to(c):
        berhenti("folder tujuan tidak boleh di dalam cadangan")
    m = cek_dan_catat(c, baca(c))
    for d in m["folder"]:
        os.makedirs(panjang(tujuan / d), exist_ok=True)
    for f, asli in m["berkas"].items():
        os.makedirs(panjang((tujuan / f).parent), exist_ok=True)
        shutil.copy2(panjang(c / f), panjang(tujuan / f))
        if sidik(tujuan / f) != asli:
            berhenti(f"isinya berbeda setelah dipulihkan: {f}")
    print(f"{len(m['berkas'])} berkas dipulihkan dan sama persis: {tujuan}")
    if m["dilewati"]:
        print("Pasang lagi: " + ", ".join(m["dilewati"]))


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    s = p.add_subparsers(required=True)
    F = pathlib.Path
    b = s.add_parser("buat")
    b.add_argument("proyek", type=F)
    b.add_argument("--nama", required=True)
    b.add_argument("--alasan", default="")
    b.add_argument("--rbxl", type=F, action="append", default=[])
    b.add_argument("--setelan", type=F, action="append", default=[])
    b.add_argument("--tambahan", type=F, action="append", default=[])
    b.add_argument("--lokasi", type=F)
    b.add_argument("--sisa-minimal-gb", type=float, default=1)
    b.set_defaults(fn=buat)
    for nama, fn in (("cek", cek), ("rbxl-terbuka", rbxl_terbuka)):
        x = s.add_parser(nama)
        x.add_argument("cadangan", type=F)
        x.set_defaults(fn=fn)
    d = s.add_parser("daftar")
    d.add_argument("--nama")
    d.add_argument("--lokasi", type=F)
    d.set_defaults(fn=daftar)
    r = s.add_parser("pulihkan")
    r.add_argument("cadangan", type=F)
    r.add_argument("tujuan", type=F)
    r.set_defaults(fn=pulihkan)
    a = p.parse_args()
    a.fn(a)


if __name__ == "__main__":
    main()
