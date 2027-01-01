import copy
import json
import math
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

HERE = Path(__file__).resolve().parents[1] / "suara"
sys.path.insert(0, str(HERE))
import sinema as v
sys.path.pop(0)


class Production(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name).resolve()
        ctx = patch.object(v.engine, "AKAR", self.root)
        ctx.start()
        self.addCleanup(ctx.stop)
        self.script = v.read(HERE / "example.json")
        self.actor = self.script["cast"]["Mira"]
        self.actor.update(commercial=True, rights="test only", seeds=[7])
        self.line = self.script["lines"]["Door01"]

    def jobs(self):
        return list(v.jobs(self.root, self.script))

    def test_approval_and_paths(self):
        self.actor["commercial"] = False
        with self.assertRaises(ValueError):
            self.jobs()
        with self.assertRaises(ValueError):
            v.local(self.root, "../game")
        with self.assertRaises(ValueError):
            json.loads('{"id":1,"id":2}', object_pairs_hook=v.unique)
        with self.assertRaises(v.engine.Salah):
            v.engine.panggil("ucapan", dict(teks="hi", bahasa="en", keluaran="new.wav", contoh="a.wav"))
        with self.assertRaises(v.engine.Salah):
            v.engine.ukur([], 8000)

    def test_stable_key(self):
        old = self.jobs()
        self.line["id-ID"]["text"] = "Jangan!"
        new = self.jobs()
        self.assertNotEqual(v.digest(old[0]), v.digest(new[0]))
        self.assertEqual(old[1], new[1])
        self.actor["seeds"].append(21)
        self.assertEqual(self.jobs()[0], new[0])
        del self.line["en-US"]["pace"]
        with self.assertRaises(ValueError):
            self.jobs()

    def test_recording_export_gate_and_resume(self):
        self.actor["model"] = "recording"
        self.line["effect"] = "radio"
        for lang in v.LANG:
            self.line[lang]["files"] = ["in.wav"]
        signal = [0]*12000 + [7000*math.sin(i/25) for i in range(18000)] + [0]*16000
        v.engine.tulis(self.root / "in.wav", signal, 48000)
        reviews = {}
        evidence = self.root / "docs/studio/bukti/play.md"
        evidence.parent.mkdir(parents=True)
        evidence.write_text("fixture")
        for job in self.jobs():
            with patch.object(v.engine, "transkrip", return_value=job["text"]):
                item = v.take(self.root, job, True)
            self.assertEqual(item["issues"], [])
            self.assertEqual(v.take(self.root, job, True), item)
            vote = dict.fromkeys(v.SCORES, 5)
            vote.update(native=job["locale"], blind=True)
            reviews[v.digest(job)] = dict(sha256=item["sha256"], approved=True, asset="99", testedAsset="99",
                                          playback="docs/studio/bukti/play.md", listeners={"a":vote,"b":vote.copy()})
        lines = v.export(self.root, self.script, reviews, True)
        self.assertIn("rbxassetid://99", v.module(lines))
        self.assertEqual(lines["Door01"]["subtitles"]["Indonesian"], self.line["id-ID"]["text"])
        for field, value in (("natural",3), ("native","other"), ("blind",False), ("clean",1)):
            bad = copy.deepcopy(reviews)
            bad[v.digest(job)]["listeners"]["b"][field] = value
            with self.assertRaises(ValueError):
                v.export(self.root, self.script, bad, True)
        evidence.unlink()
        with self.assertRaises(ValueError):
            v.export(self.root, self.script, reviews, True)
        next(self.root.rglob("line.wav")).write_bytes(b"changed")
        with self.assertRaises(ValueError):
            v.export(self.root, self.script, reviews, False)

    def test_pause_before_generation(self):
        with patch.object(v, "headroom", return_value=False), patch("builtins.print"), patch.dict(v.PROVIDERS, VoxCPM2=None):
            self.assertEqual(v.batch(self.root, self.script, True, 2, brief=True), 1)
            self.assertFalse(list(self.root.rglob("line.wav")))

    def test_retry_and_cache(self):
        def fake(job, path):
            v.engine.tulis(path, [0]*16000+[5000*math.sin(i/23) for i in range(16000)]+[0]*16000, 48000)
            return {"terdengar": "unexpected" if job["seed"] == 7 else job["text"]}
        self.line["effect"] = "dry"
        self.actor["seeds"] = [7, 21]
        with patch.dict(v.PROVIDERS, VoxCPM2=fake), patch("builtins.print"):
            self.assertEqual(v.batch(self.root, self.script, True, 1), 1)
            self.assertEqual(v.batch(self.root, self.script, True, 3), 0)
            self.assertEqual(v.batch(self.root, self.script, False, 0), 0)
            self.assertEqual(len(list(self.root.rglob("take.json"))), 4)
            v.blind_pack(self.root, self.script)
            pack = next(self.root.rglob("key.json")).parent
            self.assertEqual(len(v.read(pack / "key.json")), 2)
            self.assertEqual(len(list((pack / "listen").rglob("*.wav"))), 2)
