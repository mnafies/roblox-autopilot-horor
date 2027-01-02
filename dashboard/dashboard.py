"""Dashboard proyek game Roblox di komputer sendiri.

python dashboard.py buka [--proyek FOLDER] [--halaman rancangan] [--tanpa-browser]
python dashboard.py daftarkan FOLDER [--nama "Judul"] [--baca-saja | --boleh-tulis]
python dashboard.py lepas FOLDER          berhenti menampilkan proyek. Berkasnya tidak disentuh
python dashboard.py daftar | matikan | port ANGKA | pintasan

Server hanya mendengar di komputer ini. http://localhost:PORT untuk dashboard, http://127.0.0.1:PORT/p/ untuk prototipe HTML.
Dua alamat itu dua situs berbeda bagi browser, jadi prototipe tidak bisa memakai dashboard.
"""
import argparse
import ctypes
import datetime
import hashlib
import hmac
import html
import json
import os
import pathlib
import re
import secrets
import shutil
import socket
import subprocess
import sys
import threading
import time
import traceback
import urllib.error
import urllib.parse
import urllib.request
import webbrowser
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

import baca
import pusat
import sqlite3
from baca import RUMAH, STUDIO, Proyek

for aliran in (sys.stdout, sys.stderr):
    if aliran:  # None di pythonw
        aliran.reconfigure(encoding="utf-8")

SINI = pathlib.Path(__file__).resolve().parent
SALINAN = RUMAH / "aplikasi"
DAFTAR, SERVER, SETELAN = RUMAH / "proyek.json", RUMAH / "server.json", RUMAH / "setelan.json"
NAMA_APLIKASI = "roblox-autopilot-horor-dashboard"
PORT_BAWAAN = 7980
TIPE = {
    ".html": "text/html; charset=utf-8", ".htm": "text/html; charset=utf-8", ".js": "text/javascript; charset=utf-8",
    ".mjs": "text/javascript; charset=utf-8", ".css": "text/css; charset=utf-8", ".json": "application/json; charset=utf-8",
    ".md": "text/plain; charset=utf-8", ".txt": "text/plain; charset=utf-8", ".csv": "text/plain; charset=utf-8",
    ".png": "image/png", ".jpg": "image/jpeg", ".jpeg": "image/jpeg", ".webp": "image/webp", ".gif": "image/gif",
    ".svg": "image/svg+xml", ".avif": "image/avif", ".wav": "audio/wav", ".mp3": "audio/mpeg", ".ogg": "audio/ogg",
    ".flac": "audio/flac", ".m4a": "audio/mp4", ".mp4": "video/mp4", ".webm": "video/webm", ".mov": "video/quicktime",
    ".glb": "model/gltf-binary", ".gltf": "model/gltf+json", ".woff2": "font/woff2", ".woff": "font/woff", ".ttf": "font/ttf",
}
BERTEKS = {".html", ".htm", ".js", ".mjs", ".css", ".json", ".md", ".txt", ".csv", ".svg", ".gltf"}
kunci_tulis = threading.Lock()


# ---------- setelan dan daftar proyek ----------

def baca_json(p, bawaan):
    try:
        d = json.loads(p.read_text(encoding="utf-8-sig"))
        return d if isinstance(d, type(bawaan)) else bawaan
    except (OSError, ValueError):
        return bawaan


def tulis_aman(p, data):
    """Ganti berkas sekaligus, supaya tidak pernah terbaca setengah jadi."""
    p.parent.mkdir(parents=True, exist_ok=True)
    s = p.with_name(f"{p.name}.{secrets.token_hex(4)}.tmp")
    try:
        s.write_bytes(data)
        for n in range(20):
            try:
                os.replace(s, p)
                return
            except PermissionError:  # Windows: sedang dibaca aplikasi lain
                if n == 19:
                    raise
                time.sleep(0.05)
    finally:
        s.unlink(missing_ok=True)


def tulis_json(p, d):
    tulis_aman(p, json.dumps(d, ensure_ascii=False, indent=1).encode())


def proyek_terdaftar():
    return [Proyek(d) for d in baca_json(DAFTAR, {}).get("proyek", [])]


def sama(a, b):
    return os.path.normcase(os.path.abspath(a)) == os.path.normcase(os.path.abspath(b))


