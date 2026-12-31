"""python -m unittest discover tests"""
import json
import os
import pathlib
import subprocess
import sys
import tempfile
import unittest

AKAR = pathlib.Path(__file__).resolve().parent.parent
SKRIP = AKAR / "skills" / "cadangan" / "scripts" / "cadangan.py"


def git(folder, *arg):
    subprocess.run(["git", "-c", "user.name=t", "-c", "user.email=t@t.invalid", "-c", "core.autocrlf=false", *arg],
                   cwd=folder, check=True, capture_output=True)


class Cadangan(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        self.addCleanup(self.tmp.cleanup)
        t = pathlib.Path(self.tmp.name)
        self.lokasi, self.proyek, self.seni = t / "cadangan", t / "game saya", t / "seni luar"
        self.rumah = t / "rumah"
        for p in (self.proyek / "src", self.proyek / "node_modules" / "x", self.proyek / "kosong", self.seni, self.rumah):
            p.mkdir(parents=True)
        git(self.proyek, "init", "-q")
        (self.proyek / ".gitignore").write_text("rahasia.env\nnode_modules/\n")
        (self.proyek / "src" / "a.luau").write_text("print(1)\n")
        git(self.proyek, "add", "-A")
        git(self.proyek, "commit", "-qm", "awal")
        (self.proyek / "src" / "a.luau").write_text("print(2) -- belum di-commit\n")
        (self.proyek / "baru é.txt").write_text("belum dilacak", encoding="utf-8")
        (self.proyek / "rahasia.env").write_text("KUNCI=1")
        (self.proyek / "node_modules" / "x" / "i.js").write_text("x")
        (self.seni / "naga.blend").write_bytes(b"\0seni")
        self.rbxl = t / "tempat.rbxl"
        self.rbxl.write_bytes(b"<roblox!isi")

    def jalan(self, *arg, lulus=True):
        env = {**os.environ, "USERPROFILE": str(self.rumah), "HOME": str(self.rumah)}
        r = subprocess.run([sys.executable, str(SKRIP), *map(str, arg)], capture_output=True, text=True,
                           encoding="utf-8", env=env)
        self.assertEqual(r.returncode == 0, lulus, r.stdout + r.stderr)
        return r.stdout + r.stderr

    def buat(self, *arg, **kw):
        self.jalan("buat", self.proyek, "--nama", "Game Uji", "--lokasi", self.lokasi, *arg, **kw)
        return max((self.lokasi / "Game Uji").iterdir())

    def test_isi_lengkap_termasuk_yang_belum_di_commit_dan_diabaikan(self):
        c = self.buat("--rbxl", self.rbxl, "--tambahan", self.seni)
        p = c / "proyek"
        self.assertIn("print(2)", (p / "src" / "a.luau").read_text())
        for ada in (".git/HEAD", "baru é.txt", "rahasia.env", "kosong"):
            self.assertTrue((p / ada).exists(), ada)
        self.assertFalse((p / "node_modules").exists())
        self.assertTrue((c / "tambahan" / "seni luar" / "naga.blend").exists())
        self.assertTrue((c / "place" / "tempat.rbxl").exists())
        m = json.loads((c / "cadangan.json").read_text(encoding="utf-8"))
        self.assertEqual(m["dilewati"], ["proyek/node_modules"])
        self.assertNotIn("KUNCI", json.dumps(m))

    def test_rbxl_belum_terbukti_sampai_dibuka(self):
        c = self.buat("--rbxl", self.rbxl)
        self.assertIn("belum terbukti", self.jalan("daftar", "--lokasi", self.lokasi))
        self.jalan("rbxl-terbuka", c)
        self.assertNotIn("belum terbukti", self.jalan("daftar", "--lokasi", self.lokasi))

    def test_cek_menemukan_berkas_rusak_hilang_dan_tambahan(self):
        for rusak in ("ubah", "hapus", "tambah"):
            with self.subTest(rusak):
                c = self.buat()
                b = c / "proyek" / "src" / "a.luau"
                b.unlink() if rusak == "hapus" else (b.write_text("x") if rusak == "ubah" else (c / "proyek" / "z").write_text("z"))
                self.jalan("cek", c, lulus=False)
                self.assertIn("GAGAL", self.jalan("daftar", "--lokasi", self.lokasi))

    def test_git_rusak_gagal(self):
        for o in (self.proyek / ".git" / "objects").glob("??/*"):
            os.chmod(o, 0o666)
            o.write_bytes(b"rusak")
        self.buat(lulus=False)

    def test_penunjuk_lfs_gagal(self):
        (self.proyek / "m.glb").write_text("version https://git-lfs.github.com/spec/v1\noid sha256:00\nsize 9\n")
        self.buat(lulus=False)

    def test_dua_cadangan_tidak_saling_menimpa(self):
        self.assertNotEqual(self.buat(), self.buat())

    def test_menolak_lokasi_di_dalam_proyek(self):
        self.jalan("buat", self.proyek, "--nama", "G", "--lokasi", self.proyek / "c", lulus=False)

    def test_menolak_nama_yang_keluar_dari_lokasi(self):
        self.jalan("buat", self.proyek, "--nama", "../luar", "--lokasi", self.lokasi, lulus=False)

    def test_ruang_kurang_berhenti_tanpa_menulis(self):
        self.jalan("buat", self.proyek, "--nama", "G", "--lokasi", self.lokasi, "--sisa-minimal-gb", "99999999", lulus=False)
        self.assertFalse((self.lokasi / "G").exists())

    def test_worktree_ditolak(self):
        w = pathlib.Path(self.tmp.name) / "wt"
        git(self.proyek, "worktree", "add", "-q", str(w))
        self.jalan("buat", w, "--nama", "G", "--lokasi", self.lokasi, lulus=False)

    def test_pulihkan_sama_persis_ke_folder_baru(self):
        c = self.buat("--tambahan", self.seni)
        baru = pathlib.Path(self.tmp.name) / "hasil"
        self.jalan("pulihkan", c, baru)
        isi = lambda d: {str(f.relative_to(d)): f.read_bytes() for f in d.rglob("*")
                         if f.is_file() and "node_modules" not in f.parts}
        self.assertEqual(isi(self.proyek), isi(baru / "proyek"))
        self.assertEqual(isi(self.seni), isi(baru / "tambahan" / "seni luar"))
        self.jalan("pulihkan", c, baru, lulus=False)

    def test_pulihkan_menolak_cadangan_rusak(self):
        c = self.buat()
        (c / "proyek" / "src" / "a.luau").write_text("rusak")
        self.jalan("pulihkan", c, pathlib.Path(self.tmp.name) / "h", lulus=False)

    def test_lokasi_dari_setelan(self):
        (self.rumah / ".roblox-autopilot-horor").mkdir()
        (self.rumah / ".roblox-autopilot-horor" / "setelan.json").write_text(json.dumps({"folder_cadangan": str(self.lokasi)}))
        self.jalan("buat", self.proyek, "--nama", "Setelan")
        self.assertTrue((self.lokasi / "Setelan").exists())


if __name__ == "__main__":
    unittest.main()
