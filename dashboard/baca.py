"""Membaca berkas satu proyek game menjadi data untuk dashboard. Modul ini tidak pernah menulis.

Data proyek berasal dari berkas proyek. Pemakaian berasal dari penghitung lokal. Yang susunannya tidak dikenali tetap dikirim apa adanya bersama peringatan.
"""
import datetime
import hashlib
import json
import os
import pathlib
import re
import sqlite3
import subprocess
import threading
import wave

import usage
import handoff

RUMAH = pathlib.Path.home() / ".roblox-autopilot-horor"
STUDIO = "docs/studio"
AKAR_BOLEH = (("docs", "studio"), ("docs", "audit"), ("art-source",), ("peluncuran",))
LEWATI = {"__pycache__", "node_modules"}

GAMBAR = {".png", ".jpg", ".jpeg", ".webp", ".gif", ".svg", ".avif"}
AUDIO = {".wav", ".mp3", ".ogg", ".flac", ".m4a"}
VIDEO = {".mp4", ".webm", ".mov"}
MODEL = {".glb", ".gltf", ".fbx", ".obj"}
MEDIA = GAMBAR | AUDIO | VIDEO | MODEL
HALAMAN = {".html", ".htm"}
ALAT = {".blend": "Blender", ".figcraft": "FigCraft", ".vectorcraft": "VectorCraft", ".pcraft": "PhotoCraft",
        ".scraft": "SoundCraft", ".tcraft": "TextureCraft", ".effectcraft": "EffectCraft", ".filmcraft": "FilmCraft",
        ".solidcraft": "SolidCraft", ".materialcraft": "MaterialCraft"}
TAHAP = ["A", "B", "C", "persiapan", "1 Prototipe", "2 Contoh jadi", "3 Fitur lengkap", "4 Isi lengkap",
         "5 Calon rilis", "siap review", "siap publik", "terbit"]
PERINTAH = ["ide", "ide", "ide", "buat", "buat", "buat", "buat", "buat", "buat", "revisi", "rilis", "update"]

# Kata seperti "cookie" wajar di nama gambar game memasak, jadi hanya berlaku untuk berkas yang bukan media.
NAMA_RAHASIA = re.compile(r"^\.env|\.env$|\.(key|pem|pfx|p12|jks|keystore|ppk|kdbx)$|^id_(rsa|dsa|ecdsa|ed25519)", re.I)
KATA_RAHASIA = re.compile(r"cookie|credential|roblosecurity|(?<![a-z])(secret|token|password|passwd|sandi)s?(?![a-z])", re.I)
ISI_RAHASIA = re.compile(
    r"_\|WARNING:-DO-NOT-SHARE[^\s\"'`<]*"
    r"|-----BEGIN [A-Z ]*PRIVATE KEY-----.*?(?:-----END [A-Z ]*PRIVATE KEY-----|\Z)"
    r"|\bgh[opsur]_[A-Za-z0-9]{20,}|\bgithub_pat_[A-Za-z0-9_]{20,}|\bsk-[A-Za-z0-9_-]{20,}|\bAKIA[0-9A-Z]{16}\b"
    r"|\bAIza[0-9A-Za-z_-]{30,}", re.S)


def sensor(teks):
    return ISI_RAHASIA.sub("[disembunyikan]", teks)


def nama_rahasia(nama):
    p = pathlib.PurePath(nama)
    return bool(NAMA_RAHASIA.search(nama) or (p.suffix.lower() not in MEDIA and KATA_RAHASIA.search(nama)))


def bagian_boleh(bagian):
    """Aturan nama untuk tiap potongan jalur. Dipakai pada jalur yang diminta dan pada jalur aslinya."""
    parts = tuple(b.lower() for b in bagian)
    if parts[:2] == ("art-source", "suara") and len(parts) > 2 and parts[2] in ("private", "blind"):
        return False
    return (any(tuple(b.lower() for b in bagian[:len(a)]) == a for a in AKAR_BOLEH)
            and not any(b in ("", ".", "..") or b.startswith(".") or b != b.rstrip(". ") or nama_rahasia(b) for b in bagian))


def tertaut(p):
    """Symlink atau junction Windows."""
    return os.path.islink(p) or getattr(os.lstat(p), "st_reparse_tag", 0) == 0xA0000003


def iso(detik):
    return datetime.datetime.fromtimestamp(detik).astimezone().isoformat(timespec="seconds")


# ---------- Markdown dengan susunan tetap ----------

def tanpa_pagar(teks):
    """Kosongkan isi blok kode supaya contoh di dalamnya tidak terbaca sebagai data. Nomor baris tetap."""
    hasil, pagar = [], None
    for b in teks.split("\n"):
        m = re.match(r"\s*(```+|~~~+)", b)
        if pagar:
            if m and m[1].startswith(pagar):
                pagar = None
            hasil.append("")
        elif m:
            pagar = m[1]
            hasil.append("")
        else:
            hasil.append(b)
    return "\n".join(hasil)


def bagian(teks):
    """{judul ##: isi}, menurut urutan di berkas."""
    hasil, polos = {}, tanpa_pagar(teks).split("\n")
    asli, judul, awal = teks.split("\n"), None, 0
    for i, b in enumerate(polos + ["## "]):
        if b.startswith("## "):
            if judul is not None:
                hasil[judul] = "\n".join(asli[awal:i]).strip()
            judul, awal = b[3:].strip(), i + 1
    return hasil


