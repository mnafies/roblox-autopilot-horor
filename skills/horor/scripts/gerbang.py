"""Gerbang uji seram: menyiapkan lembarnya, lalu menghitung jawaban orang sungguhan.

python gerbang.py siapkan FOLDER_GAME --versi COMMIT --puncak "Lampu padam (menit 4)" [--puncak ...]
    [--isi "gelap, suara keras mendadak, dan dikejar monster"]
    [--batas-penguji 5] [--batas-takut 80] [--batas-lanjut 80] [--batas-aturan 50] [--batas-berhenti 1]
python gerbang.py hitung FOLDER_GAME
python gerbang.py tamat FOLDER_GAME

Skrip ini tidak pernah mengisi nilai. Sel yang kosong dilaporkan, bukan ditebak.
"""
import argparse
import datetime
import hashlib
import html
import pathlib
import re
import statistics
import sys

sys.stdout.reconfigure(encoding="utf-8")
sys.stderr.reconfigure(encoding="utf-8")

TEMPLAT = pathlib.Path(__file__).resolve().parents[3] / "templat" / "uji-seram"
HURUF = "ABCDEFGH"
TAKUT = 6
BERHENTI = {"tidak", "takut", "bingung", "kesal", "pusing", "lain"}
GAGAL_BERHENTI = {"bingung", "kesal", "pusing"}
UKURAN = [  # nama di HASIL.md, opsi, bawaan, akhiran
    ("Penguji baru paling sedikit", "penguji", 5, " orang"),
    ("Takut 6 atau lebih", "takut", 80, "%"),
    ("Ingin lanjut ke bab berikutnya", "lanjut", 80, "%"),
    ("Bisa menjelaskan aturan monster, lebih dari", "aturan", 50, "%"),
    ("Berhenti karena bingung, kesal, atau pusing, paling banyak", "berhenti", 1, " orang"),
]


def berhenti(pesan):
    sys.exit(pesan)


def baca(f):
    return f.read_text(encoding="utf-8") if f.exists() else ""


def tulis(f, teks):
    f.parent.mkdir(parents=True, exist_ok=True)
    f.write_text(teks, encoding="utf-8", newline="\n")


def baris_tabel(teks, awal):
    """Isi tabel yang kepalanya diawali kolom `awal`: nama kolom, lalu baris-barisnya."""
    kepala, isi = None, []
    for b in teks.splitlines():
        if not b.startswith("|"):
            if kepala:
                break
            continue
        sel = [s.strip() for s in b.strip().strip("|").split("|")]
        if kepala is None:
            kepala = sel if sel[0] == awal else None
        elif not set("".join(sel)) <= set("-: ") or sel[0] in HURUF and sel[0]:
            isi.append((sel + [""] * len(kepala))[:len(kepala)])
    return kepala, isi


def putaran_terakhir(studio):
    nomor = [int(m[1]) for d in (studio / "uji-seram").glob("putaran-*") if (m := re.fullmatch(r"putaran-(\d+)", d.name))]
    return max(nomor, default=0)


def kunci(teks):
    """Sidik puncak dan batas, supaya perubahan setelah dikunci ketahuan."""
    puncak = re.findall(r"^\d+\. (.+)$", teks.partition("## Puncak")[2].partition("## Batas")[0], re.M)
    batas = [tuple(b) for b in baris_tabel(teks.partition("## Batas")[2], "Ukuran")[1]]
    return hashlib.sha256(repr((puncak, batas)).encode()).hexdigest()[:8], puncak, dict(batas)


def tandai(studio, isi):
    f = studio / "STATUS.md"
    teks = baca(f)
    baru, n = re.subn(r"^- Uji seram:.*$", f"- Uji seram: {isi}", teks, count=1, flags=re.M)
    if n:
        tulis(f, baru)
    else:
        print("Baris `- Uji seram:` tidak ada di STATUS.md. Tambahkan: - Uji seram: " + isi)


RASA = [("Takut", "tidak sama sekali", "sangat takut"), ("Senang", "tidak sama sekali", "sangat senang"), ("Kesal", "tidak sama sekali", "sangat kesal")]


def skala(rasa, awal, akhir):
    angka = "".join(f'<span style="--n:{n}">{n}</span>' for n in range(10))
    return f'<div class="skala"><b>{rasa}</b><small>{awal}</small><div class="angka">{angka}</div><small>{akhir}</small></div>'


