"""Tes alat suara, dengan mesin tiruan. Tidak memakai kartu grafis atau internet. python -m unittest tests.test_suara"""
import importlib.util
import json
import math
import os
import pathlib
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

AKAR = pathlib.Path(__file__).resolve().parent.parent
SKRIP = AKAR / "suara/suara.py"
spec = importlib.util.spec_from_file_location("suara", SKRIP)
suara = importlib.util.module_from_spec(spec)
spec.loader.exec_module(suara)
R = 48000


def nada(hz, detik, keras=8000):
    return [keras * math.sin(2 * math.pi * hz * i / R) for i in range(int(R * detik))]


def sunyi(detik, desis=20):
    return [desis * (-1) ** i for i in range(int(R * detik))]


@unittest.skipUnless(os.name == "nt", "hanya Windows")
class Suara(unittest.TestCase):
    def setUp(self):
        d = tempfile.TemporaryDirectory()
        self.addCleanup(d.cleanup)
        self.game = pathlib.Path(d.name).resolve() / "game"
        self.data = self.game.parent / "data"
        self.game.mkdir()
        self.data.mkdir()
        self.perintah, self.terdengar, self.hz = [], "aku dengar dia lagi", 130
        for nama, nilai in (("AKAR", self.game), ("DATA", self.data), ("jalankan", self.mesin), ("kurang", list)):
            p = mock.patch.object(suara, nama, nilai)
            p.start()
            self.addCleanup(p.stop)

    def mesin(self, jenis, tambahan, batas):
        self.perintah.append((jenis, [str(x) for x in tambahan]))
        if jenis == "dengar":
            return f"x=1\ntext_output={self.terdengar}\n"
        suara.tulis(tambahan[tambahan.index("--out") + 1], sunyi(.6) + nada(self.hz, 1) + sunyi(.5) + nada(self.hz, 1) + sunyi(.9), R)
        return ""

    def ucap(self, **a):
        return suara.ucapan(**{"teks": "Aku... a-aku denger dia lagi...", "bahasa": "id", "keluaran": "art/a.wav", "tokoh": "a man in his thirties", **a})

    def tolak(self, kata, **a):
        with self.assertRaises(suara.Salah) as e:
            self.ucap(**a)
        self.assertIn(kata, str(e.exception))
        self.assertEqual(self.perintah, [])

    def test_selalu_lemas_dan_tidak_pernah_ceria(self):
        self.ucap()
        arahan = self.perintah[0][1][1]
        self.assertIn("utterly exhausted and weak, trembling with fear", arahan)
        self.assertIn("Jakarta Indonesian accent", arahan)
        for kata in ("a cheerful man", "a happy girl", "ibu yang ceria", "excited boy", "laughing man"):
            self.perintah.clear()
            self.tolak("tidak dipakai di game horor", tokoh=kata, keluaran="art/b.wav")
        self.tolak("tidak dipakai di game horor", rasa="upbeat", keluaran="art/b.wav")
        self.tolak("berbisik", rasa="whispering", keluaran="art/b.wav")

    def test_contoh_menjaga_orangnya_dan_lebih_lemas(self):
        self.ucap()
        self.perintah.clear()
        h = self.ucap(tokoh="", contoh="art/a.wav", bahasa="en", keluaran="art/b.wav")["jadi"][0]
        jenis, isi = self.perintah[0]
        self.assertEqual(jenis, "tiru")
        self.assertEqual(pathlib.Path(isi[isi.index("--voice-ref") + 1]), self.game / "art/a.wav")
        self.assertIn("barely able to speak", isi[1])
        self.assertNotIn("nadanya jauh", str(h.get("periksa")))
        self.hz = 210
        h = self.ucap(tokoh="", contoh="art/a.wav", keluaran="art/c.wav")["jadi"][0]
        self.assertIn("nadanya jauh dari contoh", str(h["periksa"]))

    def test_hanya_wav_baru_di_folder_game(self):
        self.tolak("di dalam folder game", keluaran="../a.wav")
        self.tolak("di dalam folder game", keluaran=str(self.data / "a.wav"))
        self.tolak("di dalam folder game", keluaran="src/Main.luau")
        self.tolak("tidak ada", tokoh="", contoh="tidak-ada.wav")
        (self.game / "art").mkdir()
        (self.game / "art/a.wav").write_bytes(b"punya owner")
        self.tolak("tidak menimpa")
        (self.game / "art/b-2.wav").write_bytes(b"punya owner")
        self.tolak("tidak menimpa", keluaran="art/b.wav", jumlah=3)
        self.assertEqual((self.game / "art/a.wav").read_bytes(), b"punya owner")

    def test_isian_yang_salah(self):
        self.tolak("salah satu", contoh="art/a.wav")
        self.tolak("salah satu", tokoh="")
        self.tolak("bahasa", bahasa="ms")
        self.tolak("dibagi dua", teks="a " * 200)
        self.tolak("jumlah", jumlah=9)

    def test_kata_salah_dan_kata_baku_diberitahukan(self):
        h = self.ucap()
        self.assertGreater(h["jadi"][0]["cocok"], .85)
        self.assertNotIn("saran", h)
        self.terdengar = "selamat pagi semuanya"
        self.assertIn("ada kata yang mungkin salah", str(self.ucap(keluaran="art/b.wav")["jadi"][0]["periksa"]))
        self.assertIn("dengar, matikan", self.ucap(teks="Aku dengar... jangan matikan, bukan aku, aku makan", keluaran="art/c.wav")["saran"])

    def test_gagal_satu_tidak_membuang_yang_jadi(self):
        asli, kali = self.mesin, []

        def rusak(jenis, tambahan, batas):
            kali.append(jenis)
            if "seed=21" in tambahan:
                raise suara.Salah("dihentikan: memori")
            return asli(jenis, tambahan, batas)
        with mock.patch.object(suara, "jalankan", rusak), mock.patch.object(suara.time, "sleep"):
            h = self.ucap(jumlah=3)["jadi"]
        self.assertEqual([x.get("berkas") for x in h], ["art/a-1.wav", None, "art/a-3.wav"])
        self.assertIn("memori", h[1]["gagal"])
        catatan = [json.loads(b) for b in (self.game / "art/SUMBER.jsonl").read_text(encoding="utf-8").splitlines()]
        self.assertEqual([c["berkas"] for c in catatan], ["a-1.wav", "a-3.wav"])
        self.assertEqual({c["lisensi"] for c in catatan}, {"Apache-2.0"})
        self.assertNotIn(str(self.game), str(catatan))
        self.assertEqual(list(self.data.iterdir()), [])

    def test_membaca_24_bit(self):
        asli = [0, 1, -1, 1000, -1000, 32767, -32768]
        f = self.game / "a.wav"
        with suara.wave.open(str(f), "wb") as w:
            w.setnchannels(2)
            w.setsampwidth(3)
            w.setframerate(R)
            w.writeframes(b"".join((x * 256).to_bytes(3, "little", signed=True) + b"\x01\x02\x03" for x in asli))
        self.assertEqual((list(suara.baca(f)[0]), suara.baca(f)[1]), (asli, R))

    def test_terlalu_cepat_tidak_lemas(self):
        self.assertNotIn("terlalu cepat", str(self.ucap()))
        self.assertIn("terlalu cepat", str(self.ucap(teks="Aku denger dia lagi di atas loteng rumah nenek tadi malem", keluaran="art/b.wav")))

    def test_efek(self):
        h = suara.efek("An old wooden door creaks on rusted hinges", "art/pintu.wav", detik=4)["jadi"][0]
        self.assertIn("duration_sec=4", self.perintah[0][1])
        self.assertLess(h["detik"], 4)
        with self.assertRaises(suara.Salah):
            suara.efek("An old wooden door creaks", "art/lama.wav", detik=99)

    def test_rapi(self):
        a = suara.rapikan(sunyi(1) + nada(200, 1, 3000) + sunyi(.5) + nada(200, 1, 3000) + sunyi(2), R, True)
        u = suara.ukur(a, R)
        self.assertAlmostEqual(u["detik"], 2.88, delta=.1)
        self.assertAlmostEqual(u["nada_Hz"], 200, delta=4)
        self.assertLessEqual(u["puncak_dB"], -1)
        self.assertGreater(u["jarak_ke_desis_dB"], 45)
        self.assertAlmostEqual(suara.persen(suara.keras(a, 480), .9), -18, delta=1)
        with self.assertRaises(suara.Salah):
            suara.rapikan(sunyi(2, 1), R, True)

    def test_mcp(self):
        pesan = [{"id": 1, "method": "initialize", "params": {"protocolVersion": "2025-06-18"}}, {"method": "notifications/initialized"}, {"id": 2, "method": "tools/list"},
                 {"id": 3, "method": "tools/call", "params": {"name": "cek", "arguments": {}}}, {"id": 4, "method": "tools/call", "params": {"name": "ucapan", "arguments": {"salah": 1}}},
                 {"id": 5, "method": "tools/call", "params": {"name": "efek", "arguments": {"teks": "An old door creaks", "keluaran": "a.wav"}}}, {"id": 6, "method": "aneh"}]
        for lingkungan in ({"USERPROFILE": str(self.game.parent)},):
            p = subprocess.Popen([sys.executable, str(SKRIP), "mcp"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, cwd=self.game,
                                 env={**os.environ, **lingkungan, "CLAUDE_PROJECT_DIR": str(self.game)})
            for m in pesan:
                p.stdin.write(json.dumps({"jsonrpc": "2.0", **m}).encode() + b"\n")
            p.stdin.flush()
            balas = {b["id"]: b for b in (json.loads(p.stdout.readline()) for _ in range(6))}
            p.stdin.close()
            self.assertEqual(p.wait(20), 0)
            p.stdout.close()
        self.assertEqual({t["name"] for t in balas[2]["result"]["tools"]}, set(suara.ALAT))
        self.assertFalse(json.loads(balas[3]["result"]["content"][0]["text"])["siap"])
        self.assertTrue(balas[4]["result"]["isError"])
        self.assertIn("Setelah owner setuju", balas[5]["result"]["content"][0]["text"])
        self.assertIn("error", balas[6])

    def test_terdaftar_dan_terkunci(self):
        server = json.loads((AKAR / ".claude-plugin/plugin.json").read_text(encoding="utf-8"))["mcpServers"]["suara"]
        self.assertEqual(server["args"], ["${CLAUDE_PLUGIN_ROOT}/suara/suara.py", "mcp"])
        for _, besar, sidik, url in [suara.MESIN, *suara.MODEL.values()]:
            self.assertRegex(sidik, r"^[0-9a-f]{64}$")
            self.assertNotRegex(url, r"/(main|latest|HEAD)/")
        self.assertIn("mcp__plugin_roblox-autopilot-horor_suara", json.loads((AKAR / "templat/isi/.claude/settings.json.templat").read_text(encoding="utf-8"))["permissions"]["allow"])


if __name__ == "__main__":
    unittest.main()
