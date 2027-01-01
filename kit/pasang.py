"""Pasang atau perbarui Kit dasar di folder game, dan buat Theme.luau dari theme.json.

python pasang.py <folder game>            pasang, atau perbarui ke versi kit di plugin ini
python pasang.py <folder game> --tema     hanya buat ulang Theme.luau
python pasang.py <folder game> --teks     hanya buat ulang Words.luau dari art-source/teks/cerita.csv
python pasang.py <folder game> --paksa    timpa juga berkas kit yang sudah diubah di game itu

Berkas kit (folder Kit dan layar loading) diganti saat memperbarui. Berkas milik game, misalnya GameConfig dan Ids, hanya dibuat
kalau belum ada. Versi dan sidik berkasnya dicatat di docs/studio/kit.json dan STATUS.md.
"""
import argparse
import csv
import hashlib
import json
import pathlib
import re
import sys

sys.stdout.reconfigure(encoding="utf-8")
sys.stderr.reconfigure(encoding="utf-8")

SINI = pathlib.Path(__file__).resolve().parent
SRC = SINI / "src"
VERSI = re.search(r'"([^"]+)"', (SRC / "shared/Shared/Kit/Version.luau").read_text(encoding="utf-8"))[1]
KIT_DI_LUAR = {"first/First/Loading.client.luau", "first/First/LoadingScreen.luau"}
TEMA = "src/first/First/Theme.luau"
TEKS = "src/shared/Shared/Words.luau"
WAJIB = ("panel", "textMain", "textMuted", "buttonPrimary", "buttonPrimaryText", "success", "danger")


def milik_kit(rel):
    return "/Kit/" in f"/{rel}" or rel in KIT_DI_LUAR


def sidik(teks):
    return hashlib.sha256(teks.replace("\r\n", "\n").encode()).hexdigest()[:16]


def rgb(hex_):
    if not re.fullmatch(r"#[0-9A-Fa-f]{6}", str(hex_)):
        sys.exit(f"GAGAL: {hex_} di theme.json bukan warna seperti #2F6BFF")
    return tuple(int(hex_[i:i + 2], 16) for i in (1, 3, 5))


def terang(w):
    k = [c / 255 / 12.92 if c <= 10 else ((c / 255 + 0.055) / 1.055) ** 2.4 for c in w]
    return 0.2126 * k[0] + 0.7152 * k[1] + 0.0722 * k[2]


def kontras(a, b):
    x, y = sorted((terang(a), terang(b)), reverse=True)
    return (x + 0.05) / (y + 0.05)


def campur(a, b, t):
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def tema(game):
    asal = game / "art-source/theme/theme.json"
    try:
        d = json.loads(asal.read_text(encoding="utf-8"))
        warna = {n: rgb(d["dasar"].get(v, v)) for n, v in d["peran"].items()}
        jarak, sudut, huruf = d["jarak"], d["sudut"], d["huruf"]
        ukuran = int(huruf.get("ukuranIsi", 18))
        hilang = [n for n in WAJIB if n not in warna]
        if hilang:
            sys.exit("GAGAL: peran ini belum ada di theme.json: " + ", ".join(hilang))
        for f in ("judul", "isi"):
            if not re.fullmatch(r"[A-Za-z0-9]+", huruf[f]):
                sys.exit(f"GAGAL: huruf {huruf[f]} harus nama keluarga huruf Roblox, misalnya BuilderSans")
        angka = {"small": jarak["s"], "medium": jarak["m"], "large": jarak["l"], "button": sudut["tombol"], "panel": sudut["panel"]}
        angka = {k: int(v) for k, v in angka.items()}
    except (OSError, KeyError, ValueError, TypeError) as e:
        sys.exit(f"GAGAL: {asal} tidak bisa dibaca: {type(e).__name__} {e}")
    # Peran tambahan boleh tidak ditulis. Nilainya diturunkan dari yang ada.
    warna.setdefault("buttonQuiet", campur(warna["panel"], warna["textMain"], 0.14))
    warna.setdefault("coin", rgb("#FFC83D"))
    warna.setdefault("loading", campur(warna["buttonPrimary"], (0, 0, 0), 0.35))
    warna.setdefault("loadingText", (255, 255, 255))
    for teks, latar in (("textMain", "panel"), ("textMuted", "panel"), ("textMain", "buttonQuiet"), ("buttonPrimaryText", "buttonPrimary"), ("loadingText", "loading")):
        k = kontras(warna[teks], warna[latar])
        if k < 4.5:
            print(f"PERINGATAN: {teks} di atas {latar} hanya {k:.1f}:1. Minimal 4,5:1 supaya terbaca")
    baris = ["--!strict", "-- Made by kit/pasang.py from art-source/theme/theme.json. Change the colours there, not here.", "return {", "\tcolor = {"]
    baris += [f"\t\t{n} = Color3.fromRGB({r}, {g}, {b})," for n, (r, g, b) in sorted(warna.items())]
    baris += ["\t},", f"\tspace = {{ small = {angka['small']}, medium = {angka['medium']}, large = {angka['large']} }},",
              f"\tcorner = {{ button = {angka['button']}, panel = {angka['panel']} }},", "\tfont = {",
              f'\t\ttitle = Font.new("rbxasset://fonts/families/{huruf["judul"]}.json", Enum.FontWeight.Bold),',
              f'\t\tbody = Font.new("rbxasset://fonts/families/{huruf["isi"]}.json", Enum.FontWeight.Medium),',
              "\t},", f"\ttextSize = {ukuran},", "}"]
    tulis(game / TEMA, "\n".join(baris) + "\n")
    print(f"Tema ditulis ke {TEMA}")


