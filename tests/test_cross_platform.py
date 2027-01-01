"""Local Git + hook/CLI integration. Events are fixtures, never model turns."""
import concurrent.futures
import contextlib
import json
import os
from pathlib import Path
import shutil
import sqlite3
import subprocess
import sys
import tempfile
import tomllib
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]


class Hosts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        # Dashboard tests load this module with their own isolated home.
        if "baca" not in sys.modules:
            cls.addClassCleanup(sys.modules.pop, "baca", None)

    def setUp(self):
        global usage, handoff, studio, sambungkan
        old = sys.path.copy()
        try:
            sys.path[:0] = [str(ROOT), str(ROOT / "kit")]
            import studio, sambungkan
            from studio import usage, handoff
        finally:
            sys.path[:] = old
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.home = Path(temp.name).resolve()
        self.game = self.home / "game"
        self.docs = self.game / "docs/studio"
        self.docs.mkdir(parents=True)
        env = patch.dict(os.environ, HOME=str(self.home), USERPROFILE=str(self.home),
                         CLAUDE_PROJECT_DIR=str(self.game),
                         GIT_AUTHOR_NAME="test", GIT_AUTHOR_EMAIL="test@example.org",
                         GIT_COMMITTER_NAME="test", GIT_COMMITTER_EMAIL="test@example.org")
        env.start()
        self.addCleanup(env.stop)
        self.assertIn(self.home, usage.database(self.game).parents)
        self.status = self.docs / "STATUS.md"
        self.status.write_text("- Tahap: 2 Contoh jadi\n- Persetujuan 2: owner 01/01\n- DEV: 11, 22. LIVE: 33, 44\n")
        (self.docs / "BACKLOG.md").write_text("""## Sedang dikerjakan
- [ ] T01: Talk
  - Profil: dialogue
  - Tahap: 2 Contoh jadi
  - Akses: src/client
  - Pemilik: roblox-pembuat
  - Pemeriksa: roblox-qa
  - Selesai jika: sound
## Menunggu
- [ ] T02: Next
  - Setelah: T01
  - Tahap: 2 Contoh jadi
  - Akses: src/server
  - Pemilik: roblox-pembuat
  - Pemeriksa: roblox-qa
  - Selesai jika: test
""")
        (self.game / ".gitignore").write_text("*.wav\n")
        for args in (["init", "-q"], ["add","."], ["commit","-qm","fixture"]):
            subprocess.run(["git", *args], cwd=self.game, capture_output=True, check=True)

    def run_cli(self, *args, fail=False):
        r = subprocess.run([sys.executable, ROOT / "studio.py", *args], cwd=self.game, capture_output=True, text=True)
        self.assertEqual(bool(r.returncode), fail, r.stderr)
        if not fail:
            return json.loads(r.stdout)

    def writer(self, role, session):
        r = subprocess.run([sys.executable, ROOT / "hooks/writer.py", role],
                           input=json.dumps(dict(cwd=str(self.game), session_id=session)),
                           text=True, check=True, capture_output=True)
        return json.loads(r.stdout)["hookSpecificOutput"]["permissionDecision"] if r.stdout else "pass"

    def test_handoff_both_directions(self):
        before = self.status.read_bytes()
        self.run_cli("open", "claude")
        self.assertEqual(self.writer("claude", "a"), "pass")
        self.assertEqual(self.writer("codex", "x"), "deny")
        with contextlib.closing(usage.connect(self.game)) as db:
            studio.rencana.claim(self.game, 2, "T01", "roblox-pembuat", db, "claude")
        proof = self.run_cli("inspect")["confirmation"]
        wav = self.game / "art-source/suara/takes/abc/ready/line.wav"
        wav.parent.mkdir(parents=True)
        wav.write_bytes(b"fixture")
        self.run_cli("transfer", "codex", "--stopped", proof, fail=True)
        self.run_cli("transfer", "codex", "--stopped", self.run_cli("inspect")["confirmation"])
        self.assertEqual(self.writer("claude", "a"), "deny")
        self.assertEqual(self.writer("codex", "b"), "pass")
        self.run_cli("claim", "2", "T01", "roblox-pembuat", fail=True)
        result = self.run_cli("inspect")
        self.assertEqual(result["plan"]["actions"]["T01"]["step"], "claimed")
        self.assertIn("T02", [r["nomor"] for r in studio.rencana.Proyek(
            dict(id="x", nama="x", folder=self.game)).tugas()])
        self.assertEqual(result["plan"]["deferred"], 1)
        self.assertTrue(result["matches"])
        report = self.docs / "bukti/T01/laporan.md"
        report.parent.mkdir(parents=True)
        report.write_text("Dibuat: line\nBerkas: src\nDicoba: play\nBelum diuji: phone")
        self.assertEqual(self.run_cli("claim", "2", "T01", "roblox-qa")["step"], "review")
        review = report.parent / "qa-1.md"
        review.write_text("Hasil: BELUM BISA DINILAI")
        saved = self.run_cli("checkpoint", "codex")
        self.assertTrue(saved["dirty"])
        token = self.run_cli("inspect")["confirmation"]
        self.run_cli("transfer", "claude", "--stopped", token)
        self.run_cli("transfer", "codex", "--stopped", token, fail=True)
        self.assertEqual(self.writer("claude", "c"), "pass")
        self.assertEqual(self.run_cli("inspect")["plan"]["actions"]["T01"]["step"], "reconcile")
        self.assertEqual(self.status.read_bytes(), before)
        self.assertEqual(wav.read_bytes(), b"fixture")
        self.assertIn("BELUM", review.read_text())

    def test_managed_stage_and_owner_checks(self):
        handoff.change(self.game, "codex")
        handoff.bind(self.game, "codex", "session")
        (self.docs / "EFISIENSI.json").write_text('{"codex":{"monthly_tokens":500}}')
        game = studio.rencana.Proyek(dict(id="x", nama="x", folder=self.game))
        self.assertEqual(game.pemakaian()["monthly_tokens"], 500)
        with contextlib.closing(usage.connect(self.game)) as db:
            for content, reason in [("- Tahap: 1 Prototipe", "Stage"),
                                    ("- Tahap: 3 Alpha\n- Persetujuan 2: belum", "approval"),
                                    ("- Tahap: 3 Alpha\n- Persetujuan 2: owner\n- Uji seram: belum lulus", "horror")]:
                self.status.write_text(content)
                with self.assertRaisesRegex(ValueError, reason):
                    studio.rencana.claim(self.game, 3, "T01", "roblox-pembuat", db, "codex")

    def test_same_host_race_and_drift(self):
        handoff.change(self.game, "codex")
        self.status.write_text("drift")
        self.assertEqual(self.writer("codex","one"), "deny")
        handoff.change(self.game, "codex", handoff.inspect(self.game)["confirmation"])
        with concurrent.futures.ThreadPoolExecutor(2) as pool:
            self.assertCountEqual(pool.map(lambda s:self.writer("codex",s),["one","two"]), ["deny","pass"])
        with self.assertRaises(ValueError):
            handoff.change(self.game, "claude")
        with self.assertRaises(ValueError):
            handoff.change(self.home, "claude")
        self.status.rename(self.docs / "in-progress.md")
        self.assertEqual(self.writer("claude", "other"), "deny")
        (self.docs / "in-progress.md").rename(self.status)
        handoff.change(self.game, None, handoff.inspect(self.game)["confirmation"])
        self.assertEqual(self.writer("codex","one"), "deny")

    def test_adapters(self):
        marketplace = self.home / "market"
        subprocess.run([sys.executable, ROOT / "codex/build.py", marketplace], capture_output=True, check=True)
        package = marketplace / "plugins/roblox-autopilot-horor"
        manifest = json.loads((package / ".codex-plugin/plugin.json").read_text("utf8"))
        original = json.loads((ROOT / ".claude-plugin/plugin.json").read_text("utf8"))
        self.assertEqual(manifest["version"], original["version"])
        self.assertEqual(len(list((package / "skills").glob("*/SKILL.md"))), 10)
        mcp = json.loads((package / manifest["mcpServers"]).read_text("utf8"))
        self.assertEqual(Path(mcp["mcpServers"]["suara"]["args"][0]), ROOT / "suara/suara.py")
        self.assertIn("PreToolUse", json.loads((package / manifest["hooks"]).read_text("utf8"))["hooks"])
        (self.game / "AGENTS.md").write_text("owner")
        studio.attach(self.game)
        self.assertEqual((self.game / "AGENTS.md").read_text(), "owner")
        agents = list((self.game / ".codex/agents").glob("*.toml"))
        self.assertEqual(len(agents), 3)
        for path in agents:
            config = tomllib.loads(path.read_text("utf8"))
            self.assertEqual(config["name"], path.stem)
            self.assertIn("developer_instructions", config)

    def test_capabilities_and_live(self):
        with patch.object(shutil, "which", return_value=None):
            result = studio.doctor(self.game, "codex", False, '[{"name":"suara","enabled":true,"env":"PRIVATE"}]')
        self.assertEqual(result["configured"], ["suara"])
        self.assertEqual(result["detected"], [])
        self.assertEqual(result["live_mcp_verified"], [])
        self.assertNotIn("PRIVATE", str(result))
        self.assertEqual(studio.registered("blender: example\nsecret: ignored\nplugin:roblox-autopilot-horor:suara: python", "claude"), ["blender", "suara"])
        self.assertTrue(sambungkan.target_dev(self.game, 11))
        self.assertFalse(sambungkan.target_dev(self.game, 33))
        self.status.write_text("- DEV: 11, 22. LIVE: 11\n")
        self.assertFalse(sambungkan.target_dev(self.game, 11))
        self.status.write_text("- DEV: 11, 22. LIVE: belum\n")
        self.assertTrue(sambungkan.target_dev(self.game, 11))
        self.status.write_text("- DEV: 11, 22. LIVE: 11, 44\n")
        self.assertFalse(sambungkan.target_dev(self.game, 11))

    def test_ledger_migration_and_codex(self):
        path = usage.database(self.game)
        path.parent.mkdir(parents=True)
        with contextlib.closing(sqlite3.connect(path)) as legacy, legacy:
            legacy.execute("CREATE TABLE calls(id TEXT PRIMARY KEY,month TEXT,billing TEXT,model TEXT,role TEXT,uncached INTEGER,generated INTEGER,hits INTEGER,writes INTEGER)")
            legacy.execute("INSERT INTO calls VALUES('old',?,'subscription','model','director',4,5,6,7)", (usage.month(),))
            legacy.execute("CREATE TABLE offsets (source TEXT PRIMARY KEY, pos INTEGER, anchor TEXT, gaps INTEGER, checked_month TEXT)")
            self.assertEqual(usage.summary(legacy, {})["by_platform"]["claude"], 22)
        events = [json.dumps(e) for e in [{"type":"thread.started","thread_id":"t"},
                  {"type":"item.completed","text":"PRIVATE"},
                  {"type":"turn.completed","usage":{"input_tokens":80,"output_tokens":20,"cached_input_tokens":50}}]]
        with contextlib.closing(usage.connect(self.game)) as db:
            for _ in range(2):
                usage.codex_stream(db, events, "run", "model", "api", usage.month())
            with self.assertRaises(ValueError):
                usage.codex_stream(db, events+["bad"], "other", "model", "api", usage.month())
            stats = usage.summary(db, {"codex":{"idr_per_million":{"model":[1000000,1000000,0,0]}}}, "codex")
            self.assertEqual(stats["by_platform"], {"codex":100, "claude":22})
            self.assertEqual(stats["estimated_api_idr"], 50)
            self.assertIsNone(next(g for g in stats["groups"] if g["platform"] == "codex")["cache_creation_input_tokens"])
            self.assertNotIn(b"PRIVATE", path.read_bytes())
            handoff.change(self.game, "codex")
            (self.docs/"EFISIENSI.json").write_text('{"codex":{"monthly_tokens":100,"reserve_tokens":2}}')
            self.assertEqual(studio.rencana.calculate(self.game, 2, db)["capacity"], 0)
