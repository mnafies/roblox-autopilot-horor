"""Ubah variabel FigCraft menjadi art-source/theme/theme.json.

python dari_figcraft.py <variables.json> <theme.json>

Berkas asalnya hasil perintah FigCraft `variable.export` (format json bawaan). Koleksinya bernama dasar, peran, jarak, sudut, dan
huruf, sama seperti bagian di theme.json. Isi `peran` berupa rujukan ke warna di `dasar`. Setelah itu jalankan pasang.py --tema.
"""
import json
import pathlib
import re
import sys

sys.stdout.reconfigure(encoding="utf-8")
sys.stderr.reconfigure(encoding="utf-8")
BAGIAN = ("dasar", "peran", "jarak", "sudut", "huruf")


def hex_(c):
    return "#" + "".join(f"{round(c[k] * 255):02X}" for k in "rgb")


def ubah(d):
    meta = d.get("meta", d)
    var, kumpulan = meta["variables"], meta["variableCollections"]
    # Pustaka lain bisa ikut terekspor dengan nama koleksi yang sama. Yang dipakai hanya milik berkas ini.
    milik = {k["name"]: k for k in kumpulan.values() if not k.get("remote")}
    hilang = [b for b in BAGIAN if b not in milik]
    if hilang:
        sys.exit("GAGAL: koleksi variabel ini belum ada di FigCraft: " + ", ".join(hilang))
    hasil = {}
    for bagian in BAGIAN:
        k, isi = milik[bagian], {}
        for i in k["variableIds"]:
            v = var[i]
            nilai = v["valuesByMode"][k["defaultModeId"]]
            if isinstance(nilai, dict) and nilai.get("type") == "VARIABLE_ALIAS":
                nilai = var[nilai["id"]]["name"]
            elif isinstance(nilai, dict):
                nilai = hex_(nilai)
            elif isinstance(nilai, float) and nilai.is_integer():
                nilai = int(nilai)
            elif bagian == "huruf" and isinstance(nilai, str):
                nilai = re.sub(r"\s", "", nilai)  # "Builder Sans" di FigCraft, BuilderSans di Roblox
            isi[v["name"]] = nilai
        hasil[bagian] = isi
    for nama, asal in hasil["peran"].items():
        if asal not in hasil["dasar"]:
            print(f"PERINGATAN: peran {nama} tidak merujuk ke warna dasar, jadi tidak ikut berubah saat temanya diganti")
    return hasil


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    asal, tujuan = map(pathlib.Path, sys.argv[1:])
    try:
        hasil = ubah(json.loads(asal.read_text(encoding="utf-8")))
    except (OSError, KeyError, ValueError, TypeError) as e:
        sys.exit(f"GAGAL: {asal} tidak bisa dibaca: {type(e).__name__} {e}")
    tujuan.parent.mkdir(parents=True, exist_ok=True)
    tujuan.write_text(json.dumps(hasil, indent=2, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")
    print(f"{sum(map(len, hasil.values()))} nilai ditulis ke {tujuan}")


if __name__ == "__main__":
    main()