def daftarkan(folder, nama=None, baca_saja=None):
    """baca_saja None berarti: jangan ubah pilihan lama."""
    folder = folder.resolve()
    if not (folder / STUDIO).is_dir():
        sys.exit(f"GAGAL: {folder} tidak punya {STUDIO}")
    semua = baca_json(DAFTAR, {}).get("proyek", [])
    ada = next((d for d in semua if sama(d["folder"], folder)), None)
    if ada:
        ada["nama"] = nama or ada["nama"]
        ada["baca_saja"] = ada["baca_saja"] if baca_saja is None else baca_saja
    else:
        nama = nama or folder.name
        batang = re.sub(r"[^a-z0-9]+", "-", nama.lower()).strip("-")[:30] or "game"
        ada = {"id": f"{batang}-{hashlib.sha1(os.path.normcase(str(folder)).encode()).hexdigest()[:6]}",
               "nama": nama, "folder": str(folder), "baca_saja": bool(baca_saja)}
        semua.append(ada)
    tulis_json(DAFTAR, {"proyek": semua})
    return ada


# ---------- dua hal yang boleh ditulis: CATATAN.md dan centang PASANG.md ----------

class Ditolak(Exception):
    pass


def boleh_tulis(p):
    if p.baca_saja:
        raise Ditolak("Proyek ini terdaftar baca saja, jadi dashboard tidak mengubah apa pun di sana.")


def tambah_catatan(p, teks, tentang):
    boleh_tulis(p)
    teks = re.sub(r"[^\S\n]+", " ", str(teks or "").replace("\r", "")).strip()
    teks = "".join(c for c in teks if c == "\n" or ord(c) >= 32)
    tentang = " ".join(str(tentang or "umum").split())[:300]
    if not teks:
        raise Ditolak("Catatannya masih kosong.")
    if len(teks) > 5000:
        raise Ditolak("Catatannya terlalu panjang. Paling banyak 5.000 huruf.")
    folder = p.aman(STUDIO, folder=True)
    if not folder:
        raise Ditolak(f"Folder {STUDIO} tidak ditemukan.")
    berkas = folder / "CATATAN.md"
    with kunci_tulis:
        if berkas.exists() and not p.aman(f"{STUDIO}/CATATAN.md"):
            raise Ditolak("CATATAN.md mengarah ke luar proyek.")
        lama = berkas.read_text(encoding="utf-8-sig") if berkas.exists() else "# Catatan owner\n"
        terakhir = max((int(n) for n in re.findall(r"^## C(\d+):", lama, re.M)), default=0)
        nomor = f"C{terakhir + 1:03d}"
        judul = teks.split("\n")[0]
        judul = judul if len(judul) <= 70 else judul[:67].rstrip() + "..."
        kutip = "\n".join(f"  > {b}".rstrip() for b in teks.split("\n"))
        entri = (f"## {nomor}: {judul}\n\n- Status: baru\n- Tentang: {tentang}\n- Dibuat: {datetime.datetime.now():%Y-%m-%d %H:%M}\n"
                 f"- Catatan:\n\n{kutip}\n\n- Jawaban: belum\n")
        # Ditambahkan di akhir, bukan ditulis ulang, supaya suntingan agent pada saat yang sama tidak hilang.
        with open(berkas, "a", encoding="utf-8", newline="\n") as f:
            f.write(("" if berkas.stat().st_size else lama) + ("\n" if not lama or lama.endswith("\n") else "\n\n") + entri)
    return nomor


def centang(p, baris, teks, nilai):
    boleh_tulis(p)
    berkas = p.aman("peluncuran/PASANG.md")
    if not berkas or not isinstance(baris, int) or not isinstance(nilai, bool):
        raise Ditolak("Langkah itu tidak ditemukan.")
    with kunci_tulis:
        isi = berkas.read_bytes().decode("utf-8").split("\n")
        m = re.match(r"(- \[)[ xX](\] )(.+?)(\r?)$", isi[baris]) if 0 <= baris < len(isi) else None
        if not m or m[3] != teks:
            raise Ditolak("PASANG.md baru saja berubah. Lihat lagi langkahnya, lalu coba sekali lagi.")
        isi[baris] = f"{m[1]}{'x' if nilai else ' '}{m[2]}{m[3]}{m[4]}"
        tulis_aman(berkas, "\n".join(isi).encode("utf-8"))


def buka_lokasi(p, rel):
    """Menampilkan berkas di File Explorer. Tidak menjalankan berkasnya."""
    f = p.aman(rel)
    if not f:
        raise Ditolak("Berkas itu tidak ada, atau tidak boleh dibuka dari dashboard.")
    if os.name == "nt":
        subprocess.Popen(f'explorer /select,"{f}"')
    elif sys.platform == "darwin":
        subprocess.Popen(["open", "-R", str(f)])
    else:
        subprocess.Popen(["xdg-open", str(f.parent)])


# ---------- server ----------