def contoh(ukuran, nilai):
    if ukuran not in ("takut", "lanjut", "aturan"):
        return ""
    return f", jadi {perlu(5, nilai) if ukuran != 'aturan' else 5 * nilai // 100 + 1} dari 5 orang"


def siapkan(a, studio):
    rating = re.search(r"^- Rating:\s*((Moderate|Restricted).*)$", baca(studio / "STATUS.md"), re.M)
    if not rating:
        berhenti("STATUS.md belum memuat rating game ini (Moderate atau Restricted). Selesaikan itu dulu.")
    if not 1 <= len(a.puncak) <= 3:  # lebih dari itu tidak muat di satu lembar pertanyaan
        berhenti("Sebutkan 1 sampai 3 puncak utama dari grafik tegang di LEVEL.md.")
    n = putaran_terakhir(studio)
    folder = studio / "uji-seram" / f"putaran-{n}"
    if n and not re.search(r"^- Hasil:", baca(folder / "HASIL.md"), re.M):
        if any(any(b[1:]) for b in baris_tabel(baca(folder / "HASIL.md"), "Penguji")[1]):
            berhenti(f"Putaran {n} sudah ada jawabannya. Hitung dulu, atau lanjutkan mengisinya. Batasnya tidak diubah lagi.")
    else:
        n += 1
    folder = studio / "uji-seram" / f"putaran-{n}"
    umur = "18" if rating[2] == "Restricted" else "16"
    puncak = [" ".join(p.split()).replace("|", "/") for p in a.puncak]
    nilai = {o: getattr(a, "batas_" + o) for _, o, _, _ in UKURAN}
    ganti = {
        "PUTARAN": str(n), "VERSI": a.versi, "RATING": rating[1].strip(), "TANGGAL": datetime.date.today().isoformat(),
        "PUNCAK": "\n".join(f"{i}. {p}" for i, p in enumerate(puncak, 1)),
        "BATAS": "\n".join(f"| {nama} | {nilai[o]}{akhir} |" for nama, o, _, akhir in UKURAN),
        "KOLOM": " | ".join(f"Takut {i} | Senang {i} | Kesal {i}" for i in range(1, len(puncak) + 1)),
        "GARIS": " | ".join(["---"] * 3 * len(puncak)),
        "BARIS": "\n".join(f"| {h} |" + "  |" * (5 + 3 * len(puncak)) for h in HURUF),
    }
    hasil = isi_templat("HASIL.md", ganti)
    tulis(folder / "HASIL.md", hasil.replace("{{KUNCI}}", kunci(hasil)[0]))
    aman = {k: html.escape(v) for k, v in ganti.items()} | {
        "UMUR": umur, "ISI": html.escape(a.isi), "KUNCI": kunci(hasil)[0],
        "PUNCAK_DAFTAR": "".join(f"<li>{html.escape(p)}</li>" for p in puncak),
        "PUNCAK_NILAI": "".join(f"<h3>{i}. {html.escape(p)}</h3>" + "".join(skala(*r) for r in RASA) for i, p in enumerate(puncak, 1)),
        "PUNCAK_AMAT": "".join(f"<tr><th>{html.escape(p)}</th><td></td><td></td></tr>" for p in puncak),
        "BATAS_BARIS": "".join(f"<tr><th>{html.escape(nama)}</th><td>{nilai[o]}{akhir}{contoh(o, nilai[o])}</td></tr>" for nama, o, _, akhir in UKURAN),
        "REKAP_KEPALA": "".join(f"<th>Puncak {i}<br><small>takut / senang / kesal</small></th>" for i in range(1, len(puncak) + 1)),
        "REKAP_BARIS": "".join(f"<tr><th>{h}</th>" + "<td></td>" * (5 + len(puncak)) + "</tr>" for h in HURUF),
    }
    tulis(folder / "lembar.html", isi_templat("lembar.html", aman))
    tandai(studio, f"menunggu penguji, putaran {n}, 0 penguji")
    print(f"Putaran {n} siap: {folder / 'lembar.html'}\nBatas yang dikunci hari ini:")
    print("\n".join(f"  {nama}: {nilai[o]}{akhir}" for nama, o, _, akhir in UKURAN))
    print("  Takut di yang sendirian dan di yang bersama: masing-masing paling sedikit 1 orang")