def kosong(isi):
    """Bagian yang isinya hanya "belum" atau "tidak ada"."""
    isi = (isi or "").strip()
    return not isi or (not re.search(r"^\s*([-*|]|\d+\.)\s", isi, re.M)
                       and bool(re.match(r"(belum|tidak ada|kosong|-$)", isi, re.I)))


def cari_bagian(b, *awalan):
    return next((v for k, v in b.items() if k.lower().startswith(awalan)), "")


def tabel(isi):
    """Tabel Markdown pertama: {kepala, baris}, atau None."""
    baris = [x.strip() for x in tanpa_pagar(isi).split("\n")]
    for i in range(len(baris) - 1):
        if baris[i].startswith("|") and re.fullmatch(r"\|(\s*:?-+:?\s*\|)+", baris[i + 1]):
            def sel(x):
                return [s.strip().replace("\\|", "|") for s in re.split(r"(?<!\\)\|", x.strip("|") if not x.endswith("\\|") else x[1:])]
            kepala, isi_tabel = sel(baris[i]), []
            for x in baris[i + 2:]:
                if not x.startswith("|"):
                    break
                s = sel(x)
                isi_tabel.append((s + [""] * len(kepala))[:len(kepala)])
            return {"kepala": kepala, "baris": isi_tabel}
    return None


def butir(isi):
    """Butir daftar tingkat pertama: teks, tanda centang, nomor baris, dan isian di bawahnya."""
    hasil = []
    for i, b in enumerate(tanpa_pagar(isi).split("\n")):
        m = re.match(r"(?:[-*]|\d+\.) (?:\[([ xX])\] )?(.*)", b)
        if m:
            hasil.append({"teks": m[2].strip(), "centang": None if m[1] is None else m[1] != " ", "baris": i, "isian": {}})
        elif hasil and b.startswith((" ", "\t")) and b.strip():
            m = re.match(r"\s+[-*] ([A-Z][^:`]{1,30}): *(.*)", b)
            if m:
                hasil[-1]["isian"][m[1].strip().lower()] = m[2].strip()
            elif hasil[-1]["isian"]:
                k = list(hasil[-1]["isian"])[-1]
                hasil[-1]["isian"][k] += "\n" + b.strip()
            else:
                hasil[-1]["teks"] += " " + b.strip()
    return hasil


