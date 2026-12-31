"""Tes gerbang uji seram. python -m unittest tests.test_gerbang"""
import pathlib
import re
import subprocess
import sys
import tempfile
import unittest

AKAR = pathlib.Path(__file__).resolve().parent.parent
GERBANG = AKAR / "skills/horor/scripts/gerbang.py"
STATUS = "# Status\n\n- Game: Uji\n- Rating: Moderate 16+ (disetujui 2027-01-01)\n- Uji seram: belum\n"
PLAYTEST = "# Catatan playtest\n\n<!-- hasil-uji -->\n\n## Uji lain\n"

# kode, main, baru, lalu per puncak "takut senang kesal", aturan monster, berhenti karena, ingin lanjut
BAIK = [
    "A | sendiri | ya | 7 | 6 | 1 | 8 | 7 | 2 | ya | tidak | ya",
    "B | sendiri | ya | 6 | 6 | 1 | 5 | 7 | 2 | ya | tidak | ya",
    "C | K1 | ya | 3 | 8 | 1 | 7 | 7 | 0 | ya | tidak | ya",
    "D | K1 | ya | 6 | 8 | 1 | 4 | 7 | 0 | tidak | tidak | ya",
    "E | sendiri | ya | 2 | 5 | 3 | 3 | 4 | 5 | tidak | kesal | tidak",
]