class Server(ThreadingHTTPServer):
    daemon_threads = True
    allow_reuse_address = False  # di Windows, True membuat dua program bisa memakai port yang sama

    def __init__(self, port):
        self.kunci, self.kunci_prototipe = secrets.token_urlsafe(32), secrets.token_bytes(32)
        super().__init__(("127.0.0.1", port), Penangan)
        self.port = self.server_address[1]

    def server_bind(self):
        if hasattr(socket, "SO_EXCLUSIVEADDRUSE"):
            self.socket.setsockopt(socket.SOL_SOCKET, socket.SO_EXCLUSIVEADDRUSE, 1)
        super().server_bind()

    def handle_error(self, request, client_address):
        if not isinstance(sys.exc_info()[1], (ConnectionError, TimeoutError)):
            catat(traceback.format_exc())

    def tanda(self, id_proyek):
        """Kunci alamat prototipe satu proyek. Situs lain tidak bisa menebaknya."""
        return hmac.new(self.kunci_prototipe, id_proyek.encode(), "sha256").hexdigest()[:40]


class Penangan(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    server_version, sys_version = "dashboard", ""
    timeout = 60

    def log_message(self, *a):
        pass

    # ----- jawaban -----

    def kirim(self, kode, tipe, isi, tambahan=()):
        self.send_response(kode)
        self.send_header("Content-Type", tipe)
        self.send_header("Content-Length", str(len(isi)))
        for k, v in (("X-Content-Type-Options", "nosniff"), ("Referrer-Policy", "same-origin"), *tambahan):
            self.send_header(k, v)
        self.end_headers()
        self.wfile.write(isi)

    def json(self, d, kode=200):
        self.kirim(kode, TIPE[".json"], json.dumps(d, ensure_ascii=False).encode(), [("Cache-Control", "no-store")])

    def tolak(self, kode, pesan):
        self.close_connection = True  # badan permintaan yang ditolak tidak dibaca
        isi = f"<!doctype html><meta charset=utf-8><title>Ditolak</title><p>{html.escape(pesan)}</p>".encode()
        self.kirim(kode, TIPE[".html"], isi, [("Cache-Control", "no-store"), ("Content-Security-Policy", "default-src 'none'"), ("Connection", "close")])

    def kirim_berkas(self, f, csp, html_boleh=False):
        ekor = f.suffix.lower()
        tipe = TIPE.get(ekor, "application/octet-stream")
        if ekor in (".html", ".htm") and not html_boleh:
            tipe = TIPE[".txt"]
        st = f.stat()
        tanda = f'"{st.st_mtime_ns:x}-{st.st_size:x}"'
        kepala = [("Cache-Control", "no-cache"), ("ETag", tanda), ("Content-Security-Policy", csp), ("Accept-Ranges", "bytes")]
        if self.headers.get("If-None-Match") == tanda:
            self.send_response(304)
            for k, v in kepala:
                self.send_header(k, v)
            self.end_headers()
            return
        if ekor in BERTEKS:
            self.kirim(200, tipe, baca.sensor(f.read_bytes().decode("utf-8", errors="replace")).encode(), kepala[:3])
            return
        awal, akhir, kode = 0, st.st_size - 1, 200
        r = self.headers.get("Range")
        m = re.fullmatch(r"bytes=(\d*)-(\d*)", r or "")
        if m and (m[1] or m[2]):
            if m[1]:
                awal, akhir = int(m[1]), min(int(m[2]) if m[2] else akhir, akhir)
            else:
                awal = max(0, st.st_size - int(m[2]))
            if awal > akhir:
                self.kirim(416, tipe, b"", [("Content-Range", f"bytes */{st.st_size}")])
                return
            kode = 206
            kepala.append(("Content-Range", f"bytes {awal}-{akhir}/{st.st_size}"))
        self.send_response(kode)
        self.send_header("Content-Type", tipe)
        self.send_header("Content-Length", str(akhir - awal + 1))
        self.send_header("X-Content-Type-Options", "nosniff")
        for k, v in kepala:
            self.send_header(k, v)
        self.end_headers()
        sisa = akhir - awal + 1
        with open(f, "rb") as b:
            b.seek(awal)
            while sisa > 0 and (blok := b.read(min(sisa, 1 << 18))):
                self.wfile.write(blok)
                sisa -= len(blok)

    # ----- siapa yang meminta -----

    def periksa(self, tulis=False):
        """Bagian yang diminta, atau None kalau permintaannya sudah ditolak."""
        port = self.server.port
        tuan = (self.headers.get("Host") or "").lower()
        if tuan not in (f"localhost:{port}", f"127.0.0.1:{port}"):
            return self.tolak(403, "Alamat ini hanya bisa dibuka dari komputer sendiri.")
        try:
            jalur = urllib.parse.unquote(urllib.parse.urlsplit(self.path).path, errors="strict")
        except (ValueError, UnicodeDecodeError):
            return self.tolak(400, "Alamatnya tidak bisa dibaca.")
        potong = jalur.split("/")[1:]
        if tuan.startswith("127."):
            if tulis:
                return self.tolak(403, "Alamat ini hanya untuk membaca.")
            if potong[0] == "p":
                return ["p", *potong[1:]]  # dijaga oleh kunci di alamatnya
        elif potong[0] == "p":  # prototipe tidak boleh satu alamat dengan dashboard
            return self.tolak(404, "Halaman ini tidak ada.")
        asal, situs = self.headers.get("Origin"), self.headers.get("Sec-Fetch-Site")
        rujukan = self.headers.get("Referer")
        sendiri = f"http://{tuan}"
        if (situs in ("cross-site", "same-site") or asal not in (None, sendiri)
                or rujukan and situs != "none" and not rujukan.startswith(sendiri + "/")):
            return self.tolak(403, "Permintaan dari situs lain ditolak. Buka dashboard langsung dari bookmark atau bilah alamat.")
        if tuan.startswith("127."):
            if potong == [""]:
                self.send_response(302)
                self.send_header("Location", f"http://localhost:{port}/")
                self.send_header("Content-Length", "0")
                self.end_headers()
                return None
            return self.tolak(404, "Tidak ada apa-apa di alamat ini.")
        return potong

    def proyek(self, id_proyek):
        return next((p for p in proyek_terdaftar() if p.id == id_proyek), None)

    # ----- membaca -----

    def do_GET(self):
        potong = self.periksa()
        if potong is None:
            return
        port = self.server.port
        if potong[0] == "p":
            p = self.proyek(potong[2]) if len(potong) > 3 else None
            if not p or not hmac.compare_digest(potong[1].encode(), self.server.tanda(p.id).encode()):
                return self.tolak(403, "Prototipe hanya bisa dibuka dari dashboard. Buka lagi dari halaman Pilihan dan rancangan.")
            f = p.publik("/".join(potong[3:]))
            if not f:
                return self.tolak(404, "Berkas itu tidak ada, atau tidak boleh ditampilkan.")
            return self.kirim_berkas(f, (
                "default-src 'self' 'unsafe-inline' 'unsafe-eval' data: blob:; object-src 'none'; form-action 'none'; "
                f"frame-ancestors http://localhost:{port}; sandbox allow-scripts allow-same-origin allow-modals allow-pointer-lock"), True)
        if potong[0] == "take" and len(potong) == 3:
            p = self.proyek(potong[1])
            f = p and pusat.verified_audio(p, potong[2])
            if not f:
                return self.tolak(404, "Take tidak tersedia.")
            return self.kirim_berkas(f, "default-src 'none'; sandbox")
        if potong[0] == "berkas":
            p = self.proyek(potong[1]) if len(potong) > 2 else None
            f = p and p.publik("/".join(potong[2:]))
            if not f:
                return self.tolak(404, "Berkas itu tidak ada, atau tidak boleh ditampilkan.")
            return self.kirim_berkas(f, "default-src 'none'; style-src 'unsafe-inline'; sandbox")
        if potong[0] == "api":
            return self.api(potong[1:])
        csp = ("default-src 'none'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; media-src 'self'; "
               f"connect-src 'self' data: blob:; font-src 'self'; frame-src http://127.0.0.1:{port}; base-uri 'none'; form-action 'none'; frame-ancestors 'none'")
        kepala = [("Content-Security-Policy", csp), ("Cross-Origin-Opener-Policy", "same-origin"), ("Cross-Origin-Resource-Policy", "same-origin"), ("Cache-Control", "no-cache")]
        if potong == [""]:
            isi = (SINI / "web/index.html").read_text(encoding="utf-8").replace("{{KUNCI}}", self.server.kunci)
            return self.kirim(200, TIPE[".html"], isi.encode(), [*kepala[:3], ("Cache-Control", "no-store")])
        if len(potong) == 2 and potong[0] == "web" and re.fullmatch(r"[a-z0-9-]+\.(js|css|svg|woff2)", potong[1]):
            f = SINI / "web" / potong[1]
            if f.is_file():
                return self.kirim(200, TIPE[f.suffix], f.read_bytes(), kepala)
        self.tolak(404, "Halaman ini tidak ada.")

    def api(self, a):
        try:
            if a == ["halo"]:
                return self.json({"aplikasi": NAMA_APLIKASI, "versi": versi(), "tahap": baca.TAHAP})
            if a == ["proyek"]:
                return self.json({"proyek": [p.kartu() for p in proyek_terdaftar()], "tahap": baca.TAHAP})
            if a == ["sidik"]:
                return self.json({"sidik": hashlib.sha1("".join(p.id + p.sidik() for p in proyek_terdaftar()).encode()).hexdigest()})
            p = self.proyek(a[0]) if a else None
            if not p:
                return self.json({"galat": "Proyek ini tidak terdaftar."}, 404)
            if not p.folder.is_dir():
                return self.json({"galat": f"Folder proyek tidak ditemukan: {p.folder}"}, 404)
            tanya = urllib.parse.parse_qs(urllib.parse.urlsplit(self.path).query)
            if a[1:] == ["sidik"]:
                return self.json({"sidik": p.sidik()})
            if a[1:] == ["cari"]:
                return self.json({"hasil": p.cari(tanya.get("kata", [""])[0][:200])})
            if a[1:] == ["isi"]:
                d = p.satu_dokumen(tanya.get("berkas", [""])[0])
                return self.json(d) if d else self.json({"galat": "Dokumen itu tidak ada, atau tidak boleh ditampilkan."}, 404)
            pages = baca.HALAMAN_DATA | pusat.PAGES
            if len(a) == 2 and a[1] in pages:
                fingerprint = p.sidik()
                status = p.status()
                dasar = {"id": p.id, "nama": status["judul"], "demo": status["demo"], "folder": str(p.folder), "baca_saja": p.baca_saja,
                         "prototipe": f"http://127.0.0.1:{self.server.port}/p/{self.server.tanda(p.id)}/{p.id}/"}
                return self.json({"proyek": dasar, "sidik": fingerprint, "data": pages[a[1]](p)})
            self.json({"galat": "Halaman ini tidak ada."}, 404)
        except ConnectionError:
            raise
        except Exception:
            catat(traceback.format_exc())
            self.json({"galat": "Halaman ini gagal disusun. Rinciannya ada di ~/.roblox-autopilot-horor/dashboard.log. Berkas aslinya tetap bisa dibaca di halaman Dokumen."}, 500)

    # ----- menulis -----

    def do_POST(self):
        a = self.periksa(tulis=True)
        if a is None:
            return
        if not hmac.compare_digest((self.headers.get("X-Kunci") or "").encode(), self.server.kunci.encode()):
            return self.tolak(403, "Permintaan ini tidak datang dari halaman dashboard. Muat ulang halamannya.")
        try:
            panjang = int(self.headers.get("Content-Length") or 0)
        except ValueError:
            panjang = -1
        if not 0 <= panjang <= 100_000 or self.headers.get_content_type() != "application/json" or self.headers.get("Transfer-Encoding") or len(self.headers.get_all("Content-Length", [])) != 1:
            # Badan yang tidak dibaca membuat Windows memutus sambungan sebelum jawabannya sampai.
            self.connection.settimeout(2)
            try:
                self.rfile.read(min(max(panjang, 0), 1_000_000))
            except OSError:
                pass
            return self.tolak(400, "Permintaannya tidak bisa dibaca.")
        try:
            try:
                d = json.loads(self.rfile.read(panjang) or b"{}")
            except (UnicodeError, ValueError, RecursionError):
                return self.json({"galat": "JSON tidak valid."}, 400)
            if a == ["api", "matikan"]:
                self.json({"pesan": "Dashboard dimatikan."})
                threading.Thread(target=self.server.shutdown).start()
                return
            p = self.proyek(a[1]) if len(a) == 3 and a[0] == "api" else None
            if not p or not isinstance(d, dict):
                return self.json({"galat": "Permintaan ini tidak dikenal."}, 404)
            if a[2] == "kendali":
                boleh_tulis(p)
                if self.headers.get("Origin") != f"http://localhost:{self.server.port}":
                    return self.json({"galat": "Asal tidak sah."}, 403)
                try:
                    return self.json(pusat.act(p, d, self.headers.get("X-Owner")))
                except ValueError as err:
                    return self.json({"galat": str(err)}, 409)
                except sqlite3.Error:
                    return self.json({"galat": "Ledger sibuk. Periksa kembali."}, 409)
            if a[2] == "catatan":
                return self.json({"nomor": tambah_catatan(p, d.get("teks"), d.get("tentang"))})
            if a[2] == "centang":
                centang(p, d.get("baris"), d.get("teks"), d.get("nilai"))
                return self.json({"pesan": "Tersimpan di PASANG.md."})
            if a[2] == "lokasi":
                buka_lokasi(p, d.get("berkas"))
                return self.json({"pesan": "Dibuka di File Explorer."})
            self.json({"galat": "Permintaan ini tidak dikenal."}, 404)
        except Ditolak as e:
            self.json({"galat": str(e)}, 409)
        except (ValueError, OSError) as e:
            catat(traceback.format_exc())
            self.json({"galat": f"Gagal disimpan: {type(e).__name__}. Coba lagi."}, 500)


def pantau(project):
    """Separate loopback port for a private forward. Only anonymous counts leave the PC."""
    token = secrets.token_urlsafe(24)

    class Monitor(Penangan):
        def do_POST(self):
            self.tolak(403, "Baca saja")

        def do_GET(self):
            route = self.periksa()
            if route is None:
                return
            if route == ["ringkas"]:
                if not hmac.compare_digest(self.headers.get("X-Pantau", "").encode(), token.encode()):
                    return self.tolak(403, "Kode salah")
                s = project.status()
                tasks = project.tugas(history=False)
                return self.json(dict(stage=s["tahap_ke"], progress=project.progres(tasks),
                                      approvals=len(s["menunggu"]), blocked=sum(t["kolom"] == "terhambat" for t in tasks),
                                      active=sum(t["kolom"] == "dikerjakan" for t in tasks),
                                      platform=(pusat.handoff.status(project.folder) or {}).get("platform")))
            files = {"": "pantau.html", "pantau.js": "pantau.js", "studio.css": "studio.css", "gaya.css": "gaya.css"}
            name = "huruf.woff2" if route == ["web","huruf.woff2"] else files.get(route[0]) if len(route) == 1 else None
            if not name:
                return self.tolak(404, "Baca saja")
            f = SINI / "web" / name
            self.kirim(200, TIPE[f.suffix], f.read_bytes(), [("Cache-Control", "no-store"),
                ("Content-Security-Policy", "default-src 'none'; style-src 'self'; script-src 'self'; connect-src 'self'; font-src 'self'; frame-ancestors 'none'; base-uri 'none'; form-action 'none'")])

    with Server(0) as server:
        server.RequestHandlerClass = Monitor
        print(f"http://localhost:{server.port}/ • hanya lewat penerusan privat pada port yang sama", flush=True)
        print(token, flush=True)
        timer = threading.Timer(3600, server.shutdown)
        timer.daemon = True
        timer.start()
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass
        finally:
            timer.cancel()


def catat(teks):
    try:
        RUMAH.mkdir(exist_ok=True)
        p = RUMAH / "dashboard.log"
        if p.exists() and p.stat().st_size > 1_000_000:
            p.unlink()
        with open(p, "a", encoding="utf-8") as f:
            f.write(f"{datetime.datetime.now():%Y-%m-%d %H:%M:%S} {teks.rstrip()}\n")
    except OSError:
        pass


# ---------- menyalakan dan menemukan server ----------

_versi = None


def versi(folder=SINI):
    """Sidik isi aplikasi, supaya versi baru plugin menggantikan server yang lama."""
    global _versi
    if folder != SINI or _versi is None:
        h = hashlib.sha1()
        for f in sorted(p for p in folder.rglob("*") if p.is_file() and "__pycache__" not in p.parts):
            h.update(f.relative_to(folder).as_posix().encode() + f.read_bytes())
        if folder != SINI:
            return h.hexdigest()[:12]
        _versi = h.hexdigest()[:12]
    return _versi


def halo(port):
    try:
        minta = urllib.request.Request(f"http://127.0.0.1:{port}/api/halo", headers={"Host": f"localhost:{port}"})
        with urllib.request.build_opener(urllib.request.ProxyHandler({})).open(minta, timeout=5) as r:
            d = json.loads(r.read(1000))
        return d if d.get("aplikasi") == NAMA_APLIKASI else None
    except (OSError, ValueError, AttributeError, urllib.error.URLError):
        return None


def server_hidup():
    d = baca_json(SERVER, {})
    h = halo(d["port"]) if isinstance(d.get("port"), int) else None
    return d | h if h else None


def terpakai(port):
    """localhost bisa berarti ::1 lebih dulu, jadi aplikasi lain di sana juga berarti port ini terpakai."""
    for keluarga, alamat in ((socket.AF_INET6, "::1"), (socket.AF_INET, "127.0.0.1")):
        try:
            with socket.socket(keluarga, socket.SOCK_STREAM) as s:
                s.settimeout(0.3)
                if s.connect_ex((alamat, port)) == 0:
                    return True
        except OSError:
            pass
    return False


def layani():
    awal = baca_json(SETELAN, {}).get("port", PORT_BAWAAN)
    awal = awal if isinstance(awal, int) and 1024 <= awal <= 65000 else PORT_BAWAAN
    for port in range(awal, awal + 50):
        if terpakai(port):
            if halo(port):
                return  # dashboard lain sudah berjalan
            continue
        try:
            s = Server(port)
            break
        except OSError:
            continue
    else:
        sys.exit("GAGAL: tidak ada port kosong")
    versi()
    tulis_json(SERVER, {"port": s.port, "pid": os.getpid(), "kunci": s.kunci})
    catat(f"menyala di port {s.port}")
    s.serve_forever(poll_interval=0.2)
    s.server_close()
    if baca_json(SERVER, {}).get("pid") == os.getpid():
        SERVER.unlink(missing_ok=True)
    catat("dimatikan")


def matikan():
    d = server_hidup()
    if not d:
        return False
    alamat = f"localhost:{d['port']}"
    minta = urllib.request.Request(f"http://127.0.0.1:{d['port']}/api/matikan", b"{}", {
        "Host": alamat, "X-Kunci": d.get("kunci", ""), "Content-Type": "application/json"})
    urllib.request.build_opener(urllib.request.ProxyHandler({})).open(minta, timeout=5).read()
    for _ in range(50):
        if not halo(d["port"]):
            break
        time.sleep(0.1)
    return True


def pasang_salinan():
    """Server berjalan dari folder pengguna, supaya pintasan tetap jalan setelah plugin diperbarui atau dicopot."""
    if SINI == SALINAN.resolve():
        return
    if not SALINAN.is_dir() or versi(SALINAN) != versi():
        baru = SALINAN.with_name("aplikasi-baru")
        shutil.rmtree(baru, ignore_errors=True)
        shutil.copytree(SINI, baru, ignore=shutil.ignore_patterns("__pycache__"))
        shutil.rmtree(SALINAN, ignore_errors=True)
        shutil.copytree(baru, SALINAN, dirs_exist_ok=True)
        shutil.rmtree(baru, ignore_errors=True)
    if os.name == "nt":
        (RUMAH / "Buka Dashboard.cmd").write_text(
            f'@echo off\nset "PY={pythonw()}"\nif not exist "%PY%" set "PY=pyw"\nstart "" "%PY%" "%~dp0aplikasi\\dashboard.py" buka\n'
            .replace(str(pathlib.Path.home()), "%USERPROFILE%"), encoding="mbcs", newline="\r\n")


def pythonw():
    p = pathlib.Path(sys.executable)
    w = p.with_name("pythonw.exe")
    return str(w if w.is_file() else p)


def nyalakan():
    """Lepas dari Claude Code, supaya tetap hidup setelah sesi ditutup."""
    perintah = [pythonw(), str(SALINAN / "dashboard.py"), "layani"]
    if os.name != "nt":
        subprocess.Popen(perintah, cwd=RUMAH, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    else:
        # DETACHED_PROCESS, CREATE_NEW_PROCESS_GROUP, CREATE_BREAKAWAY_FROM_JOB
        try:
            subprocess.Popen(perintah, cwd=RUMAH, creationflags=0x8 | 0x200 | 0x1000000, close_fds=True,
                             stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        except OSError:  # induknya melarang anak lepas: minta Windows yang menjalankannya
            baris = subprocess.list2cmdline(perintah).replace("'", "''")
            # Tanpa EnvironmentVariables, Windows memakai environment bawaan akun, jadi folder rumah dan PATH bisa berbeda.
            subprocess.run(["powershell", "-NoProfile", "-Command",
                            "$e = [string[]](Get-ChildItem Env: | ForEach-Object { $_.Name + '=' + $_.Value }); "
                            "$s = New-CimInstance -ClassName Win32_ProcessStartup -ClientOnly -Property @{EnvironmentVariables = $e}; "
                            "$r = Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments "
                            f"@{{CommandLine = '{baris}'; ProcessStartupInformation = $s}}; exit $r.ReturnValue"],
                           check=True, creationflags=0x08000000, capture_output=True)
    for _ in range(100):
        time.sleep(0.15)
        d = server_hidup()
        if d:
            return d
    raise SystemExit(f"GAGAL: server tidak menyala. Lihat {RUMAH / 'dashboard.log'}")


def buka(a):
    pasang_salinan()
    d = server_hidup()
    if d and d["versi"] != versi(SALINAN):
        matikan()
        d = None
    d = d or nyalakan()
    alamat = f"http://localhost:{d['port']}/"
    if a.proyek:
        p = next((p for p in proyek_terdaftar() if sama(p.folder, a.proyek)), None)
        if p:
            alamat += f"#/{p.id}/{a.halaman}"
        else:
            print(f"Folder {a.proyek.resolve()} belum terdaftar, jadi yang dibuka daftar semua game.")
    diminta = baca_json(SETELAN, {}).get("port", PORT_BAWAAN)
    if d["port"] != diminta:
        print(f"Port {diminta} dipakai aplikasi lain, jadi kali ini alamatnya berbeda.")
    print(f"Dashboard: {alamat}")
    if not a.tanpa_browser:
        webbrowser.open(alamat)


def pintasan():
    pasang_salinan()
    asal = RUMAH / "Buka Dashboard.cmd"
    if os.name != "nt":
        sys.exit("GAGAL: pintasan Desktop hanya untuk Windows")
    desktop = ctypes.create_unicode_buffer(260)
    ctypes.windll.shell32.SHGetFolderPathW(None, 0x10, None, 0, desktop)
    tujuan = pathlib.Path(desktop.value) / "Dashboard Game Roblox.cmd"
    tujuan.write_text(f'@call "%USERPROFILE%\\.roblox-autopilot-horor\\{asal.name}"\n', encoding="mbcs", newline="\r\n")
    print(f"Pintasan: {tujuan}")


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    s = p.add_subparsers(dest="perintah", required=True)
    F = pathlib.Path
    x = s.add_parser("buka")
    x.add_argument("--proyek", type=F)
    x.add_argument("--halaman", default="ringkasan", choices=list(baca.HALAMAN_DATA | pusat.PAGES))
    x.add_argument("--tanpa-browser", action="store_true")
    x = s.add_parser("daftarkan")
    x.add_argument("folder", type=F)
    x.add_argument("--nama")
    g = x.add_mutually_exclusive_group()
    g.add_argument("--baca-saja", dest="baca_saja", action="store_true", default=None)
    g.add_argument("--boleh-tulis", dest="baca_saja", action="store_false")
    for action in ("izin", "pantau"):
        s.add_parser(action).add_argument("folder", type=F)
    s.add_parser("lepas").add_argument("folder", type=F)
    s.add_parser("port").add_argument("angka", type=int)
    for n in ("daftar", "matikan", "pintasan", "layani"):
        s.add_parser(n)
    a = p.parse_args()
    if a.perintah == "buka":
        buka(a)
    elif a.perintah == "daftarkan":
        d = daftarkan(a.folder, a.nama, a.baca_saja)
        print(f"Terdaftar di dashboard: {d['nama']}{' (baca saja)' if d['baca_saja'] else ''}")
    elif a.perintah in ("izin", "pantau"):
        project = next((q for q in proyek_terdaftar() if sama(q.folder, a.folder.resolve())), None)
        if not project or (a.perintah == "izin" and project.baca_saja):
            sys.exit("Proyek belum terdaftar atau tidak punya akses.")
        if a.perintah == "izin":
            print("Kode kendali lokal 15 menit. Jangan bagikan.")
            print(pusat.grant(project))
        else:
            pantau(project)
    elif a.perintah == "lepas":
        semua = baca_json(DAFTAR, {}).get("proyek", [])
        sisa = [d for d in semua if not sama(d["folder"], a.folder)]
        tulis_json(DAFTAR, {"proyek": sisa})
        print("Dilepas dari dashboard. Berkasnya tidak disentuh." if len(sisa) < len(semua) else "Folder itu memang tidak terdaftar.")
    elif a.perintah == "daftar":
        for q in proyek_terdaftar():
            print(f"{q.nama} | {q.folder}{' | baca saja' if q.baca_saja else ''}")
        d = server_hidup()
        print(f"Dashboard menyala di http://localhost:{d['port']}/" if d else "Dashboard sedang mati.")
    elif a.perintah == "matikan":
        print("Dashboard dimatikan." if matikan() else "Dashboard memang sedang mati.")
    elif a.perintah == "port":
        if not 1024 <= a.angka <= 65000:
            sys.exit("GAGAL: pilih angka 1024 sampai 65000")
        tulis_json(SETELAN, baca_json(SETELAN, {}) | {"port": a.angka})
        print(f"Port berikutnya: {a.angka}. Matikan lalu buka lagi dashboard-nya.")
    elif a.perintah == "pintasan":
        pintasan()
    else:
        try:
            layani()
        except Exception:
            catat(traceback.format_exc())
            raise


if __name__ == "__main__":
    main()