def teks(game):
    """Teks Indonesia dari cerita.csv, dengan kalimat Inggrisnya sebagai kunci. Kosong berarti game hanya berbahasa Inggris."""
    asal = game / "art-source/teks/cerita.csv"
    isi, kosong, salah = {}, [], []
    if asal.is_file():
        with asal.open(encoding="utf-8-sig", newline="") as f:
            baca = csv.DictReader(f)
            if not {"Source", "id"} <= set(baca.fieldnames or []):
                sys.exit(f"GAGAL: {asal} harus punya kolom Source dan id")
            for b in baca:
                dari, ke = (b["Source"] or "").strip(), (b["id"] or "").strip()
                if not dari:
                    continue
                if not ke:
                    kosong.append(dari)
                elif isi.get(dari, ke) != ke:
                    salah.append(f"dua terjemahan berbeda: {dari}")
                elif sorted(re.findall(r"{\w+}", dari)) != sorted(re.findall(r"{\w+}", ke)):
                    salah.append(f"isian di dalam kurung tidak sama: {dari}")
                else:
                    isi[dari] = ke
    if salah:
        sys.exit("GAGAL: perbaiki dulu cerita.csv, Words.luau tidak diubah:\n  " + "\n  ".join(salah))
    baris = ["--!strict", "-- Made by kit/pasang.py from art-source/teks/cerita.csv. Change the words there, not here.", "return {", "\tIndonesian = {"]
    baris += [f"\t\t[{json.dumps(a, ensure_ascii=False)}] = {json.dumps(b, ensure_ascii=False)}," for a, b in sorted(isi.items())]
    tulis(game / TEKS, "\n".join(baris + ["\t},", "} :: { [string]: { [string]: string } }"]) + "\n")
    print(f"{len(isi)} kalimat Indonesia ditulis ke {TEKS}" + ("" if isi else ". Pilihan bahasa tidak muncul sampai cerita.csv terisi"))
    if kosong:
        print(f"PERINGATAN: {len(kosong)} kalimat belum punya bahasa Indonesia, dan akan tampil dalam bahasa Inggris: " + "; ".join(kosong[:5]))


def tulis(p, teks):
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(teks, encoding="utf-8", newline="\n")


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("folder", type=pathlib.Path)
    p.add_argument("--tema", action="store_true")
    p.add_argument("--teks", action="store_true")
    p.add_argument("--paksa", action="store_true")
    a = p.parse_args()
    game = a.folder.resolve()
    status = game / "docs/studio/STATUS.md"
    if not status.is_file() or not (game / "art-source/theme/theme.json").is_file():
        sys.exit("GAGAL: ini bukan folder game dari templat plugin. Siapkan dulu dengan templat/siapkan.py")
    if a.tema:
        return tema(game)
    if a.teks:
        return teks(game)

    catatan = game / "docs/studio/kit.json"
    lama = json.loads(catatan.read_text(encoding="utf-8")) if catatan.is_file() else {"versi": None, "berkas": {}}
    baru = {f.relative_to(SRC).as_posix(): f.read_text(encoding="utf-8") for f in sorted(SRC.rglob("*.luau"))}
    kit = {r: t for r, t in baru.items() if milik_kit(r)}

    # Perubahan yang dibuat di game itu tidak ditimpa diam-diam.
    diubah = []
    for rel in sorted(set(kit) | set(lama["berkas"])):
        ada = game / "src" / rel
        if ada.is_file():
            s = sidik(ada.read_text(encoding="utf-8"))
            if s != lama["berkas"].get(rel) and s != sidik(kit.get(rel, "")):
                diubah.append(rel)
    if diubah and not a.paksa:
        sys.exit("BERHENTI: berkas kit ini diubah di game, jadi tidak ditimpa:\n  " + "\n  ".join(diubah)
                 + "\nPindahkan perubahannya ke berkas milik game, atau commit dulu lalu ulangi dengan --paksa. Tidak ada yang diubah.")

    dibuat = []
    for rel, isi in baru.items():
        tujuan = game / "src" / rel
        if rel in kit or not tujuan.exists():
            if not tujuan.exists():
                dibuat.append(rel)
            tulis(tujuan, isi)
    for rel in set(lama["berkas"]) - set(kit):  # sudah tidak ada di kit versi ini
        (game / "src" / rel).unlink(missing_ok=True)
    tema(game)
    teks(game)
    tulis(catatan, json.dumps({"versi": VERSI, "berkas": {r: sidik(t) for r, t in sorted(kit.items())}}, indent=1) + "\n")
    tulis(status, re.sub(r"(?m)^- Versi kit: .*$", f"- Versi kit: {VERSI}", status.read_text(encoding="utf-8")))
    print(f"Kit {VERSI} terpasang di {game}" + (f" (sebelumnya {lama['versi']})" if lama["versi"] else "") + f". {len(dibuat)} berkas baru, {len(kit)} berkas kit")


if __name__ == "__main__":
    main()
