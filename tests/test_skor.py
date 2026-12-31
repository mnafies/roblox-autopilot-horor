"""Tes skrip skor audit horor cerita. python -m unittest tests.test_skor"""
import pathlib
import re
import subprocess
import sys
import tempfile
import unittest

AKAR = pathlib.Path(__file__).resolve().parent.parent
SKOR = AKAR / "skills/audit-ketagihan/scripts/skor.py"
RUBRIK = (AKAR / "skills/audit-ketagihan/references/rubrik.md").read_text(encoding="utf-8")
CEK = {m[1]: (int(m[2]), m[3]) for m in re.finditer(r"^\| ([A-H]\d) .*?\| (\d+) \|.*\| (Kode|Main) \|$", RUBRIK, re.M)}


def jalankan(nilai, *opsi):
    with tempfile.TemporaryDirectory() as d:
        f = pathlib.Path(d) / "audit.md"
        f.write_text("[SKOR]\n" + "\n".join(f"| {c} | {v} | bukti |" for c, v in nilai.items()), encoding="utf-8")
        p = subprocess.run([sys.executable, str(SKOR), str(f), *opsi], capture_output=True, text=True, encoding="utf-8")
        return p.returncode, p.stdout + p.stderr


def penuh(**ganti):
    return {c: ganti.get(c, f"{p}/{p}") for c, (p, _) in CEK.items()}


class Skor(unittest.TestCase):
    def test_poin_kode_sama_dengan_yang_ditulis_di_psikologi_pemain(self):
        kode = sum(p for p, jenis in CEK.values() if jenis == "Kode")
        teks = (AKAR / "skills/psikologi-pemain/SKILL.md").read_text(encoding="utf-8")
        self.assertIn(f"dari {kode} poin", teks)

    def test_penuh_siap_diuji_luas(self):
        kode, hasil = jalankan(penuh())
        self.assertEqual(kode, 0, hasil)
        self.assertRegex(hasil, r"Skor Ketagihan : 100 / 100   Tingkat: Sangat memikat")
        self.assertIn("SIAP DIUJI LUAS", hasil)

    def test_tidak_ingin_lanjut_dibatasi_49(self):
        self.assertIn("Skor Ketagihan : 49 / 100", jalankan(penuh(C1="0/8"))[1])

    def test_awal_yang_lambat_dibatasi_69(self):
        self.assertIn("Skor Ketagihan : 69 / 100", jalankan(penuh(A2="0/6"))[1])

    def test_tanda_merah_selalu_belum(self):
        self.assertIn("BELUM (tanda merah: M4)", jalankan(penuh(), "--merah", "M4")[1])

    def test_data_butuh_cukup_pemain(self):
        self.assertIn("Skor Data      : belum ada", jalankan(penuh(), "--bab1", "50", "--n-bab1", "100", "--lanjut", "80", "--n-lanjut", "400")[1])
        hasil = jalankan(penuh(), "--bab1", "35", "--n-bab1", "900", "--lanjut", "80", "--n-lanjut", "400")[1]
        self.assertIn("Skor Data      : 82", hasil)  # (20 + 25) / 55

    def test_nilai_yang_tidak_mungkin_ditolak(self):
        self.assertEqual(jalankan(penuh(C1="7/8"))[0], 1)


if __name__ == "__main__":
    unittest.main()
