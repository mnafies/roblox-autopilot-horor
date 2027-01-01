"""python -m unittest tests/test_kit.py   (tanpa Studio dan tanpa alat Luau)"""
import json
import pathlib
import shutil
import subprocess
import sys
import tempfile
import unittest

AKAR = pathlib.Path(__file__).resolve().parent.parent
SRC = AKAR / "kit/src"


class Pasang(unittest.TestCase):
    def setUp(self):
        t = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        self.addCleanup(t.cleanup)
        self.t = pathlib.Path(t.name)
        self.game = self.t / "game uji"
        for f in ("docs/studio/STATUS.md", "art-source/theme/theme.json"):
            (self.game / f).parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(AKAR / "templat/isi" / f, self.game / f)

    def jalan(self, *a, skrip=AKAR / "kit/pasang.py", folder=None):
        return subprocess.run([sys.executable, str(skrip), str(folder or self.game), *a], capture_output=True, text=True, encoding="utf-8")

    def lulus(self, *a, **k):
        r = self.jalan(*a, **k)
        self.assertEqual(r.returncode, 0, r.stderr)
        return r.stdout

    def isi(self):
        return {p.relative_to(self.game).as_posix(): p.read_bytes() for p in self.game.rglob("*") if p.is_file()}

    def test_pasang_baru_lalu_ulang(self):
        self.lulus()
        ada = {p.relative_to(self.game / "src").as_posix() for p in (self.game / "src").rglob("*.luau")}
        self.assertEqual(ada, {p.relative_to(SRC).as_posix() for p in SRC.rglob("*.luau")} | {"first/First/Theme.luau", "shared/Shared/Words.luau"})
        catatan = json.loads((self.game / "docs/studio/kit.json").read_text(encoding="utf-8"))
        self.assertIn(f"- Versi kit: {catatan['versi']}\n", (self.game / "docs/studio/STATUS.md").read_text(encoding="utf-8"))
        self.assertNotIn("server/Server/Products.luau", catatan["berkas"])
        sebelum = self.isi()
        self.lulus()
        self.assertEqual(self.isi(), sebelum)

    def test_berkas_game_tidak_pernah_ditimpa(self):
        self.lulus()
        milik = [self.game / "src" / f for f in ("server/Server/Products.luau", "shared/Shared/GameConfig.luau", "shared/Shared/Ids.luau", "server/Server/Main.server.luau",
                                                 "client/Client/Main.client.luau", "first/First/LoadingLook.luau")]
        for p in milik:
            p.write_text("punya game", encoding="utf-8")
        self.lulus("--paksa")
        for p in milik:
            self.assertEqual(p.read_text(encoding="utf-8"), "punya game", p.name)

    def test_berkas_kit_yang_diubah_menghentikan_pemasangan(self):
        self.lulus()
        p = self.game / "src/server/Server/Kit/Economy.luau"
        asli = p.read_text(encoding="utf-8")
        p.write_text(asli + "-- diubah\n", encoding="utf-8")
        (self.game / "src/client/Client/Kit/Hud.luau").unlink()
        sebelum = self.isi()
        r = self.jalan()
        self.assertNotEqual(r.returncode, 0)
        self.assertIn("server/Server/Kit/Economy.luau", r.stderr)
        self.assertEqual(self.isi(), sebelum)
        self.lulus("--paksa")
        self.assertEqual(p.read_text(encoding="utf-8"), asli)

    def test_akhir_baris_windows_bukan_perubahan(self):
        self.lulus()
        p = self.game / "src/server/Server/Kit/Economy.luau"
        p.write_bytes(p.read_bytes().replace(b"\n", b"\r\n"))
        self.lulus()

    def test_naik_versi(self):
        self.lulus()
        plugin = self.t / "plugin/kit"
        shutil.copytree(AKAR / "kit", plugin)
        v = plugin / "src/shared/Shared/Kit/Version.luau"
        v.write_text(v.read_text(encoding="utf-8").replace("1.5.0", "9.9.9"), encoding="utf-8")
        (plugin / "src/client/Client/Kit/Social.luau").unlink()
        (plugin / "src/client/Client/Kit/Baru.luau").write_text("return {}\n", encoding="utf-8")
        self.assertIn("sebelumnya", self.lulus(skrip=plugin / "pasang.py"))
        kit = self.game / "src/client/Client/Kit"
        self.assertFalse((kit / "Social.luau").exists())
        self.assertTrue((kit / "Baru.luau").exists())
        self.assertIn("- Versi kit: 9.9.9\n", (self.game / "docs/studio/STATUS.md").read_text(encoding="utf-8"))

    def test_tema(self):
        self.lulus()
        f = self.game / "art-source/theme/theme.json"
        d = json.loads(f.read_text(encoding="utf-8"))
        d["peran"] |= {"coin": "#112233", "textMuted": "#222222"}  # gelap di atas panel gelap
        f.write_text(json.dumps(d), encoding="utf-8")
        self.assertIn("PERINGATAN: textMuted", self.lulus("--tema"))
        tema = self.game / "src/first/First/Theme.luau"
        self.assertIn("coin = Color3.fromRGB(17, 34, 51)", tema.read_text(encoding="utf-8"))
        sebelum = tema.read_bytes()
        for rusak in ({"panel": "putih"}, {"panel": "#FFFFFF\"); error("}, {"panel": 5}):
            f.write_text(json.dumps(d | {"peran": d["peran"] | rusak}), encoding="utf-8")
            r = self.jalan("--tema")
            self.assertNotEqual(r.returncode, 0, rusak)
            self.assertNotIn("Traceback", r.stderr)
        f.write_text("{", encoding="utf-8")
        self.assertIn("GAGAL", self.jalan("--tema").stderr)
        self.assertEqual(tema.read_bytes(), sebelum)

    def test_teks(self):
        self.lulus()
        kata, f = self.game / "src/shared/Shared/Words.luau", self.game / "art-source/teks/cerita.csv"
        self.assertNotIn("] = ", kata.read_text(encoding="utf-8"))  # tanpa teks: hanya bahasa Inggris
        f.parent.mkdir(parents=True, exist_ok=True)
        kepala = "Key,Source,Context,Example,id\n"
        f.write_text(kepala + 'a,"Say ""no"", then run",,,"Bilang ""tidak"", lalu lari"\nb,Find {count} fuses,,,Cari {count} sekring\nc,Not yet,,,\n', encoding="utf-8-sig")
        keluar = self.lulus("--teks")
        self.assertIn("2 kalimat", keluar)
        self.assertIn("PERINGATAN: 1 kalimat", keluar)
        isi = kata.read_text(encoding="utf-8")
        self.assertIn(r'["Say \"no\", then run"] = "Bilang \"tidak\", lalu lari"', isi)
        self.assertIn('["Find {count} fuses"] = "Cari {count} sekring"', isi)
        for rusak in ("a,Find {count},,,Cari {jumlah}\n", "a,Run,,,Lari\nb,Run,,,Kabur\n"):
            f.write_text(kepala + rusak, encoding="utf-8")
            self.assertIn("GAGAL", self.jalan("--teks").stderr)
            self.assertEqual(kata.read_text(encoding="utf-8"), isi)

    def test_tema_dari_figcraft(self):
        """Ekspor variabel FigCraft jadi theme.json, dan satu warna yang diganti sampai ke Theme.luau."""
        def var(i, nama, nilai):
            return {f"V:{i}": {"name": nama, "valuesByMode": {"m": nilai}}}
        def warna(r, g, b):
            return {"r": r / 255, "g": g / 255, "b": b / 255, "a": 1}
        dasar = [("ink", warna(27, 30, 43)), ("putih", warna(255, 255, 255)), ("biru", warna(47, 107, 255)), ("hijau", warna(31, 157, 97)), ("merah", warna(217, 58, 58)), ("bintang", warna(255, 90, 160))]
        peran = [("panel", 1), ("textMain", 0), ("textMuted", 0), ("buttonPrimary", 2), ("buttonPrimaryText", 1), ("success", 3), ("danger", 4), ("reward", 5)]
        isi = {"dasar": dasar, "peran": [(n, {"type": "VARIABLE_ALIAS", "id": f"V:{i}"}) for n, i in peran], "jarak": [("s", 8.0), ("m", 16.0), ("l", 24.0)],
               "sudut": [("tombol", 12.0), ("panel", 16.0)], "huruf": [("judul", "Builder Sans"), ("isi", "Builder Sans"), ("ukuranIsi", 18.0)]}
        v, k, n = {}, {}, 0
        for nama, daftar in isi.items():
            k[nama] = {"name": nama, "defaultModeId": "m", "variableIds": [f"V:{n + i}" for i in range(len(daftar))]}
            for x, nilai in daftar:
                v |= var(n, x, nilai)
                n += 1
        k["pustaka"] = {"name": "dasar", "remote": True, "defaultModeId": "m", "variableIds": []}
        asal, tujuan = self.t / "variables.json", self.game / "art-source/theme/theme.json"
        asal.write_text(json.dumps({"meta": {"variables": v, "variableCollections": k}}), encoding="utf-8")
        skrip = AKAR / "kit/dari_figcraft.py"
        self.lulus(str(tujuan), skrip=skrip, folder=asal)
        self.assertEqual(json.loads(tujuan.read_text(encoding="utf-8"))["peran"]["reward"], "bintang")
        self.lulus()
        tema = (self.game / "src/first/First/Theme.luau").read_text(encoding="utf-8")
        self.assertIn("reward = Color3.fromRGB(255, 90, 160)", tema)
        self.assertIn("families/BuilderSans.json", tema)
        sebelum = tujuan.read_bytes()
        del k["huruf"]
        asal.write_text(json.dumps({"meta": {"variables": v, "variableCollections": k}}), encoding="utf-8")
        self.assertIn("huruf", self.jalan(str(tujuan), skrip=skrip, folder=asal).stderr)
        self.assertEqual(tujuan.read_bytes(), sebelum)

    def test_bukan_folder_game_ditolak(self):
        lain = self.t / "lain"
        lain.mkdir()
        self.assertNotEqual(self.jalan(folder=lain).returncode, 0)
        self.assertEqual(list(lain.iterdir()), [])

    def test_tanpa_tabel_lemah(self):
        """Luau boleh membuang kunci Instance dari tabel lemah, jadi batas atau pembelian bisa terlupa diam-diam."""
        for f in (AKAR / "kit/src").rglob("*.luau"):
            if "ThirdParty" not in f.parts:
                self.assertNotIn("__mode", f.read_text(encoding="utf-8"), f)



