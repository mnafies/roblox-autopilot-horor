"""Offline hook replays. Never use a real home, Claude account, or place."""
import json
import os
import pathlib
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

ROOT = pathlib.Path(__file__).resolve().parents[1]


class Efficiency(unittest.TestCase):
    def setUp(self):
        global usage, production, dispatch, rencana
        sys.path[:0] = [str(ROOT / "dashboard"), str(ROOT / "hooks")]
        try:
            import usage, production, dispatch, rencana
        finally:
            del sys.path[:2]
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = pathlib.Path(tmp.name).resolve()
        self.game = self.home / "game"
        self.docs = self.game / "docs/studio"
        self.docs.mkdir(parents=True)
        env = {"HOME": str(self.home), "USERPROFILE": str(self.home),
               "CLAUDE_CONFIG_DIR": str(self.home / ".claude"), "CLAUDE_PROJECT_DIR": str(self.game)}
        p = patch.dict(os.environ, env)
        p.start()
        self.addCleanup(p.stop)
        self.assertIn(self.home, usage.database(self.game).parents)
        self.policy = self.docs / "EFISIENSI.json"
        self.main = self.home / ".claude/projects/game/session.jsonl"
        self.main.parent.mkdir(parents=True)
        self.main.touch()
        self.event = dict(hook_event_name="Stop", cwd=str(self.game), session_id="session",
                          transcript_path=str(self.main))
        self.db = usage.connect(self.game)
        self.addCleanup(self.db.close)
        self.active()

    def active(self, profile="export", access="art-source/export"):
        (self.docs / "BACKLOG.md").write_text(f"""## Sedang dikerjakan

- [ ] T01: Work
  - Profil: {profile}
  - Tahap: 1 Prototipe
  - Akses: {access}
  - Pemilik: roblox-pembuat
  - Pemeriksa: roblox-peninjau
  - Selesai jika: evidence
""")

    def row(self, key="msg", out=30):
        return json.dumps(dict(type="assistant", timestamp=usage.month()+"-01T00:00:00Z",
            message=dict(model="test", id=key, content="PRIVATE TEXT", usage=dict(
                input_tokens=100, output_tokens=out, cache_read_input_tokens=200,
                cache_creation_input_tokens=40)))) + "\n"

    def request(self, role="roblox-pembuat"):
        return dict(self.event, hook_event_name="PreToolUse", tool_name="Agent", model="claude-opus",
                    tool_input=dict(subagent_type="roblox-autopilot-horor:"+role,
                                    description="[S1:T01] test", prompt="keep", model="haiku"))

    def run_hook(self, name, data):
        run = subprocess.run([sys.executable, str(ROOT / "hooks" / name)], input=json.dumps(data),
                             text=True, capture_output=True, check=True)
        self.assertEqual(run.stderr, "")
        return json.loads(run.stdout)["hookSpecificOutput"] if run.stdout else None

    def test_real_hook_entrypoints(self):
        registration = self.home / ".roblox-autopilot-horor/proyek.json"
        registration.write_text(json.dumps({"proyek": [{"folder":str(self.game), "id":"test"}]}))
        self.main.write_text(self.row())
        self.policy.write_text('{"billing":"subscription"}')
        self.run_hook("catat.py", self.event)
        side = self.main.parent / "session/subagents/agent-a.jsonl"
        side.parent.mkdir(parents=True)
        side.write_text(self.row("side"))
        self.run_hook("catat.py", dict(self.event, hook_event_name="SubagentStop",
                      agent_transcript_path=str(side), agent_type="roblox-qa", agent_id="a"))
        totals = usage.summary(self.db, {})
        self.assertEqual(totals["observed_tokens"], 740)
        self.assertEqual({g["role"] for g in totals["groups"]}, {"director","roblox-qa"})
        self.assertIsNone(totals["estimated_api_idr"])
        self.assertNotIn(b"PRIVATE TEXT", usage.database(self.game).read_bytes())
        self.assertEqual(self.run_hook("dispatch.py", self.request())["updatedInput"]["model"], "sonnet")
        self.assertEqual(self.run_hook("dispatch.py", self.request())["permissionDecision"], "deny")

    def test_offsets_dedupe_truncation_and_api(self):
        self.assertIsNone(usage.summary(self.db, {})["observed_tokens"])
        self.main.write_text(self.row(out=1) + self.row() + self.row("two")[:20])
        usage.ingest(self.db, self.event, "api")
        usage.ingest(self.db, self.event, "api")
        self.assertEqual(usage.summary(self.db, {})["observed_tokens"], 370)
        with self.main.open("a") as f:
            f.write(self.row("two")[20:])
        usage.ingest(self.db, self.event, "api")
        self.main.write_text(self.row())
        usage.ingest(self.db, self.event, "api")
        self.assertIsNone(usage.summary(self.db, {})["estimated_api_idr"])
        totals = usage.summary(self.db, {"idr_per_million":{"test":[1000000,2000000,100000,3000000]}})
        self.assertEqual(totals["observed_tokens"], 740)
        self.assertEqual(totals["groups"][0]["requests"], 2)
        self.assertEqual(totals["estimated_api_idr"], 600)
        self.assertIsNone(totals["reported_spend_idr"])
        with self.assertRaises(ValueError):
            usage.ingest(self.db, dict(self.event, transcript_path=str(self.game / "session.jsonl")), "api")

    def test_budget_and_low_ram(self):
        tokens = dict(monthly_tokens=500, reserve_tokens=100)
        self.policy.write_text(json.dumps(tokens))
        self.assertEqual(dispatch.dispatch(self.request())["permissionDecision"], "deny")
        self.main.write_text(self.row())
        usage.ingest(self.db, self.event, "subscription")
        totals = usage.summary(self.db, {})
        self.assertEqual(production.capacity(tokens, totals, 4096)[0], 1)
        self.assertEqual(production.capacity({}, totals, 512)[0], 1)
        self.assertEqual(production.capacity(dict(tokens, reserve_tokens=140), totals, None)[0], 0)
        cost = dict(monthly_idr=300000, reserve_idr=10000, spent_month=usage.month(), spent_idr=295000)
        self.assertEqual(production.capacity(cost, usage.summary(self.db, cost), None)[0], 0)
        self.assertEqual(production.capacity(cost, totals, None)[0], 0)
        self.main.write_text("bad record\n")
        usage.ingest(self.db, self.event, "subscription")
        self.assertEqual(production.capacity(tokens, usage.summary(self.db, {}), None)[0], 0)

    def test_recovery_and_independence(self):
        self.active("dialogue", "src/client")
        answer = dispatch.dispatch(self.request())
        self.assertNotIn("model", answer["updatedInput"])
        self.assertEqual(answer["updatedInput"]["prompt"], "keep")
        self.assertNotIn("permissionDecision", answer)
        self.assertEqual(dispatch.dispatch(self.request())["permissionDecision"], "deny")
        subprocess.run([sys.executable, ROOT / "dashboard/rencana.py", self.game, "--recover", "T01"],
                       check=True, capture_output=True)
        self.assertIn("updatedInput", dispatch.dispatch(self.request()))
        evidence = self.docs / "bukti/T01"
        evidence.mkdir(parents=True)
        report = evidence / "laporan.md"
        report.write_text("Dibuat: partial")
        self.assertEqual(dispatch.dispatch(self.request("roblox-qa"))["permissionDecision"], "deny")
        report.write_text("Dibuat: x\nBerkas: y\nDicoba: z\nBelum diuji: playback")
        for actor in ("roblox-pembuat", "roblox-peninjau"):
            self.assertEqual(dispatch.dispatch(self.request(actor))["permissionDecision"], "deny")
        self.assertNotIn("model", dispatch.dispatch(self.request("roblox-qa"))["updatedInput"])
        (evidence / "qa-1.md").write_text("Hasil: TIDAK LULUS\n")
        self.assertEqual(dispatch.dispatch(self.request("roblox-qa"))["permissionDecision"], "deny")
        report.write_text(report.read_text() + "\n## Perbaikan putaran 1\n")
        self.assertIn("updatedInput", dispatch.dispatch(self.request("roblox-qa")))
        (evidence / "qa-2.md").write_text("Hasil: LULUS\n")
        self.assertEqual(dispatch.dispatch(self.request("roblox-qa"))["permissionDecision"], "deny")

    def test_review_before_builder_and_sync_exclusion(self):
        self.active("export", "src/server")
        file = self.docs / "BACKLOG.md"
        base = file.read_text()
        file.write_text(base + base[base.index("- [ ]"):].replace("T01", "T02")
                        .replace("src/server", "art-source/map").replace("Profil: export", "Profil: monster"))
        path = self.docs / "bukti/T02"
        path.mkdir(parents=True)
        (path / "laporan.md").write_text("Dibuat: x\nBerkas: y\nDicoba: z\nBelum diuji: playback")
        # Capacity is checked first. Exercise both reasons independently of host load.
        for mb, reason in ((4096, "Studio: T02"), (1024, "capacity")):
            with self.subTest(free_mb=mb), patch.object(production, "available_mb", return_value=mb):
                plan = rencana.calculate(self.game, 1, self.db)
                self.assertEqual(plan["actions"]["T02"]["agent"], "roblox-qa")
                self.assertEqual(plan["actions"]["T01"]["step"], "paused")
                self.assertEqual(plan["tunda"]["T01"], reason)
        file.write_text(file.read_text().replace("art-source/map", "src/client"))
        with self.assertRaisesRegex(ValueError, "konflik"):
            rencana.calculate(self.game, 1, self.db)

    def test_invalid_config(self):
        for raw in ('{"billing":"paid"}', '{"parallel":0}', '{"monthly_idr":true}', '{"monthy_tokens":10}'):
            self.policy.write_text(raw)
            with self.assertRaises(ValueError):
                usage.policy(self.game)

    def test_context_safety(self):
        for profile, required in {"dialogue":"Bahasa dan narasi","hud":"Modul client",
                                  "save":"Modul server","monster":"Modul horor"}.items():
            text = production.context(profile)
            for title in (required,"Belum diuji", "Keputusan", "Aturan rincinya", "Menguji kit"):
                self.assertIn(title, text)
            self.assertLess(len(text), len(production.context("full")))
        self.assertEqual(production.context("new"), production.KIT.read_text("utf8"))
        event = self.request()
        event["tool_input"]["description"] = "creative ideation"
        self.assertIsNone(dispatch.dispatch(event))