class Gerbang(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.studio = pathlib.Path(self.tmp.name) / "docs/studio"
        self.studio.mkdir(parents=True)
        (self.studio / "STATUS.md").write_text(STATUS, encoding="utf-8")
        (self.studio / "PLAYTEST.md").write_text(PLAYTEST, encoding="utf-8")

    def jalan(self, *argumen, gagal=False):
        p = subprocess.run([sys.executable, str(GERBANG), argumen[0], self.tmp.name, *argumen[1:]], capture_output=True, text=True, encoding="utf-8")
        self.assertEqual(p.returncode != 0, gagal, p.stdout + p.stderr)
        return p.stdout + p.stderr

    def siapkan(self, *opsi, **kw):
        return self.jalan("siapkan", "--versi", "abc1234", "--puncak", "Lampu lorong padam (menit 4)", "--puncak", "Dikejar ke loteng <menit 11>", *opsi, **kw)

    def berkas(self, putaran=1):
        return self.studio / f"uji-seram/putaran-{putaran}/HASIL.md"

    def isi(self, baris, putaran=1):
        f = self.berkas(putaran)
        teks = re.sub(r"^\| [A-H] \|.*\n", "", f.read_text(encoding="utf-8"), flags=re.M)
        kepala = re.search(r"^\| Penguji \|.*\n\| ---.*\n", teks, re.M)
        f.write_text(teks[:kepala.end()] + "".join(f"| {b} |\n" for b in baris) + teks[kepala.end():], encoding="utf-8")

    def baca(self, nama):
        return (self.studio / nama).read_text(encoding="utf-8")

    def test_siapkan_membuat_lembar_dan_mengunci_batas(self):
        self.siapkan()
        lembar = (self.berkas().parent / "lembar.html").read_text(encoding="utf-8")
        self.assertIn("Dikejar ke loteng &lt;menit 11&gt;", lembar)
        self.assertIn("16 tahun", lembar)
        self.assertNotIn("{{", lembar + self.berkas().read_text(encoding="utf-8"))
        self.assertRegex(self.berkas().read_text(encoding="utf-8"), r"- Dikunci: \d{4}-\d\d-\d\d, [0-9a-f]{8}")
        self.assertIn("- Uji seram: menunggu penguji, putaran 1, 0 penguji", self.baca("STATUS.md"))

    def test_restricted_memakai_18(self):
        (self.studio / "STATUS.md").write_text(STATUS.replace("Moderate 16+", "Restricted 18+"), encoding="utf-8")
        self.siapkan()
        lembar = (self.berkas().parent / "lembar.html").read_text(encoding="utf-8")
        self.assertIn("18 tahun", lembar)
        self.assertNotIn("16 tahun", lembar)

    def test_rating_belum_ada_ditolak(self):
        (self.studio / "STATUS.md").write_text(STATUS.replace("Moderate 16+ (disetujui 2027-01-01)", "belum"), encoding="utf-8")
        self.assertIn("rating", self.siapkan(gagal=True).lower())

    def test_lulus(self):
        self.siapkan()
        self.isi(BAIK)
        hasil = self.jalan("hitung")
        self.assertIn("LULUS", hasil)
        self.assertNotIn("BELUM", hasil)
        self.assertIn("4 dari 5", hasil)
        self.assertIn("- Uji seram: lulus, putaran 1, 5 penguji", self.baca("STATUS.md"))
        self.assertIn("4 dari 5", self.baca("PLAYTEST.md"))

    def test_dihitung_dua_kali_tidak_menggandakan_catatan(self):
        self.siapkan()
        self.isi(BAIK)
        self.jalan("hitung")
        self.jalan("hitung")
        self.assertEqual(self.baca("PLAYTEST.md").count("## Uji seram putaran 1"), 1)
        self.assertIn("## Uji lain", self.baca("PLAYTEST.md"))

    def test_belum_ada_jawaban_tidak_pernah_lulus(self):
        self.siapkan()
        self.assertIn("belum ada jawaban", self.jalan("hitung", gagal=True).lower())
        self.assertIn("menunggu penguji", self.baca("STATUS.md"))

    def test_sel_kosong_ditanyakan_bukan_ditebak(self):
        self.siapkan()
        self.isi([*BAIK[:4], "E | sendiri | ya | 9 | 5 | 3 | 9 | 4 | 5 | ya | tidak | "])
        hasil = self.jalan("hitung", gagal=True)
        self.assertIn("Penguji E: Ingin lanjut", hasil)
        self.assertNotIn("LULUS", hasil)

    def test_kurang_dari_lima_belum_cukup_terbukti(self):
        self.siapkan()
        self.isi(BAIK[:4])
        self.assertIn("belum cukup terbukti", self.jalan("hitung"))
        self.assertIn("- Uji seram: belum lulus, putaran 1, 4 penguji", self.baca("STATUS.md"))

    def test_yang_pernah_melihat_tidak_dihitung(self):
        self.siapkan()
        self.isi([*BAIK[:4], BAIK[4].replace("| ya |", "| tidak |", 1)])
        self.assertIn("belum cukup terbukti", self.jalan("hitung"))

    def test_susunan_penguji_harus_ada_sendirian_dan_kelompok(self):
        self.siapkan()
        self.isi([b.replace("K1", "sendiri") for b in BAIK])
        self.assertIn("belum cukup terbukti", self.jalan("hitung"))

    def test_enam_orang_butuh_lima_yang_takut(self):
        self.siapkan()
        self.isi([*BAIK, "F | sendiri | ya | 5 | 5 | 1 | 5 | 5 | 1 | ya | tidak | ya"])
        hasil = self.jalan("hitung")
        self.assertIn("BELUM LULUS", hasil)
        self.assertIn("4 dari 6, perlu 5", hasil)

    def test_berhenti_karena_takut_tidak_dihitung_gagal(self):
        self.siapkan()
        self.isi([*BAIK[:3], "D | K1 | ya | 9 | 3 | 1 | - | - | - | tidak | takut | ya", BAIK[4]])
        self.assertIn("LULUS", self.jalan("hitung"))

    def test_dua_orang_berhenti_karena_bingung_gagal(self):
        self.siapkan()
        self.isi([*BAIK[:3], "D | K1 | ya | 9 | 3 | 1 | - | - | - | tidak | bingung | ya", BAIK[4]])
        self.assertIn("BELUM LULUS", self.jalan("hitung"))

    def test_batas_yang_diubah_setelah_dikunci_ditolak(self):
        self.siapkan()
        f = self.berkas()
        f.write_text(f.read_text(encoding="utf-8").replace("| Takut 6 atau lebih | 80% |", "| Takut 6 atau lebih | 20% |"), encoding="utf-8")
        self.isi(BAIK)
        self.assertIn("setelah dikunci", self.jalan("hitung", gagal=True))

    def test_batas_boleh_diubah_sebelum_uji(self):
        self.siapkan()
        self.siapkan("--batas-takut", "60")
        self.assertIn("| Takut 6 atau lebih | 60% |", self.berkas().read_text(encoding="utf-8"))
        self.assertFalse(self.berkas(2).exists())

    def test_putaran_yang_sudah_ada_jawabannya_tidak_ditimpa(self):
        self.siapkan()
        self.isi(BAIK[:2])
        self.assertIn("sudah ada jawaban", self.siapkan(gagal=True))

    def test_putaran_kedua_setelah_belum_lulus_dan_usul_setelah_dua_kali(self):
        jelek = [re.sub(r"\| ya$", "| tidak", b) for b in BAIK]
        self.siapkan()
        self.isi(jelek)
        self.assertNotIn("Dua putaran", self.jalan("hitung"))
        self.siapkan()
        self.isi(jelek, 2)
        self.assertIn("Dua putaran", self.jalan("hitung"))
        self.assertIn("- Uji seram: belum lulus, putaran 2, 5 penguji", self.baca("STATUS.md"))

    def test_nama_dan_kontak_ditolak(self):
        self.siapkan()
        self.isi([BAIK[0].replace("A |", "Budi |", 1), *BAIK[1:]])
        self.assertIn("bukan nama", self.jalan("hitung", gagal=True))
        self.isi(BAIK)
        f = self.berkas()
        f.write_text(re.sub(r"^\| Budi .*\n", "", f.read_text(encoding="utf-8"), flags=re.M) + "\n- A: seram, hubungi 081234567890\n", encoding="utf-8")
        self.assertIn("kontak", self.jalan("hitung", gagal=True))

    def test_nilai_di_luar_batas_ditolak(self):
        self.siapkan()
        self.isi([BAIK[0].replace("| 7 |", "| 12 |", 1), *BAIK[1:]])
        self.assertIn("0 sampai 9", self.jalan("hitung", gagal=True))

    def tamat(self, menit, **kw):
        if not (self.studio / "uji-seram/TAMAT.md").exists():
            self.jalan("tamat", gagal=True)
        f = self.studio / "uji-seram/TAMAT.md"
        teks = re.sub(r"^\| [A-H] \|.*\n", "", f.read_text(encoding="utf-8"), flags=re.M)
        baris = "".join(f"| {'ABCDEFGH'[i]} | ya | sendiri | {'ya' if m else 'tidak'} | {m or 40} | {'-' if m else 3} | {'-' if m else 'mengantuk'} |\n" for i, m in enumerate(menit))
        kepala = re.search(r"^\| Penguji \|.*\n\| ---.*\n", teks, re.M)
        f.write_text(teks[:kepala.end()] + baris + teks[kepala.end():], encoding="utf-8")
        return self.jalan("tamat", **kw)

    def test_tamat_lima_orang_dan_waktu_tengah(self):
        hasil = self.tamat([85, 92, 95, 100, 120, None])
        self.assertIn("SUDAH", hasil)
        self.assertIn("95 menit", hasil)
        self.assertIn("bab 3", hasil)

    def test_tamat_terlalu_pendek_atau_kurang_orang(self):
        self.assertIn("BELUM", self.tamat([60, 70, 80, 100, 120]))
        self.assertIn("BELUM", self.tamat([95, 95, 95, 95]))


if __name__ == "__main__":
    unittest.main()
