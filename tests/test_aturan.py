"""Aturan yang tidak boleh hilang diam-diam: batas belanja, isi terlarang, rating, dan referensi horor.

python -m unittest tests.test_aturan
"""
import pathlib
import re
import unittest

AKAR = pathlib.Path(__file__).resolve().parent.parent


def baca(f):
    return (AKAR / f).read_text(encoding="utf-8")


# Setiap butir batas belanja dari plugin asal, termasuk yang dulu tertulis di luar bagian "Batas".
BATAS_BELANJA = {
    "item acak berbayar": r"Tidak ada item acak berbayar",
    "item acak lewat mata uang Robux": r"mata uang yang bisa dibeli dengan Robux",
    "hadiah acak tidak bisa diperkuat Robux": r"tidak bisa dibeli atau diperkuat dengan Robux, termasuk peluang tambahan, tiket, dan putaran",
    "judi": r"Tidak ada judi, juga bukan sebagai hiasan",
    "hitung mundur, stok, diskon palsu": r"hitung mundur palsu, stok palsu, diskon palsu",
    "teks mendesak": r"LAST CHANCE",
    "barang musiman jujur": r"tanggalnya benar, tidak mulai lagi dari awal, dan disebutkan apakah akan kembali",
    "kesulitan dan waktu tunggu berbayar": r"kesulitan atau waktu tunggu yang sengaja dibuat supaya pemain membayar",
    "hilang karena absen": r"kemajuan, streak, atau barang yang hilang karena absen",
    "rasa bersalah": r"merasa bersalah saat berhenti",
    "tekanan sosial": r"tekanan sosial kepada pemain yang tidak membeli",
    "popup beli": r"Tidak ada popup beli saat baru masuk, saat mati atau gagal, atau di dalam cerita",
    "tombol beli tersentuh": r"mudah tersentuh tanpa sengaja",
    "isi dan harga terlihat": r"Isi dan harganya persis terlihat sebelum membeli, dengan harga tetap",
    "teks tombol": r'"View Item", "See Price", "Open Shop"\. Bukan "GET IT NOW" atau "BUY BEFORE IT\'S GONE"',
    "titik berhenti dan simpan otomatis": r"titik berhenti yang jelas, dan kemajuan tersimpan otomatis",
    "tanpa tukar-menukar dan iklan": r"tanpa tukar-menukar barang antarpemain dan tanpa iklan",
    "syarat iklan": r"2\.000 pengunjung bulanan dan pemeriksaan `PolicyService`, dan diusulkan dulu ke owner",
    "baca ulang pedoman": r"Baca ulang pedoman monetisasi Roblox terbaru sebelum rilis",
    "tujuan tanpa chat": r"Semua tujuan bisa diselesaikan tanpa chat",
    "teks pemain disaring": r"saring di server dan batasi satu kiriman per pemain per menit",
    "data pribadi": r"Tidak pernah menanyakan nama asli, umur, sekolah, lokasi, foto, atau kontak",
    "tempat di luar Roblox": r"Tidak pernah mengarahkan pemain ke Discord",
    "berlaku saat owner meminta": r"tetap berlaku saat owner sendiri memintanya",
    "versi terlarang tidak dirancang": r"tidak dirancang, tidak diberi harga atau peluang, dan tidak ditawarkan sebagai pilihan kedua",
}
TIDAK_DIJUAL = ["hidup lagi", "jalan keluar dari kejaran", "petunjuk", "barang bertahan hidup", "bab", "mode yang lebih mudah"]
ISI_TERLARANG = ["Penyiksaan", "Darah dan luka ekstrem", "Tragedi", "Bunuh diri", "narkoba", "tembakau", "konten seksual",
                 "Gangguan mental", "disabilitas", "wajah cacat", "Meniru game"]
REFERENSI = ["cerita-dan-bab", "ritme-takut", "monster", "kejar-dan-mati", "teka-teki-dan-bertahan",
             "sendiri-dan-bersama", "suara-cahaya-kamera", "nyaman", "uji-seram", "bukti"]


