"""Hitung skor audit ketagihan dari laporan Markdown.

python skor.py LAPORAN.md [--tulis] [--merah M1,M2]
    [--d1 14 --n1 1200] [--d7 2 --n7 3100] [--d30 0.6 --n30 5200] [--sesi 11]
    [--skor-data 67]

Laporan harus memuat 26 baris seperti: | A1 | 3-6/6 | bukti |
--tulis mengganti baris [SKOR] di laporan dengan hasilnya. --nX adalah jumlah pemain baru di balik metrik itu. --skor-data dipakai kalau
poinnya dihitung dari rentang "game serupa" di dashboard Roblox.
"""
import argparse
import pathlib
import re
import sys

sys.stdout.reconfigure(encoding="utf-8")
sys.stderr.reconfigure(encoding="utf-8")

RUBRIK = pathlib.Path(__file__).resolve().parent.parent / "references" / "rubrik.md"
# (batas bawah persen atau menit, poin), dari tabel Skor Data di rubrik.md
METRIK = {
    "d1": (35, 1000, [(15.9, 35), (12.9, 28), (10.3, 21), (8.4, 12)]),
    "d7": (30, 3000, [(5, 30), (1.6, 20), (1.0, 10)]),
    "d30": (25, 5000, [(2, 25), (0.5, 17), (0.3, 8)]),
    "sesi": (10, 0, [(12, 10), (9.8, 7), (7.3, 4)]),
}
TINGKAT = [(90, "Sangat nagih"), (75, "Nagih"), (60, "Bikin betah"), (40, "Ada potensi"), (0, "Belum nagih")]


def angka(x):
    return f"{x:.0f}"


def baca_bobot():
    teks = RUBRIK.read_text(encoding="utf-8")
    bobot = {m[1]: int(m[2]) for m in re.finditer(r"^\| ([A-H]\d) .*?\| (\d+) \|.*\| (?:Kode|Main) \|$", teks, re.M)}
    if len(bobot) != 26 or sum(bobot.values()) != 100:
        sys.exit(f"rubrik.md rusak: {len(bobot)} cek, total {sum(bobot.values())}")
    return bobot


def baca_nilai(path, bobot):
    teks = pathlib.Path(path).read_text(encoding="utf-8-sig")
    nilai, salah = {}, []
    for m in re.finditer(r"^\| *([A-H]\d)\b[^|]*\| *(\d+)(?:\s*[-–]\s*(\d+))? */ *(\d+) *\|", teks, re.M):
        cek, lo, hi, maks = m[1], int(m[2]), int(m[3] or m[2]), int(m[4])
        if cek in nilai:
            salah.append(f"{cek} ditulis dua kali")
        nilai[cek] = (lo, hi)
        penuh = bobot.get(cek)
        if penuh is None:
            salah.append(f"{cek} tidak ada di rubrik")
        elif maks != penuh:
            salah.append(f"{cek} maksimalnya {penuh}, bukan {maks}")
        elif not {lo, hi} <= {0, penuh // 2, penuh} or lo > hi:
            salah.append(f"{cek} hanya boleh 0, {penuh // 2}, atau {penuh}, dan batas bawah ditulis dulu")
    salah += [f"{cek} belum diisi" for cek in bobot if cek not in nilai]
    if salah:
        sys.exit("Perbaiki laporan dulu:\n- " + "\n- ".join(salah))
    return nilai


def hitung_data(a):
    if a.skor_data is not None:
        return a.skor_data, ["Skor Data dari dashboard Roblox"]
    dapat = maks = 0
    catatan, terisi = [], set()
    for nama, (poin, minimal, batas) in METRIK.items():
        x = getattr(a, nama)
        if x is None:
            continue
        n = {"d1": a.n1, "d7": a.n7, "d30": a.n30}.get(nama)
        if minimal and (n is None or n < minimal):
            catatan.append(f"{nama.upper()} tidak dihitung: butuh {minimal} pemain baru, ada {n if n is not None else 'tidak disebut'}")
            continue
        p = next((p for b, p in batas if x >= b), 0)
        dapat, maks = dapat + p, maks + poin
        terisi.add(nama)
        catatan.append(f"{nama.upper()} {x} = {p}/{poin}")
    if not {"d1", "d7"} <= terisi:
        return None, [c for c in catatan if "tidak dihitung" in c] + ["Skor Data butuh D1 dan D7 yang cukup pemainnya"] * bool(catatan)
    return dapat / maks * 100, catatan


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("laporan")
    p.add_argument("--tulis", action="store_true")
    p.add_argument("--merah", default="", help="tanda merah yang kena, misalnya M1,M3")
    p.add_argument("--skor-data", type=float)
    for nama in METRIK:
        p.add_argument(f"--{nama}", type=float)
    for n in ("n1", "n7", "n30"):
        p.add_argument(f"--{n}", type=int)
    a = p.parse_args()

    nilai = baca_nilai(a.laporan, baca_bobot())
    data, catatan = hitung_data(a)
    asli = [sum(v[i] for v in nilai.values()) for i in (0, 1)]

    # Data pemain sungguhan menggantikan plafon, yang hanya menjaga penilaian di atas kertas.
    desain, plafon = [], []
    for i in (0, 1):
        batas, sebab = 100, ""
        if data is None:
            if nilai["C1"][i] == 0:
                batas, sebab = 49, "C1"
            elif 0 in (nilai["B1"][i], nilai["B2"][i]):
                batas, sebab = 69, "B1 atau B2"
        if asli[i] > batas:
            plafon.append(f"{sebab} (batas {'bawah' if i == 0 else 'atas'} {asli[i]} menjadi {batas})")
        desain.append(min(asli[i], batas))
    akhir = desain if data is None else [0.4 * d + 0.6 * data for d in desain]
    rendah = akhir[0]

    merah = [m for m in re.split(r"[,\s]+", a.merah.upper()) if m]
    if merah:
        keputusan = f"BELUM (tanda merah: {', '.join(merah)})"
    elif data is not None:
        lemah = min(rendah, data)
        keputusan = "TERBUKTI NAGIH" if lemah >= 75 else "SUDAH BIKIN BETAH" if lemah >= 60 else "BELUM"
    else:
        keputusan = "SIAP DIUJI LUAS" if rendah >= 60 and nilai["C1"][0] else "BELUM"

    def rentang(r):
        return angka(r[0]) if angka(r[0]) == angka(r[1]) else f"{angka(r[0])}-{angka(r[1])}"

    bagian = {h: [sum(v[i] for c, v in nilai.items() if c[0] == h) for i in (0, 1)] for h in "ABCDEFGH"}
    hasil = "\n".join([
        f"Skor Ketagihan : {rentang(akhir)} / 100   Tingkat: {next(t for b, t in TINGKAT if rendah >= b)}",
        f"Skor Desain    : {rentang(desain)}   Plafon: {'; '.join(plafon) or 'tidak ada'}",
        f"Skor Data      : {'belum ada' if data is None else angka(data)}",
        f"Keputusan      : {keputusan}",
        "Per bagian     : " + ", ".join(f"{h} {rentang(v)}" for h, v in bagian.items()),
        *(f"- {c}" for c in catatan),
    ])
    print(hasil)
    if a.tulis:
        berkas = pathlib.Path(a.laporan)
        teks = berkas.read_text(encoding="utf-8-sig")
        if teks.count("[SKOR]") != 1:
            sys.exit("Laporan harus punya tepat satu baris [SKOR]; hasil di atas belum ditulis")
        berkas.write_text(teks.replace("[SKOR]", f"```text\n{hasil}\n```"), encoding="utf-8")

if __name__ == "__main__":
    main()