def isi_templat(nama, ganti):
    teks = baca(TEMPLAT / nama)
    for k, v in ganti.items():
        teks = teks.replace("{{" + k + "}}", v)
    return teks


def periksa_rahasia(teks, nama):
    if re.search(r"[\w.+-]+@[\w-]+\.\w+|(?<![\w-])\+?\d[\d ]{8,}\d(?![\w-])", teks):
        berhenti(f"{nama} memuat sesuatu yang mirip kontak (nomor atau email). Hapus dulu.")


def penguji(baris, nama):
    for b in baris:
        if b[0] not in HURUF or len(b[0]) != 1:
            berhenti(f"{nama}: \"{b[0]}\" harus satu huruf A sampai H, bukan nama.")
    terisi = [b for b in baris if any(b[1:])]
    if len({b[0] for b in terisi}) != len(terisi):
        berhenti(f"{nama}: ada huruf penguji yang dipakai dua kali.")
    return terisi


def perlu(jumlah, persen):
    return -(-jumlah * persen // 100)


def hitung(a, studio):
    n = putaran_terakhir(studio)
    if not n:
        berhenti("Belum ada putaran uji. Jalankan `siapkan` dulu.")
    f = studio / "uji-seram" / f"putaran-{n}" / "HASIL.md"
    teks = baca(f)
    periksa_rahasia(teks, "HASIL.md")
    sidik, puncak, batas = kunci(teks)
    tercatat = re.search(r"^- Dikunci: \S+, ([0-9a-f]{8})$", teks, re.M)
    if not tercatat or tercatat[1] != sidik:
        berhenti("Puncak atau batas di HASIL.md berubah setelah dikunci. Kembalikan seperti semula (lihat riwayat Git), lalu hitung lagi.")
    batas = {o: int(re.match(r"\d+", batas[nama])[0]) for nama, o, _, _ in UKURAN}
    kolom, baris = baris_tabel(teks, "Penguji")
    baris = [dict(zip(kolom, b)) for b in penguji(baris, "HASIL.md")]
    if not baris:
        berhenti("Belum ada jawaban di HASIL.md. Gerbang belum lulus, dan tidak ada yang bisa dihitung.")
    kosong, salah = [], []
    for b in baris:
        siapa = f"Penguji {b['Penguji']}"
        b["Main"] = b["Main"].lower()
        for k, v in b.items():
            if not v:
                kosong.append(f"{siapa}: {k}")
            elif re.match(r"(Takut|Senang|Kesal) \d", k) and not re.fullmatch(r"\d|-", v):
                salah.append(f"{siapa}: {k} harus 0 sampai 9, atau - kalau tidak sampai ke puncak itu")
            elif k in ("Baru", "Aturan monster", "Ingin lanjut") and v not in ("ya", "tidak"):
                salah.append(f"{siapa}: {k} harus ya atau tidak")
            elif k == "Main" and not re.fullmatch(r"sendiri|k\d", v):
                salah.append(f"{siapa}: Main harus sendiri, K1, atau K2")
            elif k == "Berhenti" and v not in BERHENTI:
                salah.append(f"{siapa}: Berhenti harus salah satu dari {', '.join(sorted(BERHENTI))}")
    if kosong or salah:
        berhenti("Belum bisa dihitung.\n" + "".join(f"  Belum dijawab, tanyakan ke owner. {k}\n" for k in kosong) + "".join(f"  Salah isi. {s}\n" for s in salah))

    baru = [b for b in baris if b["Baru"] == "ya"]
    jumlah = len(baru)
    sendirian = [b for b in baru if b["Main"] == "sendiri"]
    bersama = [b for b in baru if b["Main"] != "sendiri"]
    kelompok = [k for k in {b["Main"] for b in bersama} if sum(b["Main"] == k for b in baris) >= 2]
    takut = [b for b in baru if any(b[f"Takut {i}"] != "-" and int(b[f"Takut {i}"]) >= TAKUT for i in range(1, len(puncak) + 1))]
    banyak = {
        "takut": len(takut), "lanjut": sum(b["Ingin lanjut"] == "ya" for b in baru), "aturan": sum(b["Aturan monster"] == "ya" for b in baru),
        "berhenti": sum(b["Berhenti"] in GAGAL_BERHENTI for b in baru),
    }
    butuh = {"takut": perlu(jumlah, batas["takut"]), "lanjut": perlu(jumlah, batas["lanjut"]), "aturan": jumlah * batas["aturan"] // 100 + 1}
    cukup = jumlah >= batas["penguji"] and len(sendirian) >= 2 and kelompok
    ukuran = [
        ("Penguji baru", f"{jumlah} orang, perlu {batas['penguji']}", jumlah >= batas["penguji"]),
        ("Susunan", f"{len(sendirian)} sendirian dan {len(kelompok)} kelompok, perlu 2 dan 1", len(sendirian) >= 2 and bool(kelompok)),
        (f"Takut {TAKUT} atau lebih di salah satu puncak", f"{banyak['takut']} dari {jumlah}, perlu {butuh['takut']}", banyak["takut"] >= butuh["takut"]),
        ("Ingin lanjut ke bab berikutnya", f"{banyak['lanjut']} dari {jumlah}, perlu {butuh['lanjut']}", banyak["lanjut"] >= butuh["lanjut"]),
        ("Bisa menjelaskan aturan monster", f"{banyak['aturan']} dari {jumlah}, perlu {butuh['aturan']}", banyak["aturan"] >= butuh["aturan"]),
        ("Berhenti karena bingung, kesal, atau pusing", f"{banyak['berhenti']} orang, paling banyak {batas['berhenti']}", banyak["berhenti"] <= batas["berhenti"]),
        ("Yang takut di antara yang sendirian dan yang bersama", f"{sum(b in sendirian for b in takut)} dan {sum(b in bersama for b in takut)}, perlu 1 dan 1",
         any(b in sendirian for b in takut) and any(b in bersama for b in takut)),
    ]
    lulus = cukup and all(u[2] for u in ukuran)
    putusan = "LULUS" if lulus else "BELUM LULUS" if cukup else "BELUM LULUS (belum cukup terbukti: penguji baru kurang, atau belum ada yang sendirian dan berkelompok)"
    versi = re.search(r"^- Versi: (.*)$", teks, re.M)[1]
    blok = [f"## Uji seram putaran {n}: {putusan}", "", f"Versi {versi}, dihitung {datetime.date.today().isoformat()} dari `uji-seram/putaran-{n}/HASIL.md`.", "",
            "| Ukuran | Hasil | |", "| --- | --- | --- |", *(f"| {u} | {h} | {'Ya' if ok else 'Belum'} |" for u, h, ok in ukuran), "",
            "| Puncak | Takut (tengah) | Senang (tengah) | Kesal (tengah) | Sampai ke sini |", "| --- | --- | --- | --- | --- |"]
    for i, p in enumerate(puncak, 1):
        angka = [[int(b[f"{rasa} {i}"]) for b in baru if b[f"{rasa} {i}"] != "-"] for rasa in ("Takut", "Senang", "Kesal")]
        blok.append(f"| {p} | " + " | ".join(f"{statistics.median(x):g}" if x else "-" for x in angka) + f" | {len(angka[0])} dari {jumlah} |")
    tidak_lulus = 0
    for i in range(1, n + 1):
        lama = lulus if i == n else re.search(r"^- Hasil: LULUS", baca(f.parent.parent / f"putaran-{i}" / "HASIL.md"), re.M)
        tidak_lulus = 0 if lama else tidak_lulus + 1
    if tidak_lulus >= 2:
        blok += ["", "**Dua putaran belum lulus.** Berhenti, lalu usulkan ke owner perubahan ide, monster, atau pembukanya. Jangan hanya menambah kejutan."]
    elif not lulus and cukup:
        blok += ["", "Perbaiki penyebab terbesar, lalu uji ke orang baru. Kejutan hanya baru satu kali."]
    blok = "\n".join(blok)
    catat(studio, f"uji-seram-{n}", blok)
    baris_hasil = f"- Hasil: {putusan.split(' (')[0]}, {jumlah} penguji baru, dihitung {datetime.date.today().isoformat()}"
    teks = re.sub(r"^- Hasil:.*\n", "", teks, flags=re.M)
    tulis(f, re.sub(r"^(- Dikunci: .*)$", lambda m: m[1] + "\n" + baris_hasil, teks, count=1, flags=re.M))
    tandai(studio, f"{'lulus' if lulus else 'belum lulus'}, putaran {n}, {jumlah} penguji")
    print(blok)


def catat(studio, kode, blok):
    """Menaruh hasil di PLAYTEST.md. Hasil yang sama diganti, bukan ditambah."""
    f = studio / "PLAYTEST.md"
    teks = baca(f) or "# Catatan playtest\n\n<!-- hasil-uji -->\n"
    isi = f"<!-- {kode} -->\n{blok}\n<!-- /{kode} -->"
    baru, n = re.subn(rf"<!-- {kode} -->.*?<!-- /{kode} -->", lambda _: isi, teks, flags=re.S)
    if not n:
        baru = teks.replace("<!-- hasil-uji -->", "<!-- hasil-uji -->\n\n" + isi, 1) if "<!-- hasil-uji -->" in teks else teks.rstrip() + "\n\n<!-- hasil-uji -->\n\n" + isi + "\n"
    tulis(f, baru)


def tamat(a, studio):
    f = studio / "uji-seram" / "TAMAT.md"
    if not f.exists():
        tulis(f, isi_templat("TAMAT.md", {"BARIS": "\n".join(f"| {h} |" + "  |" * 6 for h in HURUF)}))
        berhenti(f"Belum ada catatan. Tabelnya sudah disiapkan: {f}\nIsi dari permainan orang sungguhan, lalu jalankan lagi.")
    teks = baca(f)
    periksa_rahasia(teks, "TAMAT.md")
    kolom, baris = baris_tabel(teks, "Penguji")
    baris = [dict(zip(kolom, b)) for b in penguji(baris, "TAMAT.md")]
    if not baris:
        berhenti("Belum ada catatan di TAMAT.md.")
    salah = [f"  Penguji {b['Penguji']}: {k}" for b in baris for k, v in b.items()
             if not v or k in ("Pertama kali", "Tamat") and v not in ("ya", "tidak") or k == "Menit" and not v.isdigit()]
    if salah:
        berhenti("Belum bisa dihitung. Kosong atau salah isi, tanyakan ke owner:\n" + "\n".join(salah))
    pertama = [b for b in baris if b["Pertama kali"] == "ya"]
    selesai = [int(b["Menit"]) for b in pertama if b["Tamat"] == "ya"]
    tengah = statistics.median(selesai) if selesai else 0
    cukup = len(selesai) >= 5 and tengah >= 90
    blok = [f"## Uji tamat: {'SUDAH' if cukup else 'BELUM'} memenuhi syarat", "", f"Dihitung {datetime.date.today().isoformat()} dari `uji-seram/TAMAT.md`.", "",
            "| Ukuran | Hasil | |", "| --- | --- | --- |",
            f"| Tamat untuk pertama kali | {len(selesai)} dari {len(pertama)} orang, perlu 5 | {'Ya' if len(selesai) >= 5 else 'Belum'} |",
            f"| Waktu tengah sampai tamat | {tengah:g} menit, perlu 90 | {'Ya' if tengah >= 90 else 'Belum'} |"]
    berhenti_di = [f"- Penguji {b['Penguji']} berhenti di bab {b['Berhenti di bab']}: {b['Alasan']}" for b in pertama if b["Tamat"] == "tidak"]
    if berhenti_di:
        blok += ["", *berhenti_di]
    if selesai and tengah < 90:
        blok += ["", "Tambahkan isi yang bermakna, bukan jalan bolak-balik, kejaran yang diulang, atau waktu tunggu."]
    catat(studio, "uji-tamat", "\n".join(blok))
    print("\n".join(blok))


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    s = p.add_subparsers(dest="perintah", required=True)
    for nama, fungsi in (("siapkan", siapkan), ("hitung", hitung), ("tamat", tamat)):
        q = s.add_parser(nama)
        q.add_argument("folder")
        q.set_defaults(fungsi=fungsi)
        if nama == "siapkan":
            q.add_argument("--versi", required=True)
            q.add_argument("--puncak", action="append", required=True)
            q.add_argument("--isi", default="gelap, suara keras mendadak, dan dikejar monster")
            for _, o, bawaan, _ in UKURAN:
                q.add_argument(f"--batas-{o}", type=int, default=bawaan)
    a = p.parse_args()
    studio = pathlib.Path(a.folder).resolve() / "docs" / "studio"
    if not (studio / "STATUS.md").exists():
        berhenti(f"Bukan folder game: {studio / 'STATUS.md'} tidak ada.")
    a.fungsi(a, studio)


if __name__ == "__main__":
    main()
