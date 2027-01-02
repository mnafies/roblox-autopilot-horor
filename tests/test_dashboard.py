"""python -m unittest tests/test_dashboard.py      Semua dijalankan di folder sementara, tidak menyentuh dashboard owner."""
import http.client
import importlib
import json
import os
import pathlib
import re
import socket
import subprocess
import sys
import tempfile
import threading
import unittest

AKAR = pathlib.Path(__file__).resolve().parent.parent
SKRIP = AKAR / "dashboard/dashboard.py"
HOOK = AKAR / "hooks/catat.py"
RAHASIA = "ghp_" + "a1" * 18  # token palsu


def port_kosong():
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


class Dasar(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        t = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        cls.addClassCleanup(t.cleanup)
        cls.t = pathlib.Path(t.name).resolve()
        cls.rumah, cls.game, cls.lama = cls.t / "rumah", cls.t / "game", cls.t / "lama"
        cls.rumah.mkdir()
        cls.env = os.environ | {"USERPROFILE": str(cls.rumah), "HOME": str(cls.rumah)}
        (cls.game / "art-source/export").mkdir(parents=True)
        (cls.game / "src").mkdir()
        r = subprocess.run([sys.executable, str(AKAR / "templat/siapkan.py"), str(cls.game), "--hanya-dokumen"], env=cls.env, capture_output=True, text=True, encoding="utf-8")
        assert r.returncode == 0, r.stderr
        (cls.lama / "docs/studio").mkdir(parents=True)
        (cls.lama / "docs/studio/STATUS.md").write_text("# Lama\n\n**Tahap: 4, Produksi**\n", encoding="utf-8")
        cls.cli("daftarkan", cls.lama, "--baca-saja")
        cls.id, cls.id_lama = (x["id"] for x in json.loads((cls.rumah / ".roblox-autopilot-horor/proyek.json").read_text(encoding="utf-8"))["proyek"])

    @classmethod
    def cli(cls, *a, waktu=60):
        r = subprocess.run([sys.executable, str(SKRIP), *map(str, a)], env=cls.env, capture_output=True, text=True, encoding="utf-8", timeout=waktu)
        assert r.returncode == 0, r.stdout + r.stderr
        return r.stdout


class DiServer(Dasar):
    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        (cls.t / "luar.md").write_text("ISI LUAR")
        s = cls.game / "docs/studio"
        (s / "bocor.md").write_text(f"kunci {RAHASIA} tertulis", encoding="utf-8")
        (s / "halaman.html").write_text("<script>1</script>", encoding="utf-8")
        for f in ("token.txt", ".env", "kunci.pem", "cookie.json"):
            (s / f).write_text("ISI RAHASIA")
        (cls.game / "art-source/export/lagu.wav").write_bytes(bytes(range(256)) * 40)
        (cls.game / ".env").write_text("ISI RAHASIA")
        (cls.t / "luar").mkdir()
        (cls.t / "luar/x.md").write_text("ISI LUAR")
        if os.name == "nt":
            subprocess.run(["cmd", "/c", "mklink", "/J", str(s / "tembus"), str(cls.t / "luar")], check=True, capture_output=True)
        else:
            os.symlink(cls.t / "luar", s / "tembus")
        # Server dijalankan di proses ini, dengan folder rumah sementara.
        lama = {k: os.environ.get(k) for k in ("USERPROFILE", "HOME")}
        os.environ.update({k: str(cls.rumah) for k in lama})
        sys.path.insert(0, str(AKAR / "dashboard"))
        try:
            cls.d = importlib.import_module("dashboard")
        finally:
            sys.path.pop(0)
            for k, v in lama.items():
                os.environ.pop(k) if v is None else os.environ.__setitem__(k, v)
        assert cls.d.RUMAH == cls.rumah / ".roblox-autopilot-horor"
        cls.server = cls.d.Server(0)
        cls.port = cls.server.port
        threading.Thread(target=cls.server.serve_forever, kwargs={"poll_interval": 0.05}, daemon=True).start()
        cls.addClassCleanup(lambda: (cls.server.shutdown(), cls.server.server_close()))

    def minta(self, jalur, cara="GET", badan=None, tuan=None, **kepala):
        c = http.client.HTTPConnection("127.0.0.1", self.port, timeout=10)
        c.putrequest(cara, jalur, skip_host=True, skip_accept_encoding=True)
        c.putheader("Host", tuan or f"localhost:{self.port}")
        isi = b"" if badan is None else badan if isinstance(badan, bytes) else json.dumps(badan).encode()
        if cara == "POST":
            c.putheader("Content-Length", str(len(isi)))
        for k, v in kepala.items():
            c.putheader(k.replace("_", "-"), v)
        c.endheaders(isi)
        r = c.getresponse()
        r.isi = r.read()
        c.close()
        return r

    def tulis(self, jalur, badan, **k):
        return self.minta(jalur, "POST", badan, **{"X_Kunci": self.server.kunci, "Content_Type": "application/json"} | k)

    def test_operator_code_and_revision(self):
        # Keep the process-local home isolated while the HTTP server handles ledger calls.
        from unittest.mock import patch
        with patch.dict(os.environ, self.env):
            url = f"/api/{self.id}/kendali"
            origin = f"http://localhost:{self.port}"
            key = self.cli("izin", self.game).splitlines()[-1]
            body = dict(action="pause", revision=0, target="", version="")
            self.assertEqual(self.tulis(url, body, X_Owner=key).status, 403)
            self.assertEqual(self.tulis(url, body, Origin=origin).status, 409)
            self.assertEqual(self.tulis(url, body, Origin=origin, X_Owner=key).status, 200)
            self.assertEqual(self.tulis(url, body, Origin=origin, X_Owner=key).status, 409)
            for name in self.d.pusat.PAGES:
                response = self.minta(f"/api/{self.id}/{name}")
                self.assertEqual(response.status, 200, name)
                self.assertNotIn(key.encode(), response.isi)
                self.assertNotIn(RAHASIA.encode(), response.isi)
            self.assertEqual(self.tulis(url, dict(body, action="resume", revision=1), Origin=origin, X_Owner=key).status, 200)
            self.assertEqual(self.tulis(url, dict(body, action="publish"), Origin=origin, X_Owner=key).status, 409)

    def test_monitor_is_separate_read_only_and_redacted(self):
        proc = subprocess.Popen([sys.executable, str(SKRIP), "pantau", str(self.game)], env=self.env,
                                stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, encoding="utf8")
        try:
            port = int(re.search(r"localhost:(\d+)", proc.stdout.readline())[1])
            token = proc.stdout.readline().strip()
            self.assertTrue(token)
            def request(route, method="GET", headers=None):
                conn = http.client.HTTPConnection("127.0.0.1", port, timeout=8)
                conn.request(method, route, headers={"Host": f"localhost:{port}", **(headers or {})})
                response = conn.getresponse()
                result = response.status, response.read()
                conn.close()
                return result
            auth = {"X-Pantau": token}
            self.assertNotIn(token.encode(), request("/")[1])
            self.assertEqual(request("/ringkas")[0], 403)
            self.assertEqual(request("/ringkas", headers=auth | {"Origin":"https://elsewhere.invalid"})[0], 403)
            self.assertEqual(request("/api/proyek", headers=auth)[0], 404)
            self.assertEqual(request("/api/matikan", "POST", auth)[0], 403)
            status, raw = request("/ringkas", headers=auth)
            self.assertEqual(status, 200)
            self.assertEqual(set(json.loads(raw)), {"stage","platform","progress","active","blocked","approvals"})
        finally:
            proc.terminate()
            proc.wait(timeout=10)
            proc.stdout.close()

    def test_no_raw_audition_or_voice_json(self):
        folder = self.game / "art-source/suara"
        for name in ("blind/key.json", "private/recording.wav", "script.json", "reviews.json", "takes/key/ready/take.json"):
            f = folder / name
            f.parent.mkdir(parents=True, exist_ok=True)
            f.write_bytes(b"PRIVATE")
            for uri in (f"/berkas/{self.id}/art-source/suara/{name}", f"/api/{self.id}/isi?berkas=art-source/suara/{name}"):
                self.assertEqual(self.minta(uri).status, 404)
        self.assertEqual(self.minta(f"/take/{self.id}/..%2fprivate").status, 404)

    def test_berkas_di_luar_proyek_ditolak(self):
        self.assertEqual(self.minta(f"/berkas/{self.id}/docs/studio/STATUS.md").status, 200)
        dasar = [f"/berkas/{self.id}/", f"/p/{self.server.tanda(self.id)}/{self.id}/"]
        jalan = ["../luar.md", "docs/studio/../../../luar.md", "docs/studio/%2e%2e/%2e%2e/%2e%2e/luar.md", "docs%2fstudio%2f..%2f..%2f..%2fluar.md",
                 "docs/studio/..%5c..%5c..%5cluar.md", "docs\\studio\\STATUS.md", "docs/studio/tembus/x.md", str(self.t / "luar.md").replace("\\", "/"),
                 "//localhost/c$/luar.md", "docs/studio/STATUS.md::$DATA", "docs/studio/STATUS.md.", "docs/studio/STATUS.md%20", "docs/studio/STATUS.md%00.png",
                 ".git/config", ".env", "CLAUDE.md", ".claude/settings.json", "src/server/Server", "docs/studio", "docs/studio/.env", "DOCS/../.env"]
        for awal, tuan in zip(dasar, (f"localhost:{self.port}", f"127.0.0.1:{self.port}")):
            for j in jalan:
                r = self.minta(awal + j.replace(" ", "%20"), tuan=tuan)
                self.assertIn(r.status, (400, 403, 404), j)
                self.assertNotIn(b"ISI", r.isi, j)
            r = self.minta(f"/api/{self.id}/isi?berkas=../luar.md")
            self.assertEqual(r.status, 404)

    def test_rahasia_tidak_ditampilkan(self):
        for f in ("token.txt", ".env", "kunci.pem", "cookie.json"):
            self.assertEqual(self.minta(f"/berkas/{self.id}/docs/studio/{f}").status, 404, f)
        for j in (f"/berkas/{self.id}/docs/studio/bocor.md", f"/api/{self.id}/isi?berkas=docs/studio/bocor.md", f"/api/{self.id}/cari?kata=tertulis"):
            r = self.minta(j)
            self.assertEqual(r.status, 200)
            self.assertIn("[disembunyikan]".encode(), r.isi)
            self.assertNotIn(RAHASIA.encode(), r.isi)
        for h in self.d.baca.HALAMAN_DATA:
            r = self.minta(f"/api/{self.id}/{h}")
            self.assertEqual(r.status, 200, h)
            for x in (RAHASIA, "ISI RAHASIA", "ISI LUAR", "token.txt", "tembus"):
                self.assertNotIn(x.encode(), r.isi, h)

    def test_situs_lain_ditolak(self):
        jalur = f"/berkas/{self.id}/docs/studio/STATUS.md"
        for k in ({"Origin": "https://jahat.example"}, {"Origin": "null"}, {"Sec_Fetch_Site": "cross-site"}, {"Sec_Fetch_Site": "same-site"},
                  {"Referer": "https://jahat.example/x"}, {"Origin": f"http://127.0.0.1:{self.port}"}, {"Referer": f"http://localhost:{self.port}0/"}):
            for j in ("/", "/api/proyek", jalur):
                r = self.minta(j, **k)
                self.assertEqual(r.status, 403, (j, k))
                self.assertIsNone(r.getheader("Access-Control-Allow-Origin"))
                self.assertNotIn(self.server.kunci.encode(), r.isi)
            self.assertEqual(self.tulis(f"/api/{self.id}/catatan", {"teks": "serang"}, **k).status, 403)
        for tuan in ("jahat.example", f"jahat.example:{self.port}", "localhost", f"localhost.jahat.example:{self.port}", f"192.168.1.2:{self.port}"):
            self.assertEqual(self.minta("/api/proyek", tuan=tuan).status, 403, tuan)
        self.assertEqual(self.minta("/", Sec_Fetch_Site="none").status, 200)
        self.assertNotIn("serang", (self.game / "docs/studio/CATATAN.md").read_text(encoding="utf-8"))

    def test_menulis_perlu_kunci_dan_json(self):
        j, b = f"/api/{self.id}/catatan", {"teks": "tanpa kunci"}
        self.assertEqual(self.tulis(j, b, X_Kunci="salah").status, 403)
        self.assertEqual(self.minta(j, "POST", b, Content_Type="application/json").status, 403)
        self.assertEqual(self.tulis(j, b, Content_Type="text/plain").status, 400)
        self.assertEqual(self.tulis(j, b"x" * 100_001).status, 400)
        self.assertEqual(self.tulis(j, b, tuan=f"127.0.0.1:{self.port}").status, 403)
        self.assertEqual(self.minta("/api/matikan").status, 404)
        for cara in ("PUT", "DELETE", "OPTIONS"):
            self.assertEqual(self.minta(j, cara).status, 501)
        self.assertNotIn("tanpa kunci", (self.game / "docs/studio/CATATAN.md").read_text(encoding="utf-8"))

    def test_prototipe_terpisah(self):
        baik = f"/p/{self.server.tanda(self.id)}/{self.id}/docs/studio/halaman.html"
        r = self.minta(baik, tuan=f"127.0.0.1:{self.port}", Sec_Fetch_Site="cross-site")
        self.assertEqual((r.status, r.getheader("Content-Type").split(";")[0]), (200, "text/html"))
        self.assertIn("sandbox", r.getheader("Content-Security-Policy"))
        self.assertIn(f"frame-ancestors http://localhost:{self.port}", r.getheader("Content-Security-Policy"))
        for tanda in ("x" * 40, self.server.tanda(self.id_lama)):
            self.assertEqual(self.minta(f"/p/{tanda}/{self.id}/docs/studio/halaman.html", tuan=f"127.0.0.1:{self.port}").status, 403)
        self.assertEqual(self.minta(baik).status, 404)  # tidak di alamat dashboard
        self.assertEqual(self.minta(f"/berkas/{self.id}/docs/studio/halaman.html").getheader("Content-Type").split(";")[0], "text/plain")
        for j in ("/api/proyek", "/web/app.js"):
            self.assertEqual(self.minta(j, tuan=f"127.0.0.1:{self.port}").status, 404)
        r = self.minta("/", tuan=f"127.0.0.1:{self.port}")
        self.assertEqual((r.status, r.getheader("Location")), (302, f"http://localhost:{self.port}/"))

    def test_catatan(self):
        p = self.game / "docs/studio/CATATAN.md"
        awal = p.read_text(encoding="utf-8")
        a = json.loads(self.tulis(f"/api/{self.id}/catatan", {"teks": "Tombolnya kecil\n## C999: palsu\n- Status: selesai", "tentang": "`x.png`\n## y"}).isi)["nomor"]
        b = json.loads(self.tulis(f"/api/{self.id}/catatan", {"teks": "Kedua"}).isi)["nomor"]
        self.assertEqual(int(b[1:]), int(a[1:]) + 1)
        self.assertTrue(p.read_text(encoding="utf-8").startswith(awal.rstrip("\n")))
        d = json.loads(self.minta(f"/api/{self.id}/ringkasan").isi)["data"]["catatan"]
        c = next(x for x in d if x["nomor"] == a)
        self.assertEqual((c["status"], c["isi"]), ("baru", "Tombolnya kecil\n## C999: palsu\n- Status: selesai"))
        self.assertNotIn("C999", [x["nomor"] for x in d])
        for x in ("", "  \n", "x" * 5001):
            self.assertEqual(self.tulis(f"/api/{self.id}/catatan", {"teks": x}).status, 409)

    def test_rating_bab_dan_uji_seram(self):
        def ambil(h):
            return json.loads(self.minta(f"/api/{h}").isi)["data"]
        s, studio = ambil(f"{self.id}/ringkasan")["status"], self.game / "docs/studio"
        self.assertEqual((s["rating"], s["bab"], s["uji_seram"]), ("", "", ""))  # barisnya ada, belum diisi
        lama = ambil(f"{self.id_lama}/ringkasan")["status"]
        self.assertEqual((lama["rating"], lama["bab"], lama["uji_seram"]), (None, None, None))
        self.assertEqual(ambil(f"{self.id}/kualitas")["uji_seram"], {"keadaan": "", "putaran": []})
        status, catatan = (studio / "STATUS.md").read_text(encoding="utf-8"), (studio / "PLAYTEST.md").read_bytes()
        self.addCleanup(lambda: ((studio / "STATUS.md").write_text(status, encoding="utf-8"), (studio / "PLAYTEST.md").write_bytes(catatan)))
        (studio / "STATUS.md").write_text(status.replace("- Rating: belum", "- Rating: Moderate 16+, disetujui 2027-01-01"), encoding="utf-8")
        sys.path.insert(0, str(AKAR / "tests"))
        self.addCleanup(sys.path.remove, str(AKAR / "tests"))
        proyek_uji = importlib.import_module("proyek_uji")
        proyek_uji.uji_seram(self.game, 1, *(f"{h} | {m} | ya | 7 | 6 | 1 | ya | tidak | ya" for h, m in zip("ABCDE", ("sendiri", "sendiri", "sendiri", "K1", "K1"))))
        proyek_uji.uji_seram(self.game, 2)
        d = ambil(f"{self.id}/kualitas")["uji_seram"]
        self.assertEqual(d["keadaan"], "menunggu penguji, putaran 2, 0 penguji")
        dua, satu = d["putaran"]
        self.assertEqual((satu["nomor"], satu["versi"], satu["putusan"]), (1, "abc1231", "LULUS"))
        self.assertIn("5 dari 5", satu["isi"])
        self.assertNotIn("<!--", satu["isi"])
        self.assertEqual((dua["putusan"], dua["isi"], dua["lembar"]["macam"]), ("", "", "halaman"))
        self.assertEqual(json.loads(self.minta("/api/proyek").isi)["proyek"][0]["rating"], "Moderate 16+, disetujui 2027-01-01")

    def test_centang_hanya_mengubah_satu_tanda(self):
        p = self.game / "peluncuran/PASANG.md"
        awal = p.read_bytes()
        l = json.loads(self.minta(f"/api/{self.id}/peluncuran").isi)["data"]["langkah"][2]
        d = {"baris": l["baris"], "teks": l["teks"], "nilai": True}
        self.assertEqual(self.tulis(f"/api/{self.id}/centang", d).status, 200)
        self.assertEqual([(a, b) for a, b in zip(awal.decode(), p.read_bytes().decode()) if a != b], [(" ", "x")])
        self.assertEqual(self.tulis(f"/api/{self.id}/centang", d | {"teks": "lain"}).status, 409)
        self.assertEqual(self.tulis(f"/api/{self.id}/centang", d | {"baris": 0}).status, 409)
        self.assertEqual(self.tulis(f"/api/{self.id}/centang", d | {"nilai": False}).status, 200)
        self.assertEqual(p.read_bytes(), awal)

    def test_baca_saja_tidak_pernah_ditulis(self):
        def isi():
            return {p: p.read_bytes() for p in self.lama.rglob("*") if p.is_file()}
        awal = isi()
        self.assertEqual(self.tulis(f"/api/{self.id_lama}/catatan", {"teks": "x"}).status, 409)
        self.assertEqual(self.tulis(f"/api/{self.id_lama}/centang", {"baris": 0, "teks": "x", "nilai": True}).status, 409)
        for h in self.d.baca.HALAMAN_DATA:
            self.assertEqual(self.minta(f"/api/{self.id_lama}/{h}").status, 200, h)
        self.assertEqual(isi(), awal)

    def test_potongan_media(self):
        j = f"/berkas/{self.id}/art-source/export/lagu.wav"
        r = self.minta(j, Range="bytes=100-199")
        self.assertEqual((r.status, len(r.isi), r.isi[0], r.getheader("Content-Range")), (206, 100, 100, "bytes 100-199/10240"))
        self.assertEqual(self.minta(j, Range="bytes=-5").isi, bytes(range(251, 256)))
        self.assertEqual(self.minta(j, Range="bytes=99999-").status, 416)
        self.assertEqual(self.minta(j, If_None_Match=self.minta(j).getheader("ETag")).status, 304)

    def test_sidik_berubah(self):
        def sidik():
            return json.loads(self.minta(f"/api/{self.id}/sidik").isi)["sidik"]
        a = sidik()
        self.assertEqual(a, sidik())
        (self.game / "docs/studio/PLAYTEST.md").write_text("baru")
        b = sidik()
        self.assertNotEqual(a, b)
        aktif = self.rumah / ".roblox-autopilot-horor/aktivitas"
        aktif.mkdir(exist_ok=True)
        (aktif / f"{self.id}.json").write_text('{"waktu": "2026-12-31T10:00:00+07:00", "kejadian": "x", "menunggu": null}')
        self.assertNotEqual(b, sidik())

    def test_tanpa_alamat_luar_di_halaman(self):
        for f in ("index.html", "app.js", "gaya.css", "tema.js"):
            self.assertIsNone(re.search(r"(?:src|href|url\(|import\()\W{0,3}https?:", (AKAR / "dashboard/web" / f).read_text(encoding="utf-8")), f)


class Menyalakan(Dasar):
    """Server sungguhan yang lepas dari proses ini."""

    def setelan(self, port):
        (self.rumah / ".roblox-autopilot-horor/setelan.json").write_text(json.dumps({"port": port}))

    def server(self):
        return json.loads((self.rumah / ".roblox-autopilot-horor/server.json").read_text())

    def test_sekali_jalan(self):
        # Port yang dipilih dipakai aplikasi lain, jadi pindah ke berikutnya.
        with socket.socket() as lain:
            lain.bind(("127.0.0.1", 0))
            lain.listen()
            port = lain.getsockname()[1]
            self.setelan(port)
            self.addCleanup(self.cli, "matikan")
            k = self.cli("buka", "--tanpa-browser", "--proyek", self.game, "--halaman", "aset")
            satu = self.server()
            self.assertGreater(satu["port"], port)
            self.assertIn("dipakai aplikasi lain", k)
            self.assertIn(f"http://localhost:{satu['port']}/#/{self.id}/aset", k)
            # Dipanggil lagi: server yang sama.
            self.cli("buka", "--tanpa-browser")
            self.assertEqual(self.server(), satu)
        # Aplikasinya salinan di folder pengguna, bukan di folder plugin.
        salinan = self.rumah / ".roblox-autopilot-horor/aplikasi"
        self.assertTrue((salinan / "dashboard.py").is_file())
        # Versi baru plugin menggantikan server lama.
        (salinan / "web/tema.js").write_text("// versi lama")
        self.cli("buka", "--tanpa-browser")
        self.assertNotIn("versi lama", (salinan / "web/tema.js").read_text(encoding="utf-8"))
        if os.name == "nt":
            pintasan = (self.rumah / ".roblox-autopilot-horor/Buka Dashboard.cmd").read_text()
            self.assertIn("%~dp0aplikasi", pintasan)
            self.assertNotIn(str(AKAR), pintasan)
        self.assertIn("menyala di", self.cli("daftar"))
        self.assertIn("dimatikan", self.cli("matikan"))
        self.assertIn("sedang mati", self.cli("daftar"))
        self.assertFalse((self.rumah / ".roblox-autopilot-horor/server.json").exists())


@unittest.skipUnless(os.name == "nt", "khusus Windows")
class ProsesLepasDitolak(Dasar):
    def test_cadangan_cim_memakai_folder_rumah_yang_sama(self):
        """Windows menolak CREATE_BREAKAWAY_FROM_JOB, jadi server dinyalakan lewat CIM."""
        rumah = self.rumah / ".roblox-autopilot-horor"
        (rumah / "setelan.json").write_text(json.dumps({"port": port_kosong()}))
        self.addCleanup(self.cli, "matikan")
        kode = f"""
import subprocess, sys
sys.path.insert(0, {str(AKAR / "dashboard")!r})
import dashboard
asli = subprocess.Popen
class Popen(asli):
    def __init__(self, *a, **k):
        if k.get("creationflags", 0) & 0x1000000:
            raise PermissionError(5, "Access is denied")
        super().__init__(*a, **k)
subprocess.Popen = Popen
dashboard.pasang_salinan()
print(dashboard.nyalakan()["port"])
"""
        r = subprocess.run([sys.executable, "-c", kode], env=self.env, capture_output=True, text=True, encoding="utf-8", timeout=90)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertEqual(json.loads((rumah / "server.json").read_text())["port"], int(r.stdout))


class Hook(Dasar):
    def catat(self, folder=None, **d):
        r = subprocess.run([sys.executable, str(HOOK)], input=json.dumps({"cwd": str(folder or self.game / "src"), "session_id": "s"} | d).encode(), env=self.env | {"CLAUDE_PROJECT_DIR": ""}, capture_output=True)
        self.assertEqual((r.returncode, r.stdout, r.stderr), (0, b"", b""))
        p = self.rumah / f".roblox-autopilot-horor/aktivitas/{self.id}.json"
        return json.loads(p.read_text(encoding="utf-8")) if p.exists() else None

    def test_catatan_aktivitas(self):
        berkas = sorted(self.game.rglob("*"))
        self.assertIsNone(self.catat(self.t, hook_event_name="Stop"))  # bukan proyek terdaftar
        d = self.catat(hook_event_name="UserPromptSubmit", prompt="ISI PESAN")
        self.assertIsNone(d["menunggu"])
        d = self.catat(hook_event_name="PermissionRequest", tool_name="Bash", tool_input={"command": "ISI PERINTAH"})
        self.assertIn("izin", d["menunggu"]["pesan"])
        d2 = self.catat(hook_event_name="PostToolUse", tool_name="Read", agent_id="lain")
        self.assertEqual(d2["menunggu"], d["menunggu"])  # agent lain bekerja, pertanyaannya belum dijawab
        self.assertIsNone(self.catat(hook_event_name="PostToolUse", tool_name="Bash")["menunggu"])
        self.assertIn("bertanya", self.catat(hook_event_name="PreToolUse", tool_name="AskUserQuestion")["menunggu"]["pesan"])
        self.assertIsNone(self.catat(hook_event_name="Stop")["menunggu"])
        self.assertNotIn("ISI", (self.rumah / f".roblox-autopilot-horor/aktivitas/{self.id}.json").read_text(encoding="utf-8"))
        self.assertEqual(sorted(self.game.rglob("*")), berkas)  # tidak ada berkas baru di proyek
        r = subprocess.run([sys.executable, str(HOOK)], input=b"rusak", env=self.env, capture_output=True)
        self.assertEqual((r.returncode, r.stderr), (0, b""))


if __name__ == "__main__":
    unittest.main()
