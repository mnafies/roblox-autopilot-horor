import pathlib
import sys
import tempfile
import unittest
from unittest.mock import Mock, patch

ROOT = pathlib.Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT / "dashboard"), str(ROOT / "kit")]
import rencana
import terbitkan
del sys.path[:2]


class Plan(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = pathlib.Path(tmp.name)
        self.docs = self.root / "docs/studio"
        self.docs.mkdir(parents=True)
        self.project = rencana.Proyek(dict(id="x", nama="x", folder=tmp.name))
        self.status = self.docs / "STATUS.md"

    def run_plan(self, *rows):
        data = "## Menunggu\n"
        for n, need, access in rows:
            data += f"""- [ ] {n}: work
  - Tahap: 1 Prototipe
  - Setelah: {need}
  - Akses: {access}
  - Pemilik: roblox-pembuat
  - Pemeriksa: roblox-qa
  - Selesai jika: observed
"""
        (self.docs / "BACKLOG.md").write_text(data)
        return rencana.plan(self.project.tugas(), 1)

    def test_parallel(self):
        result = self.run_plan(("T01","-","SRC"), ("T02","-","src/client"), ("T03","T01","studio"), ("T04","-","audio"))
        self.assertEqual(result["baru"], ["T01", "T04"])
        self.assertEqual(set(result["tunda"]), {"T02", "T03"})

    def test_stop(self):
        for need in ("T01", "T02"):
            with self.assertRaises(ValueError):
                self.run_plan(("T01",need,"studio"))
        self.run_plan(("T01","-","studio"), ("T02","-","Studio"))
        rows = self.project.tugas()
        for row in rows:
            row["kolom"] = "dikerjakan"
        with self.assertRaises(ValueError):
            rencana.plan(rows, 1)
        rows[0]["kolom"] = "selesai"
        with self.assertRaises(ValueError):
            rencana.plan(rows, 1)
        rows[0]["berkas"] = [{"ukuran": 2}]
        self.assertEqual(rencana.plan(rows, 1)["lanjut"], ["T02"])

    def test_changed_place(self):
        self.status.write_text("- DEV: 11, 22. LIVE: 33, 44\n")
        studio = dict(id="s", placeId=11, universeId=22, mode="Edit")
        with patch.multiple(terbitkan, daftar=Mock(return_value=[studio]), pastikan_privat=Mock(),
                            keadaan=Mock(return_value=(33, {"Shared":"sama"})), tangan=Mock()):
            with self.assertRaises(SystemExit):
                terbitkan.terbit(Mock(), self.status, Mock(folder=self.root))
            terbitkan.tangan.assert_not_called()