class Sambungkan(unittest.TestCase):
    """Bagian yang bisa diperiksa tanpa Studio. Kliknya dicoba sendiri di Studio."""

    def test_jenis_skrip_dan_baris(self):
        sys.path.insert(0, str(AKAR / "kit"))
        self.addCleanup(sys.path.remove, str(AKAR / "kit"))
        import sambungkan
        with tempfile.TemporaryDirectory() as t:
            akar = pathlib.Path(t)
            (akar / "Kit").mkdir()
            (akar / "Main.server.luau").write_bytes(b"a\r\nb")
            (akar / "Kit/Hud.client.luau").write_bytes(b"c")
            (akar / "Kit/Data.luau").write_bytes("é".encode())
            self.assertEqual(sambungkan.ringkas(sambungkan.di_disk(akar)), {"Main": "S3-93625", "Kit/Hud": "C1-99", "Kit/Data": f"M2-{195 * 31 + 169}"})

    def test_isi_berbeda_dengan_panjang_sama_ketahuan(self):
        sys.path.insert(0, str(AKAR / "kit"))
        self.addCleanup(sys.path.remove, str(AKAR / "kit"))
        import sambungkan
        self.assertNotEqual(sambungkan.ringkas({"A": ("M", "x = 1")}), sambungkan.ringkas({"A": ("M", "x = 2")}))

    def test_tanpa_kit_berhenti_sebelum_membuka_studio(self):
        with tempfile.TemporaryDirectory() as t:
            r = subprocess.run([sys.executable, str(AKAR / "kit/sambungkan.py"), t, "--place", "1"], capture_output=True, text=True, encoding="utf-8")
        self.assertNotEqual(r.returncode, 0)
        self.assertIn("pasang.py" if sys.platform == "win32" else "Windows", r.stdout)


