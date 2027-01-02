"""Offline tests. No Studio, account, production ledger, or voice model."""
import contextlib
import hashlib
import json
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]


class Center(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        global usage, pusat, baca, rencana
        sys.path.insert(0, str(ROOT / "dashboard"))
        if "baca" not in sys.modules:
            cls.addClassCleanup(sys.modules.pop, "baca", None)
        try:
            import baca, pusat, usage, rencana
        finally:
            sys.path.pop(0)

    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        base = Path(directory.name).resolve()
        env = patch.dict(os.environ, USERPROFILE=str(base), HOME=str(base))
        env.start()
        self.addCleanup(env.stop)
        self.game = base / "fixture"
        self.docs = self.game / "docs/studio"
        self.docs.mkdir(parents=True)
        self.p = baca.Proyek(dict(id="fixture", folder=self.game, nama="Fixture"))
        self.assertIn(base, usage.database(self.game).parents)
        self.status = self.docs / "STATUS.md"
        self.status.write_text("# Status\n- Game: Fiction\n- Tahap: B\n\n## Menunggu owner\n\n- Lihat pilihan\n")
        self.backlog = self.docs / "BACKLOG.md"
        self.backlog.write_text("## Menunggu\n\n" + "".join(f"""- [ ] T0{n}: Task Bab 1
  - Tahap: 1 Prototipe
  - Pemilik: roblox-pembuat
  - Pemeriksa: roblox-qa
  - Selesai jika: Bukti
  - Akses: art-source/{n}
""" for n in range(1, 5)))

    def test_auth_and_stale_control(self):
        token = pusat.grant(self.p)
        request = dict(action="pause", target="", revision=0, version="")
        with self.assertRaises(ValueError):
            pusat.act(self.p, request, "incorrect")
        with self.assertRaises(ValueError):
            pusat.act(self.p, dict(request, action="release"), token)
        with patch.object(pusat.time, "time", return_value=10**11):
            with self.assertRaises(ValueError):
                pusat.act(self.p, request, token)
        with self.assertRaises(ValueError):
            pusat.act(self.p, dict(request, revision=False), token)
        pusat.act(self.p, request, token)
        with self.assertRaises(ValueError):
            pusat.act(self.p, dict(request, action="resume"), token)
        self.p.baca_saja = True
        with self.assertRaises(ValueError):
            pusat.act(self.p, dict(request, action="resume", revision=1), token)
        self.assertEqual(pusat.ledger(self.p), {})

    def test_pause_and_priority_feed_real_scheduler(self):
        token = pusat.grant(self.p)
        version = pusat.team(self.p)["version"]
        with contextlib.closing(usage.connect(self.game)) as db:
            def plan():
                return rencana.calculate(self.game, 1, db)
            pusat.act(self.p, dict(action="pause", target="", revision=0, version=""), token)
            with patch.object(pusat.production, "available_mb", return_value=200):
                self.assertEqual(plan()["capacity"], 0)
                self.assertEqual(plan()["baru"], [])
            pusat.act(self.p, dict(action="resume", target="", revision=1, version=""), token)
            pusat.act(self.p, dict(action="priority", target="T04", revision=2, version=version), token)
            self.assertEqual(plan()["baru"][0], "T04")
            self.backlog.write_text(self.backlog.read_text()+"\n")
            with self.assertRaises(ValueError):
                pusat.act(self.p, dict(action="priority", target="T02", revision=3, version=version), token)
            self.assertEqual(len(pusat.ledger(self.p)["log"]), 3)

    def test_creative_decision_is_scoped_to_evidence(self):
        token = pusat.grant(self.p)
        request = dict(action="accept", target="B", revision=0, version=pusat.proposal(self.p)["version"])
        (self.docs / "GDD.md").write_text("Updated")
        with self.assertRaises(ValueError):
            pusat.act(self.p, request, token)
        request["version"] = pusat.proposal(self.p)["version"]
        before = self.status.read_bytes()
        pusat.act(self.p, request, token)
        with self.assertRaises(ValueError):
            pusat.act(self.p, dict(request, revision=1), token)
        self.assertEqual(before, self.status.read_bytes())

    def test_private_voice_metadata_and_content(self):
        folder = self.game / pusat.VOICE
        folder.mkdir(parents=True)
        script = json.loads((ROOT / "suara/example.json").read_text())
        script["cast"]["Mira"]["rights"] = "PRIVATE"
        (folder / "script.json").write_text(json.dumps(script))
        line = script["lines"]["Door01"]
        job = dict(key="Door01", speaker="Mira", text=line["id-ID"]["text"], locale="id-ID", scene=line["scene"])
        code = hashlib.sha256(json.dumps(job, sort_keys=True).encode()).hexdigest()
        take = folder / "takes" / code / "ready"
        take.mkdir(parents=True)
        (take / "line.wav").write_bytes(b"fixture")
        (take / "take.json").write_text(json.dumps(dict(job=job, sha256=hashlib.sha256(b"fixture").hexdigest(),
                                                        metrics={}, issues=["signal"])))
        (folder / "reviews.json").write_text(json.dumps({code:dict(sha256="stale", approved=True, listeners={"PRIVATE":{}})}))
        data = pusat.voice(self.p)
        self.assertNotIn("PRIVATE", str(data))
        self.assertIsNone(data["lines"]["Door01"]["id-ID"]["takes"][0]["approved"])
        self.assertIsNone(pusat.wav(self.p, "../private"))
        self.assertEqual(pusat.verified_audio(self.p, code), take / "line.wav")
        (take / "line.wav").write_bytes(b"changed")
        self.assertIsNone(pusat.verified_audio(self.p, code))
        for name in ("script.json", "reviews.json", f"takes/{code}/ready/take.json"):
            self.assertIsNone(self.p.publik(pusat.VOICE+"/"+name))
            self.assertIsNone(self.p.satu_dokumen(pusat.VOICE+"/"+name))
        line["id-ID"]["text"] = "New adaptation"
        (folder / "script.json").write_text(json.dumps(script))
        self.assertEqual(pusat.voice(self.p)["stale"], 1)

    def test_history_has_only_known_days(self):
        with contextlib.closing(usage.connect(self.game)) as db:
            events = [json.dumps(x) for x in (dict(type="thread.started", thread_id="fixture"),
                      dict(type="turn.completed", usage=dict(input_tokens=10, cached_input_tokens=7, output_tokens=2)))]
            for _ in range(2):
                usage.codex_stream(db, events, "day", "example", "subscription", "2026-12", "2026-12-01")
            usage.codex_stream(db, events, "other", "example", "api", "2026-12")
            with self.assertRaises(ValueError):
                usage.codex_stream(db, events, "day", "example", "subscription", "2026-12", "2026-12-09")
        rows = pusat.resources(self.p)["history"]
        self.assertEqual({r[2] for r in rows}, {"2026-12-01", None})
        self.assertEqual(sum(sum(r[3:]) for r in rows), 24)

    def test_chapters_ignore_template_and_progress_requires_files(self):
        level = self.docs / "LEVEL.md"
        level.write_bytes((ROOT / "templat/isi/docs/studio/LEVEL.md").read_bytes())
        self.assertEqual(pusat.chapters(self.p)["chapters"], [])
        level.write_text("### Bab 1: Pengantar\n| Menit | Tempat | Aksi | Tegang | Uji |\n| --- | --- | --- | --- | --- |\n| 5 | Lab | Lampu | 8 | |\n")
        chapter = pusat.chapters(self.p)["chapters"][0]
        self.assertEqual(chapter["pacing"][0][-2:], ["8",""])
        self.assertEqual(len(chapter["tasks"]), 4)
        self.assertEqual(self.p.progres([dict(nanti=False, kolom="selesai", bukti="missing", berkas=[])])["persen"], 0)