def polos(teks):
    return re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1", re.sub(r"[*`]|(?<!\w)_|_(?!\w)", "", teks)).strip()


_commit = {}


class Proyek:
    def __init__(self, data):
        self.id, self.nama = data["id"], data["nama"]
        self.folder = pathlib.Path(data["folder"])
        self.baca_saja = bool(data.get("baca_saja"))

    # ---------- berkas ----------

    def aman(self, rel, folder=False):
        """Jalur asli di dalam proyek, atau None. Semua pembacaan lewat sini."""
        if not isinstance(rel, str) or re.search(r"[\\:\x00-\x1f]", rel) or not bagian_boleh(rel.split("/")):
            return None
        try:
            akar = self.folder.resolve(strict=True)
            p = (akar / rel).resolve(strict=True)
            asli = p.relative_to(akar)
        except (OSError, ValueError):
            return None
        if not bagian_boleh(asli.parts) or not (p.is_dir() if folder else p.is_file()):
            return None
        return p

    def publik(self, rel):
        path = self.aman(rel)
        if path is None:
            return None
        actual = path.relative_to(self.folder.resolve()).as_posix().lower()
        if actual.startswith("art-source/suara/"):
            if actual.startswith("art-source/suara/takes/") or path.suffix.lower() in (".json", ".jsonl", ".csv"):
                return None
        return path

    def teks(self, rel):
        p = self.aman(rel)
        if not p:
            return ""
        return sensor(p.read_bytes().decode("utf-8-sig", errors="replace").replace("\r\n", "\n"))

    def daftar(self, rel):
        """Semua berkas di bawah satu folder, tanpa tautan, titik, dan rahasia: [(jalur, stat)]."""
        awal = self.aman(rel, folder=True)
        hasil = []
        for dari, sub, isi in os.walk(awal) if awal else ():
            d = pathlib.Path(dari).relative_to(self.folder.resolve()).as_posix()
            if d.lower() == "art-source/suara":
                # Keep private auditions and thousands of intermediate takes out of dashboard scans.
                sub[:] = [s for s in sub if s.lower() not in ("blind", "private", "takes")]
            sub[:] = sorted(s for s in sub if s not in LEWATI and not s.startswith(".") and not tertaut(os.path.join(dari, s)))
            for f in sorted(isi):
                if not f.startswith(".") and not nama_rahasia(f):
                    try:
                        hasil.append((f"{d}/{f}", os.stat(os.path.join(dari, f))))
                    except OSError:
                        pass
        return hasil

    def semua(self):
        return [x for a in AKAR_BOLEH for x in self.daftar("/".join(a))]

    def berkas(self, rel, st=None):
        p = self.aman(rel)
        if not p:
            return None
        st = st or p.stat()
        return {"jalur": rel, "nama": pathlib.PurePosixPath(rel).name, "macam": macam(rel), "ukuran": st.st_size,
                "diubah": iso(st.st_mtime), "versi": f"{st.st_mtime_ns:x}"}

    def sidik(self):
        """Berubah kalau ada berkas proyek, commit, aktivitas, atau cadangan yang berubah."""
        h = hashlib.sha1()
        for rel, st in self.semua():
            h.update(f"{rel}|{st.st_size}|{st.st_mtime_ns}\n".encode())
        for p in (self.folder / "art-source/suara/takes", handoff.registry(self.folder), usage.database(self.folder), self.folder / ".git/logs/HEAD", RUMAH / "aktivitas" / f"{self.id}.json", folder_cadangan()):
            try:
                h.update(str(p.stat().st_mtime_ns).encode())
            except OSError:
                pass
        for d in cadangan_mentah():
            h.update(str(d).encode())
        return h.hexdigest()

    # ---------- Git ----------

    def commit(self, jumlah=300):
        if not (self.folder / ".git").exists():
            return []
        try:
            k = (self.id, jumlah, (self.folder / ".git/logs/HEAD").stat().st_mtime_ns)
        except OSError:
            k = None
        if k and k in _commit:
            return _commit[k]
        try:
            r = subprocess.run(["git", "--no-optional-locks", "-c", "core.fsmonitor=false", "-C", str(self.folder), "log",
                                f"-{jumlah}", "--no-show-signature", "--pretty=format:%h%x1f%cI%x1f%s"], capture_output=True,
                               text=True, encoding="utf-8", errors="replace", timeout=20,
                               creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
        except (OSError, subprocess.TimeoutExpired):
            return []
        hasil = [dict(zip(("kode", "waktu", "pesan"), sensor(b).split("\x1f"))) for b in r.stdout.split("\n") if b.count("\x1f") == 2]
        if k and not r.returncode:
            _commit[k] = hasil
        return hasil

    # ---------- STATUS.md dan aktivitas ----------

    @staticmethod
    def isian_pasti(isian, nama):
        """Isi satu baris kepala STATUS.md. None kalau barisnya tidak ada, "" kalau belum diisi."""
        v = isian.get(nama)
        return None if v is None else "" if v.lower() == "belum" else polos(v)

    def status(self):
        teks = self.teks(f"{STUDIO}/STATUS.md")
        b = bagian(teks)
        kepala = tanpa_pagar(teks).split("\n## ")[0]
        isian = {x["teks"].split(":", 1)[0].strip().lower(): x["teks"].split(":", 1)[1].strip()
                 for x in butir(kepala) if ":" in x["teks"]}
        lama = {polos(k): v for k, v in isian.items()}
        peringatan = []

        def isi(judul, *lain):
            v = cari_bagian(b, judul)
            if not v:
                v = next((v.lstrip("* ") for k, v in lama.items() if k.startswith(lain)), "") if lain else ""
            return "" if kosong(v) else v

        tahap = isian.get("tahap", "")
        if not tahap:
            m = re.search(r"\*\*Tahap:?\s*([^*]+)\*\*", teks)
            tahap = m[1].strip() if m else ""
        ke = next((i for i, t in enumerate(TAHAP) if tahap.lower() == t.lower()), None)
        if ke is None and re.match(r"[1-5]\b", tahap) and isian.get("tahap"):
            ke = 3 + int(tahap[0])
        if not teks:
            peringatan.append("STATUS.md belum ada atau tidak bisa dibaca.")
        elif ke is None:
            peringatan.append("STATUS.md memakai susunan yang berbeda dari templat, jadi sebagian isinya ditampilkan apa adanya.")

        mentah = isi("menunggu owner", "perlu dari pemilik", "menunggu")
        menunggu = [{"teks": x["teks"], "jawab": polos(x["isian"].get("jawab", ""))} for x in butir(mentah)] if mentah else []
        if mentah and not menunggu:
            menunggu = [{"teks": mentah, "jawab": ""}]
        judul = isian.get("game", "")
        if judul.lower() in ("", "belum"):
            m = re.search(r"\*\*Game[^:*]*:\*\* *([^\n]+)", teks)
            judul = "" if m is None or ke is None else m[1]
        return {
            "demo": isian.get("lingkungan","").lower() == "demo",
            "judul": polos(judul) or self.nama, "tahap": tahap or "tidak diketahui", "tahap_ke": ke,
            "langkah": isian.get("langkah terakhir", ""),
            "rating": self.isian_pasti(isian, "rating"), "bab": self.isian_pasti(isian, "bab"), "uji_seram": self.isian_pasti(isian, "uji seram"),
            "persetujuan": [{"nama": n, "nilai": v or "belum", "sudah": bool(v) and not v.lower().startswith("belum")}
                            for k, n in (("persetujuan 1", "Arah game"), ("persetujuan 2", "Rancangan menyeluruh"), ("persetujuan 3", "Game jadi"))
                            for v in [next((v for a, v in isian.items() if a.startswith(k)), "")]] if ke is not None else [],
            "menunggu": menunggu,
            "sedang": isi("sedang dikerjakan"),
            "hasil": isi("hasil terakhir", "hasil terakhir"),
            "berikutnya": isi("berikutnya", "tugas berikutnya"),
            "hambatan": isi("hambatan"),
            "belum_diuji": isi("belum diuji", "belum diuji"),
            "performa": tabel(cari_bagian(b, "angka performa")),
            "riwayat_tahap": tabel(cari_bagian(b, "riwayat tahap")),
            "perintah": f"/roblox-autopilot-horor:{PERINTAH[ke]}" if ke is not None else "",
            "peringatan": peringatan, "mentah": teks if ke is None else "",
        }

    def aktivitas(self):
        """Fakta saja: kapan sesuatu terakhir terjadi. Tidak menebak apakah agent masih bekerja."""
        hasil = {"agent": None, "menunggu": None, "berkas": None, "commit": None}
        try:
            d = json.loads((RUMAH / "aktivitas" / f"{self.id}.json").read_text(encoding="utf-8"))
            hasil["agent"] = {"waktu": d["waktu"], "kejadian": d["kejadian"]}
            hasil["menunggu"] = d.get("menunggu")
        except (OSError, ValueError, KeyError, TypeError):
            pass
        baru = max(self.semua(), key=lambda x: x[1].st_mtime, default=None)
        if baru:
            hasil["berkas"] = {"waktu": iso(baru[1].st_mtime), "jalur": baru[0]}
        c = self.commit()
        if c:
            hasil["commit"] = c[0]
        return hasil

    # ---------- BACKLOG.md ----------

    def bukti(self, teks):
        """Berkas yang disebut di teks dan benar-benar ada."""
        hasil = []
        for a, b in re.findall(r"\]\(([^)\s]+)\)|`([^`\n]+)`", teks):
            j = (a or b).lstrip("./").replace("\\", "/")
            for awal in (f"{STUDIO}/", "", "art-source/"):
                f = self.berkas(awal + j) if "." in j else None
                if f and f not in hasil:
                    hasil.append(f)
                if f:
                    break
        return hasil

    def tugas(self, *, history=True):
        kolom = {"menunggu": (), "dikerjakan": ("sedang",), "selesai": ("selesai",), "terhambat": ("terhambat", "hambatan")}
        commit, hasil = self.commit() if history else [], []
        for judul, isi in bagian(self.teks(f"{STUDIO}/BACKLOG.md")).items():
            kol = next((k for k, a in kolom.items() if a and judul.lower().startswith(a)), "menunggu")
            for x in butir(isi):
                nanti = judul.lower().startswith("nanti")
                if x["centang"] is None and not nanti and not x["isian"]:
                    continue
                teks, isian = x["teks"], x["isian"]
                pisah = list(re.finditer(r"(?:\*\*)?\b(Selesai jika|Bukti|Belum diuji|Hambatan)\b[^:.*]{0,40}:(?:\*\*)?", teks))
                for n, m in enumerate(pisah):
                    akhir = pisah[n + 1].start() if n + 1 < len(pisah) else len(teks)
                    isian.setdefault(m[1].lower(), teks[m.end():akhir].strip())
                nama = teks[:pisah[0].start()] if pisah else teks
                m = re.match(r"\**([A-Z]{1,2}\d{1,4})\**[:.]?\s+(.*)", nama, re.S)
                nomor, nama = (m[1], m[2]) if m else ("", nama)
                if nama.lower().startswith("nanti:"):
                    nanti, nama = True, nama[6:].strip()
                bukti = isian.get("bukti", "")
                kode = re.findall(r"\b[0-9a-f]{7,40}\b", isian.get("commit", ""))
                terkait = [c for c in commit if any(k.startswith(c["kode"]) or c["kode"].startswith(k) for k in kode)
                           or nomor and re.search(rf"\b{nomor}\b", c["pesan"])]
                hasil.append({
                    "nomor": nomor, "nama": nama.strip().rstrip("."), "kolom": "selesai" if x["centang"] else kol, "nanti": nanti,
                    "profil": isian.get("profil", "").lower(), "setelah": isian.get("setelah", ""), "akses": isian.get("akses", ""),
                    "pemilik": isian.get("pemilik", ""), "pemeriksa": isian.get("pemeriksa", ""),
                    "kelompok": judul, "tahap": isian.get("tahap", ""), "selesai_jika": isian.get("selesai jika", ""),
                    "bukti": "" if kosong(bukti) else bukti, "berkas": self.bukti(bukti),
                    "belum_diuji": "" if kosong(isian.get("belum diuji", "")) else isian["belum diuji"],
                    "hambatan": isian.get("hambatan", ""), "commit": terkait[:5],
                })
        return hasil

    def progres(self, tugas):
        hitung = [t for t in tugas if not t["nanti"]]
        selesai = [t for t in hitung if t["kolom"] == "selesai"]
        terbukti = [t for t in selesai if t["berkas"] and all(f["ukuran"] for f in t["berkas"])]
        return {"total": len(hitung), "selesai": len(selesai), "terbukti": len(terbukti),
                "persen": round(100 * len(terbukti) / len(hitung)) if hitung else None}

    def catatan(self):
        hasil = []
        for judul, isi in bagian(self.teks(f"{STUDIO}/CATATAN.md")).items():
            m = re.match(r"(C\d+): *(.*)", judul)
            if m:
                f = dict(re.findall(r"^- (Status|Tentang|Dibuat|Jawaban): *(.*)$", isi, re.M))
                hasil.append({"nomor": m[1], "judul": m[2], "status": f.get("Status", "tidak diketahui"),
                              "tentang": f.get("Tentang", ""), "dibuat": f.get("Dibuat", ""),
                              "isi": "\n".join(re.findall(r"^\s*> ?(.*)$", isi, re.M)),
                              "jawaban": "" if kosong(f.get("Jawaban", "")) else f["Jawaban"]})
        return hasil[::-1]

    # ---------- halaman ----------

    def ikon(self):
        calon = [(r, s) for r, s in self.daftar("peluncuran") + self.daftar("art-source/export")
                 if pathlib.PurePosixPath(r).suffix.lower() in GAMBAR and re.search(r"(game-?_?icon|ikon-?_?game|/ikon)", r, re.I)]
        return self.berkas(*calon[0]) if calon else None

    def kartu(self):
        dasar = {"id": self.id, "nama": self.nama, "folder": str(self.folder), "baca_saja": self.baca_saja}
        if not self.folder.is_dir():
            return dasar | {"judul": self.nama, "hilang": True}
        s = self.status()
        cover = next((self.berkas(r, st) for r, st in self.daftar("peluncuran")
                      if macam(r) == "gambar" and re.search("cover|hero|thumbnail|sampul", r, re.I)), None)
        return dasar | {"sampul": cover, "judul": s["judul"], "tahap": s["tahap"], "tahap_ke": s["tahap_ke"], "menunggu": s["menunggu"],
                        "rating": s["rating"], "bab": s["bab"], "uji_seram": s["uji_seram"],
                        "progres": self.progres(self.tugas(history=False)), "aktivitas": self.aktivitas(), "ikon": self.ikon()}

    def pemakaian(self):
        path = usage.database(self.folder)
        if self.baca_saja:
            return None
        try:
            host = (handoff.status(self.folder) or {}).get("platform") or "claude"
            if not path.exists():
                return usage.summary(None, usage.policy(self.folder), host)
            db = sqlite3.connect(path.as_uri() + "?mode=ro", uri=True, timeout=.2)
            try:
                return usage.summary(db, usage.policy(self.folder), host)
            finally:
                db.close()
        except (ValueError, sqlite3.Error, OSError):
            return None

    def ringkasan(self):
        t = self.tugas(history=False)
        try:
            owner = None if self.baca_saja else handoff.status(self.folder)
        except (OSError, sqlite3.Error, ValueError):
            owner = None
        return {"status": self.status(), "handoff": owner, "pemakaian": self.pemakaian(), "progres": self.progres(t), "aktivitas": self.aktivitas(),
                "dikerjakan": [x for x in t if x["kolom"] == "dikerjakan"], "terhambat": [x for x in t if x["kolom"] == "terhambat"],
                "catatan": self.catatan()}

    def halaman_progres(self):
        t, s = self.tugas(), self.status()
        b = bagian(self.teks(f"{STUDIO}/BACKLOG.md"))
        tak_terbaca = "" if t or not b or all(kosong(v) or len(v) < 200 for v in b.values()) else self.teks(f"{STUDIO}/BACKLOG.md")
        return {"tugas": t, "progres": self.progres(t), "tahap": TAHAP, "tahap_ke": s["tahap_ke"], "tahap_teks": s["tahap"],
                "riwayat_tahap": s["riwayat_tahap"], "ada": bool(b), "mentah": tak_terbaca}

    def rancangan(self):
        s = self.status()
        kelompok = {}
        for nama, arti in (("pilihan", "Pilihan arah"), ("rancangan", "Rancangan menyeluruh")):
            f = [self.berkas(r, st) for r, st in self.daftar(f"{STUDIO}/{nama}")]
            kelompok[nama] = {"arti": arti, "halaman": [x for x in f if x["macam"] == "halaman"],
                              "media": [x for x in f if x["macam"] in ("gambar", "audio", "video", "model")]}
        lain = [self.berkas(r, st) for r, st in self.daftar(STUDIO)
                if macam(r) == "halaman" and not r.startswith((f"{STUDIO}/pilihan/", f"{STUDIO}/rancangan/", f"{STUDIO}/uji-seram/"))]
        return {"kelompok": kelompok, "lain": lain, "persetujuan": s["persetujuan"], "menunggu": s["menunggu"],
                "blueprint": self.teks(f"{STUDIO}/BLUEPRINT.md")}

    def dokumen(self):
        urut = ["STATUS", "BLUEPRINT", "HARAPAN", "GDD", "BACKLOG", "KEPUTUSAN"]
        hasil = []
        for r, st in self.daftar(STUDIO):
            f = self.berkas(r, st)
            if f and f["macam"] in ("dokumen", "teks", "halaman"):
                t = self.teks(r) if f["macam"] == "dokumen" else ""
                m = re.search(r"^# (.+)$", t, re.M)
                f["judul"] = polos(m[1]) if m else f["nama"]
                f["belum_diisi"] = bool(t) and self.belum_diisi(t)
                hasil.append(f)
        def kunci(f):
            batang = pathlib.PurePosixPath(f["nama"]).stem
            return f["jalur"].count("/"), urut.index(batang) if batang in urut else 99, f["jalur"].lower()
        return {"dokumen": sorted(hasil, key=kunci)}

    @staticmethod
    def belum_diisi(t):
        b = bagian(t)
        return bool(b) and all(re.match(r"(belum|tidak ada|kosong)", v, re.I) and "\n" not in v.strip() for v in b.values())

    def satu_dokumen(self, rel):
        if not self.publik(rel):
            return None
        f = self.berkas(rel)
        if not f or f["macam"] not in ("dokumen", "teks"):
            return None
        mentah = self.aman(rel).read_bytes()
        try:
            mentah.decode("utf-8-sig")
            peringatan = ""
        except UnicodeDecodeError:
            peringatan = "Sebagian huruf di berkas ini tidak bisa dibaca, jadi isinya ditampilkan apa adanya."
        return f | {"isi": self.teks(rel), "peringatan": peringatan, "lokasi": str(self.aman(rel))}

    def aset(self):
        baris, indeks = [], {}
        t = tabel(self.teks("art-source/ASSETS.md"))
        berkas = [(r, st) for r, st in self.daftar("art-source") if macam(r) in ("gambar", "audio", "video", "model", "sumber")]
        ada = {r.lower(): r for r, _ in berkas}
        for sel in t["baris"] if t else []:
            b = dict(zip((k.lower() for k in t["kepala"]), sel))
            sebut = [x.lstrip("./") for x in re.findall(r"`([^`]+)`", " ".join(sel))]
            for k in ("berkas sumber", "hasil ekspor", "sumber"):
                sebut += [x.strip("` ") for x in b.get(k, "").split(",") if "." in x]
            sebut = list(dict.fromkeys(x if x.startswith("art-source/") else f"art-source/{x}" for x in sebut))
            nyata = [ada[x.lower()] for x in sebut if x.lower() in ada]
            jadi = [x for x in nyata if macam(x) != "sumber"]
            if not jadi:  # daftar lama hanya menyebut sumbernya: cocokkan ekspor yang bernama sama
                batang = {pathlib.PurePosixPath(x).stem.lower() for x in nyata}
                jadi = [r for r, _ in berkas if macam(r) != "sumber" and pathlib.PurePosixPath(r).stem.lower() in batang]
            id_roblox = next((v for k, v in b.items() if k in ("id roblox", "asset id")), "")
            id_roblox = id_roblox if re.fullmatch(r"\d{5,}", id_roblox) else ""
            alat = b.get("alat") or next((ALAT[s] for x in sebut for s in [pathlib.PurePosixPath(x).suffix.lower()] if s in ALAT), "")
            data = {"nama": polos(b.get("nama") or b.get("aset") or (sel[0] if sel else "")), "jenis": b.get("jenis", "").lower(),
                    "alat": alat, "status": (b.get("status") or ("diunggah" if id_roblox else "siap" if jadi else "rencana")).lower(),
                    "id_roblox": id_roblox, "dipakai": b.get("dipakai oleh", ""), "didapat": b.get("didapat", ""),
                    "tag": b.get("tag", ""), "bab": b.get("bab", ""), "versi_aset": b.get("versi", ""),
                    "optimasi": b.get("optimasi", ""), "lisensi": b.get("lisensi", ""), "sumber": [x for x in nyata if macam(x) == "sumber"]}
            for r in jadi:
                indeks.setdefault(r, data)
            if not jadi:
                baris.append(data | {"berkas": None, "jenis": data["jenis"] or "tidak tercatat",
                                     "hilang": data["status"] not in ("rencana", "dikerjakan") and any(macam(x) != "sumber" for x in sebut)})
        for r, st in berkas:
            m = macam(r)
            if m == "sumber":
                continue
            d = indeks.get(r)
            data = dict(d) if d else {"nama": pathlib.PurePosixPath(r).stem, "jenis": "", "alat": "", "status": "belum tercatat",
                                      "id_roblox": "", "dipakai": "", "didapat": "", "lisensi": "", "sumber": []}
            data["jenis"] = data["jenis"] or tebak_jenis(r, m, self.folder)
            data["alat"] = data["alat"] or "tidak tercatat"
            baris.append(data | {"berkas": self.berkas(r, st)})
        return {"aset": baris, "ada_daftar": bool(t), "sumber": [self.berkas(r, st) for r, st in berkas if macam(r) == "sumber"]}

    def hasil(self):
        tugas = {t["nomor"]: t for t in self.tugas() if t["nomor"]}
        rancang = {}
        for r, st in self.daftar(f"{STUDIO}/rancangan"):
            m = re.match(r"(R\d+)\b", pathlib.PurePosixPath(r).name)
            if m and macam(r) in ("gambar", "video"):
                rancang.setdefault(m[1], self.berkas(r, st))
        kelompok, banding, terpakai = {}, [], set()
        for r, st in self.daftar(STUDIO):
            if macam(r) not in ("gambar", "video") or r.startswith((f"{STUDIO}/pilihan/", f"{STUDIO}/rancangan/")):
                continue
            f = self.berkas(r, st)
            t = next((tugas[b] for b in re.findall(r"[A-Z]{1,2}\d{1,4}", r) if b in tugas), None)
            m = re.search(r"tahap-?([1-5])", r, re.I)
            nama = (t["tahap"] if t and t["tahap"] else next((x for x in TAHAP if m and x.startswith(m[1])), "")) or "Tahap tidak tercatat"
            f["tugas"] = f"{t['nomor']} {t['nama']}" if t else ""
            kelompok.setdefault(nama, []).append(f)
            m = re.match(r"(R\d+)\b", f["nama"])
            if m and m[1] in rancang:
                banding.append({"nomor": m[1], "rancangan": rancang[m[1]], "jadi": f, "tahap": nama})
                terpakai.add(m[1])
        urut = sorted(kelompok, key=lambda k: (k not in TAHAP, -TAHAP.index(k) if k in TAHAP else 0))
        return {"kelompok": [{"tahap": k, "berkas": kelompok[k]} for k in urut], "banding": banding,
                "tanpa_hasil": [{"nomor": k, "rancangan": v} for k, v in sorted(rancang.items()) if k not in terpakai]}

    def kualitas(self):
        laporan, audit = [], []
        for r, st in self.daftar(STUDIO):
            if macam(r) != "dokumen" or not r.startswith((f"{STUDIO}/bukti/", f"{STUDIO}/qa")):
                continue
            t = self.teks(r)
            h = re.search(r"^Hasil: *(.+)$", t, re.M)
            temuan = []
            for m in re.finditer(r"^- \[(Berat|Sedang|Ringan)\] *(.+(?:\n[ \t]+\S.*)*)", t, re.M):
                baris = [x.strip() for x in m[2].split("\n")]
                s = next((x[7:].strip() for x in baris if x.lower().startswith("status:")), "terbuka")
                temuan.append({"berat": m[1], "teks": baris[0], "rinci": "\n".join(x for x in baris[1:] if not x.lower().startswith("status:")),
                               "status": s, "terbuka": not re.match(r"(?i)^(selesai|ditutup|terverifikasi|diperbaiki|lulus)\b", s)})
            if h or temuan:
                belum = re.search(r"^Belum diuji: *(.+)$", t, re.M)
                laporan.append({"berkas": self.berkas(r, st), "hasil": h[1].strip() if h else "tidak tertulis", "temuan": temuan,
                                "cheat": bool(re.search(r"cheat|curang", r, re.I)), "belum_diuji": belum[1] if belum else ""})
        for r, st in self.daftar(f"{STUDIO}/audit") + self.daftar("docs/audit"):
            t = self.teks(r)
            m = re.search(r"Skor Ketagihan *: *([\d-]+) */ *100 *Tingkat: *([^\n]+)", t)
            if macam(r) == "dokumen":
                k = re.search(r"^Keputusan *: *(.+)$", t, re.M)
                a = re.search(r"^Batas belanja dan isi: *(.+)$", t, re.M)
                audit.append({"berkas": self.berkas(r, st), "skor": m[1] if m else "", "tingkat": m[2].strip() if m else "",
                              "keputusan": k[1].strip() if k else "", "batas": a[1].strip() if a else ""})
        lama = []
        if not laporan:
            for f in ("STATUS.md", "BACKLOG.md"):
                lama += [{"dari": f, "teks": x["teks"]} for x in butir(self.teks(f"{STUDIO}/{f}"))
                         if re.search(r"\bQA\b|cheat|curang", x["teks"])][:12]
        s = self.status()
        return {"laporan": sorted(laporan, key=lambda x: x["berkas"]["diubah"], reverse=True), "audit": audit[::-1],
                "performa": s["performa"], "belum_diuji": s["belum_diuji"], "lama": lama,
                "uji_seram": {"keadaan": s["uji_seram"], "putaran": self.putaran_seram()}}

    def putaran_seram(self):
        """Tiap putaran uji seram, yang terbaru dulu. Hasilnya hanya dari hitungan gerbang.py di PLAYTEST.md, tidak dihitung ulang di sini."""
        hitungan = {int(m[1]): {"putusan": m[2], "isi": i} for j, i in bagian(self.teks(f"{STUDIO}/PLAYTEST.md")).items()
                    if (m := re.match(r"Uji seram putaran (\d+): *(.+)", j))}
        putaran = {}
        for r, st in self.daftar(f"{STUDIO}/uji-seram"):
            if m := re.fullmatch(rf"{STUDIO}/uji-seram/putaran-(\d+)/(HASIL\.md|lembar\.html)", r):
                putaran.setdefault(int(m[1]), {})["jawaban" if m[2] == "HASIL.md" else "lembar"] = self.berkas(r, st)
        hasil = []
        for n, f in sorted(putaran.items(), reverse=True):
            h = hitungan.get(n)
            versi = re.search(r"^- Versi: (.+)$", self.teks(f["jawaban"]["jalur"]) if "jawaban" in f else "", re.M)
            hasil.append({"nomor": n, "versi": versi[1].strip() if versi else "", "putusan": h["putusan"] if h else "",
                          "isi": re.sub(r"<!--.*?-->", "", h["isi"], flags=re.S).strip() if h else "", "jawaban": f.get("jawaban"), "lembar": f.get("lembar")})
        return hasil

    def peluncuran(self):
        f = [self.berkas(r, st) for r, st in self.daftar("peluncuran")]
        teks = self.teks("peluncuran/PASANG.md")
        langkah, judul = [], ""
        for i, b in enumerate(tanpa_pagar(teks).split("\n")):
            if b.startswith("## "):
                judul = b[3:].strip()
            m = re.match(r"- \[([ xX])\] (.+)", b)
            if m:
                langkah.append({"baris": i, "teks": m[2], "centang": m[1] != " ", "bagian": judul, "isian": []})
            elif langkah and (m := re.match(r"\s+- ([^:]+): *(.+)", b)):
                langkah[-1]["isian"].append([m[1], m[2]])
        dokumen = [x | {"isi": self.teks(x["jalur"])} for x in f if x["macam"] == "dokumen" and x["nama"] != "PASANG.md"]
        dokumen.sort(key=lambda x: (x["nama"] != "TEKS.md", x["nama"]))
        return {"langkah": langkah, "pasang": teks, "dokumen": dokumen,
                "media": [x for x in f if x["macam"] in ("gambar", "video", "audio")],
                "lama": "" if f else self.teks(f"{STUDIO}/RILIS.md")}

    def setelah_rilis(self):
        t = self.teks(f"{STUDIO}/RILIS.md")
        b = bagian(t)
        ambil = {k: cari_bagian(b, a) for k, a in (("data", "data pemain"), ("usulan", "usulan update"), ("rencana", "rencana isi"))}
        return {"tahap_ke": self.status()["tahap_ke"], "kosong": {k: kosong(v) and not tabel(v) or bool(tabel(v)) and not tabel(v)["baris"] for k, v in ambil.items()},
                "pelajaran": self.teks(f"{STUDIO}/PELAJARAN.md"), "lama": "" if any(ambil.values()) else t} | ambil

    def riwayat(self):
        k = [{"judul": j, "isi": i} for j, i in bagian(self.teks(f"{STUDIO}/KEPUTUSAN.md")).items()]
        return {"keputusan": k, "commit": self.commit(), "cadangan": self.cadangan(), "folder_cadangan": str(folder_cadangan())}

    def cadangan(self):
        hasil, akar = [], os.path.normcase(str(self.folder.resolve()))
        for p, _ in cadangan_mentah():
            m = baca_cadangan(p)
            if m and os.path.normcase(m.get("asal", "")) == akar:
                hasil.append(m["ringkas"] | {"lokasi": str(p.parent)})
        return hasil[::-1]

    def cari(self, kata):
        potong = [k for k in kata.lower().split() if k]
        if not potong:
            return []
        def cocok(s):
            s = s.lower()
            return all(k in s for k in potong)
        hasil = [{"jenis": "tugas", "judul": f"{t['nomor']} {t['nama']}".strip(), "cuplikan": polos(t["bukti"] or t["selesai_jika"])[:160],
                  "tujuan": "progres", "berkas": ""} for t in self.tugas()
                 if cocok(" ".join((t["nomor"], t["nama"], t["bukti"], t["selesai_jika"])))][:20]
        for a in self.aset()["aset"]:
            j = a["berkas"]["jalur"] if a["berkas"] else ""
            if cocok(" ".join((a["nama"], a["jenis"], a["alat"], a["dipakai"], a["id_roblox"], j))):
                hasil.append({"jenis": "aset", "judul": a["nama"], "cuplikan": f"{a['jenis']}. {j}", "tujuan": "aset", "berkas": j})
        hasil = hasil[:50]
        for r, _ in self.daftar(STUDIO) + self.daftar("peluncuran"):
            if macam(r) == "dokumen":
                t = self.teks(r)
                baris = next((x for x in t.split("\n") if cocok(x)), None)
                if baris is not None or cocok(t) or cocok(r):
                    hasil.append({"jenis": "dokumen", "judul": pathlib.PurePosixPath(r).name, "cuplikan": polos(baris or "").strip("|# -")[:200],
                                  "tujuan": "dokumen", "berkas": r})
        return hasil[:100]


# ---------- pembantu ----------

def macam(rel):
    s = pathlib.PurePosixPath(rel).suffix.lower()
    return ("gambar" if s in GAMBAR else "audio" if s in AUDIO else "video" if s in VIDEO else "model" if s in MODEL
            else "halaman" if s in HALAMAN else "dokumen" if s == ".md" else "sumber" if s in ALAT
            else "teks" if s in (".txt", ".json", ".csv") else "lain")


_durasi = {}


def durasi_wav(p):
    st = p.stat()
    k = (str(p), st.st_mtime_ns)
    if k not in _durasi:
        try:
            with wave.open(str(p)) as w:
                _durasi[k] = w.getnframes() / w.getframerate()
        except (wave.Error, EOFError, OSError, ZeroDivisionError):
            _durasi[k] = None
    return _durasi[k]


def tebak_jenis(rel, m, folder):
    nama = rel.lower()
    if m == "model":
        return "model 3d"
    if m == "audio":
        if re.search(r"musi[ck]|tema|theme|lagu", nama):
            return "musik"
        d = durasi_wav(folder / rel) if nama.endswith(".wav") else None
        return "musik" if d and d >= 12 and not re.search(r"efek|effect|sfx", nama) else "suara"
    if re.search(r"efek|effect|vfx|partikel|particle|flipbook", nama):
        return "efek"
    if m == "video" or nama.endswith(".gif") or re.search(r"anim|gerak|gesture", nama):
        return "animasi"
    return "ikon" if re.search(r"ikon|icon|logo|badge", nama) else "gambar"


def folder_cadangan():
    try:
        f = json.loads((RUMAH / "setelan.json").read_text(encoding="utf-8-sig")).get("folder_cadangan")
        if f:
            return pathlib.Path(f).expanduser()
    except (OSError, ValueError, AttributeError):
        pass
    return pathlib.Path.home() / "RobloxBackup"


def cadangan_mentah():
    try:
        return [(p, p.stat().st_mtime_ns) for p in sorted(folder_cadangan().glob("*/*/cadangan.json"))]
    except OSError:
        return []


_cadangan, _kunci = {}, threading.Lock()


def baca_cadangan(p):
    """Hanya keterangannya. Isi cadangan bisa rahasia, jadi nama berkasnya pun tidak dikirim."""
    k = (str(p), p.stat().st_mtime_ns)
    with _kunci:
        if k not in _cadangan:
            try:
                m = json.loads(p.read_text(encoding="utf-8"))
                terbukti = ("gagal dicek" if not m["lulus"] else "salinan .rbxl belum dibuka di Studio" if m["rbxl"] and not m["rbxl_terbuka"]
                            else "terbukti bisa dibuka" if m["rbxl"] else "terbukti, tanpa salinan place")
                _cadangan[k] = {"asal": m["asal"], "ringkas": {
                    "nama": m["nama"], "dibuat": m["dibuat"], "alasan": m["alasan"], "ukuran": m["ukuran_byte"], "jumlah": len(m["berkas"]),
                    "place": len(m["rbxl"]), "setelan": any(x.startswith("setelan/") for x in m["berkas"]),
                    "tambahan": len(m["asal_tambahan"]), "status": terbukti, "terbukti": terbukti.startswith("terbukti")}}
            except (OSError, ValueError, KeyError, TypeError):
                _cadangan[k] = None
        return _cadangan[k]


HALAMAN_DATA = {"ringkasan": Proyek.ringkasan, "progres": Proyek.halaman_progres, "rancangan": Proyek.rancangan,
                "dokumen": Proyek.dokumen, "aset": Proyek.aset, "hasil": Proyek.hasil, "kualitas": Proyek.kualitas,
                "peluncuran": Proyek.peluncuran, "setelah-rilis": Proyek.setelah_rilis, "riwayat": Proyek.riwayat}