class BatasDanRating(unittest.TestCase):
    teks = baca("skills/batas-dan-rating/SKILL.md")

    def test_setiap_batas_belanja_masih_ada(self):
        for nama, pola in BATAS_BELANJA.items():
            with self.subTest(nama):
                self.assertRegex(self.teks, pola)

    def test_batas_belanja_sama_di_kedua_rating(self):
        self.assertIn("Sama untuk game 16+ dan 18+.", self.teks)

    def test_yang_tidak_pernah_dijual(self):
        baris = re.search(r"\*\*Tidak pernah dijual:\*\*.*", self.teks)[0]
        for barang in TIDAK_DIJUAL:
            with self.subTest(barang):
                self.assertIn(barang, baris)

    def test_isi_terlarang_di_semua_rating(self):
        bagian = self.teks.split("## Isi yang selalu dilarang")[1].split("\n## ")[0]
        self.assertIn("Berlaku di semua rating", bagian)
        for isi in ISI_TERLARANG:
            with self.subTest(isi):
                self.assertIn(isi, bagian)

    def test_tidak_pernah_dibuka_ke_bawah_16(self):
        self.assertIn("Tidak pernah dibuka ke umur di bawah 16", self.teks)


class TimAgent(unittest.TestCase):
    AGEN = {p.stem: baca(f"agents/{p.name}") for p in (AKAR / "agents").glob("*.md")}

    def test_ketiga_agent_ada_dan_tidak_memanggil_agent_lain(self):
        self.assertEqual(set(self.AGEN), {"roblox-pembuat", "roblox-peninjau", "roblox-qa"})
        tim, izin = baca("skills/game-director/references/tim-agent.md"), baca("templat/isi/.claude/settings.json.templat")
        for nama, teks in self.AGEN.items():
            with self.subTest(nama):
                self.assertRegex(teks, r"(?m)^disallowedTools: Agent, ")
                self.assertIn("roblox-autopilot-horor:batas-dan-rating", teks.split("---")[1])
                self.assertIn("memuat `game-director`", teks)  # subagent ikut membaca CLAUDE.md game
                self.assertIn(f"`roblox-autopilot-horor:{nama}`", tim)
                self.assertIn(f'"Agent(roblox-autopilot-horor:{nama})"', izin)

    def test_pemeriksa_tidak_bisa_mengubah_dan_laporannya_terbaca_dashboard(self):
        for nama in ("roblox-peninjau", "roblox-qa"):
            with self.subTest(nama):
                self.assertRegex(self.AGEN[nama], r"(?m)^disallowedTools: .*\bEdit, Write\b.*multi_edit.*save_place")
                self.assertRegex(self.AGEN[nama], r"(?m)^Hasil: LULUS \| TIDAK LULUS")
                self.assertIn("- [Berat|Sedang|Ringan]", self.AGEN[nama])

    def test_pembuat_tidak_mengunggah_atau_commit(self):
        # Unggahan permanen dan commit hanya milik director, setelah hasilnya diperiksa.
        pembuat = self.AGEN["roblox-pembuat"]
        self.assertRegex(pembuat, r"(?m)^disallowedTools: .*open_cloud_invoke.*upload_image")
        self.assertIn("Git hanya untuk membaca", pembuat)
        self.assertIn("**Mengunggah ke Roblox**", baca("skills/game-director/references/tim-agent.md"))

    def test_berlaku_di_semua_perintah(self):
        tim = baca("skills/game-director/references/tim-agent.md")
        for perintah in ("ide", "buat", "revisi", "rombak", "update", "rilis", "uji", "status", "cek", "dashboard"):
            self.assertIn(f"`{perintah}`", tim, perintah)
        self.assertIn("references/tim-agent.md", baca("skills/game-director/SKILL.md"))
        self.assertNotIn("mengerjakan semuanya sendiri", baca("skills/game-director/SKILL.md"))
        self.assertIn("**Subagent** tidak memuat skill itu", baca("templat/isi/CLAUDE.md.templat"))


class SkillHoror(unittest.TestCase):
    def test_semua_referensi_ada_dan_disebut(self):
        indeks = baca("skills/horor/SKILL.md")
        for nama in REFERENSI:
            with self.subTest(nama):
                self.assertTrue((AKAR / f"skills/horor/references/{nama}.md").is_file())
                self.assertIn(f"references/{nama}.md", indeks)

    def test_agent_tidak_meluluskan_sendiri(self):
        teks = baca("skills/horor/references/uji-seram.md")
        self.assertIn("Menyatakan game ini seram", teks)
        self.assertIn("mengarang penguji", teks)

    def test_skill_yang_digabung_sudah_hilang(self):
        for lama in ("roblox-kids-audience", "pengalaman-immersive", "teman-dan-dunia"):
            self.assertFalse((AKAR / "skills" / lama).exists(), lama)


if __name__ == "__main__":
    unittest.main()