class Terbitkan(unittest.TestCase):
    """Publish hanya untuk DEV yang privat. Kliknya dicoba sendiri di Studio."""

    def test_id_dibaca_dari_status(self):
        sys.path.insert(0, str(AKAR / "kit"))
        self.addCleanup(sys.path.remove, str(AKAR / "kit"))
        import terbitkan
        with tempfile.TemporaryDirectory() as t:
            f = pathlib.Path(t) / "STATUS.md"
            f.write_text("- DEV: belum. LIVE: belum\n", encoding="utf-8")
            self.assertEqual((terbitkan.baca_id(f, "DEV"), terbitkan.baca_id(f, "LIVE")), (None, None))
            f.write_text("- DEV: 11, 22. LIVE: 33, 44\n", encoding="utf-8")
            self.assertEqual((terbitkan.baca_id(f, "DEV"), terbitkan.baca_id(f, "LIVE")), ((11, 22), (33, 44)))

    def test_bukan_folder_game_ditolak(self):
        with tempfile.TemporaryDirectory() as t:
            r = subprocess.run([sys.executable, str(AKAR / "kit/terbitkan.py"), t], capture_output=True, text=True, encoding="utf-8")
        self.assertNotEqual(r.returncode, 0)

    def test_tidak_pernah_mengklik_rilis_ke_umum(self):
        ps = "\n".join(b for b in (AKAR / "kit/terbitkan.ps1").read_text(encoding="utf-8").splitlines() if not b.lstrip().startswith("#"))
        self.assertNotRegex(ps, r"Release|Continue|Audience Settings|Publish As")
        py = (AKAR / "kit/terbitkan.py").read_text(encoding="utf-8")
        self.assertEqual(py.count("pastikan_privat(s, dev[1])"), 2, "diperiksa sebelum dan sesudah mengirim")
        self.assertNotRegex(py, r'method="(POST|PATCH|PUT|DELETE)"')


if __name__ == "__main__":
    unittest.main()
