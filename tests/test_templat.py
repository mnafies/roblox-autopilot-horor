"""python -m unittest tests/test_templat.py"""
import json
import os
import pathlib
import re
import subprocess
import sys
import tempfile
import unittest

AKAR = pathlib.Path(__file__).resolve().parent.parent
SKRIP = AKAR / "templat/siapkan.py"
DOKUMEN = {f"{n}.md" for n in "STATUS BACKLOG CATATAN KEPUTUSAN PLAYTEST BLUEPRINT HARAPAN GDD TDD ART GERAK NARASI LEVEL UIUX AUDIO PEMAIN PRODUKSI MARKETING RILIS".split()}


class Dasar(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        t = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        cls.addClassCleanup(t.cleanup)
        cls.t = pathlib.Path(t.name)
        cls.rumah, cls.game = cls.t / "rumah", cls.t / "game baru"
        cls.rumah.mkdir()
        cls.env = os.environ | {"USERPROFILE": str(cls.rumah), "HOME": str(cls.rumah), "GIT_CONFIG_GLOBAL": os.devnull, "GIT_CONFIG_NOSYSTEM": "1",
                                **{f"GIT_{a}_{b}": v for a in ("AUTHOR", "COMMITTER") for b, v in (("NAME", "t"), ("EMAIL", "t@t.invalid"))}}

    @classmethod
    def jalan(cls, *a):
        return subprocess.run([sys.executable, str(SKRIP), *map(str, a)], env=cls.env, capture_output=True, text=True, encoding="utf-8")

    def git(self, *a):
        return subprocess.run(["git", "-C", str(self.game), *a], env=self.env, capture_output=True, text=True, encoding="utf-8").stdout


class PluginDipasangLokal(Dasar):
    def test_scope_local_tetap_mendapat_daftar_izin(self):
        setelan = self.game / ".claude/settings.local.json"
        setelan.parent.mkdir(parents=True)
        isi = '{"enabledPlugins": {"roblox-autopilot-horor@roblox-autopilot-horor": true}}'
        setelan.write_text(isi, encoding="utf-8")
        r = self.jalan(self.game, "--nama", "Kebun Awan")
        self.assertEqual(r.returncode, 0, r.stderr)
        izin = json.loads((self.game / ".claude/settings.json").read_text(encoding="utf-8"))["permissions"]
        self.assertIn("Edit(/docs/**)", izin["allow"])
        self.assertTrue(izin["ask"] and izin["deny"])
        self.assertEqual(setelan.read_text(encoding="utf-8"), isi)
        self.assertTrue(self.git("check-ignore", ".claude/settings.local.json"))


class ScriptSync(unittest.TestCase):
    """Petunjuk lama menyuruh menyambungkan ReplicatedStorage dua kali. Yang disambungkan harus foldernya."""

    def test_tabelnya_menyebut_folder_dan_sama_di_kedua_tempat(self):
        isi = {}
        for f in ("templat/isi/CLAUDE.md.templat", "skills/game-director/references/persiapan.md"):
            teks = (AKAR / f).read_text(encoding="utf-8")
            isi[f] = re.findall(r"^ *\| `(\w+)` \| `(\w+)` \| `(src/\w+)` \|$", teks, re.M)
        baris = isi["templat/isi/CLAUDE.md.templat"]
        self.assertEqual(baris, isi["skills/game-director/references/persiapan.md"])
        self.assertEqual({(b[0], b[1]) for b in baris}, {("Server", "ServerScriptService"), ("Shared", "ReplicatedStorage"),
                                                         ("Client", "ReplicatedStorage"), ("First", "ReplicatedFirst")})
        self.assertEqual(len({b[2] for b in baris}), 4)
        with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as t:
            game = pathlib.Path(t) / "game"
            for f in ("docs/studio/STATUS.md", "art-source/theme/theme.json"):
                (game / f).parent.mkdir(parents=True, exist_ok=True)
                (game / f).write_bytes((AKAR / "templat/isi" / f).read_bytes())
            subprocess.run([sys.executable, AKAR / "kit/pasang.py", game], check=True, stdout=subprocess.DEVNULL)
            for folder, _, disk in baris:
                self.assertTrue(any((game / disk / folder).rglob("*.luau")), f"{disk}/{folder} kosong")


class FolderBaru(Dasar):
    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        r = cls.jalan(cls.game, "--nama", "Kebun Awan")
        assert r.returncode == 0, r.stderr

    def test_folder_baru_lengkap(self):
        d = self.game / "docs/studio"
        self.assertEqual({p.name for p in d.glob("*.md")}, DOKUMEN)
        for f in ("pilihan", "rancangan", "bukti", "fitur", "audit"):
            self.assertTrue((d / f).is_dir(), f)
        for f in ("src/server/Server", "src/shared/Shared", "src/client/Client", "src/first/First", "art-source/export"):
            self.assertTrue((self.game / f).is_dir(), f)
        for f in ("CLAUDE.md", ".gitignore", ".gitattributes", ".claude/settings.json", "art-source/ASSETS.md", "art-source/theme/theme.json",
                  "peluncuran/PASANG.md", "peluncuran/TEKS.md", "peluncuran/RATING.md"):
            self.assertTrue((self.game / f).is_file(), f)
        for p in self.game.rglob("*"):
            if p.is_file() and ".git" not in p.relative_to(self.game).parts:
                self.assertNotEqual(p.suffix, ".templat")
                self.assertNotIn("{{", p.read_text(encoding="utf-8"), p)
        self.assertIn("Kebun Awan", (d / "STATUS.md").read_text(encoding="utf-8"))
        json.loads((self.game / "art-source/theme/theme.json").read_text(encoding="utf-8"))
        self.assertEqual(self.git("status", "--porcelain"), "")
        self.assertEqual(self.git("branch", "--show-current").strip(), "main")
        self.assertEqual(len(self.git("log", "--oneline").splitlines()), 1)
        self.assertEqual([(x["nama"], x["baca_saja"]) for x in json.loads((self.rumah / ".roblox-autopilot-horor/proyek.json").read_text(encoding="utf-8"))["proyek"]], [("Kebun Awan", False)])

    def test_git_lfs_dan_yang_diabaikan(self):
        for ekor in "blend fbx glb obj png jpg wav flac mp3 mp4 figcraft vectorcraft pcraft scraft tcraft".split():
            self.assertIn("filter: lfs", self.git("check-attr", "filter", "--", f"art-source/x.{ekor}"), ekor)
        self.assertNotIn("lfs", self.git("check-attr", "filter", "--", "src/a.luau"))
        for f in (".env", "kunci.pem", "a/__pycache__/x.pyc"):
            self.assertTrue(self.git("check-ignore", f), f)
        self.assertFalse(self.git("check-ignore", "src/server/Server/Main.server.luau"))

    def test_izin_tetap_bertanya_untuk_yang_berbahaya(self):
        d = json.loads((self.game / ".claude/settings.json").read_text(encoding="utf-8"))
        izin = d["permissions"]
        self.assertNotIn(izin.get("defaultMode"), ("bypassPermissions", "dontAsk"))
        self.assertTrue(izin["allow"] and izin["ask"] and izin["deny"])
        self.assertFalse([x for x in izin["allow"] if x in ("Bash", "Bash(*)", "PowerShell", "PowerShell(*)", "Bash(python *)")])
        self.assertTrue([x for x in izin["ask"] + izin["deny"] if "push" in x])


class IzinSebelumAdaFolderGame(unittest.TestCase):
    """Di folder kosong belum ada settings.json. Tanpa ini owner ditanya belasan kali sebelum pertanyaan pertama."""

    def test_perintah_awal_boleh_memanggil_pembuktian_mcp(self):
        teks = (AKAR / "skills/alat-mcp/references/cek-mcp.md").read_text(encoding="utf-8")
        tabel = re.findall(r"^\| (`[^|]+) \| ([^|]+) \|$", teks, re.M)
        self.assertEqual(len(tabel), 7, "tabel pembuktian berubah, periksa juga allowed-tools")
        bawaan = json.loads((AKAR / ".claude-plugin/plugin.json").read_text(encoding="utf-8"))["mcpServers"]  # namanya diberi awalan oleh Claude Code
        perlu = {f"mcp__{'plugin_roblox-autopilot-horor_' if server in bawaan else ''}{server}__{alat}" for servers, isi in tabel for server in re.findall(r"`(\w+)`", servers)
                 for alat in re.findall(r"`(\w+)`", isi) if alat not in {"list_commands", "command_list"}}
        self.assertEqual(len(perlu), 13)
        for nama in ("ide", "cek", "rombak"):
            baris = re.search(r"^allowed-tools: (.+)$", (AKAR / f"skills/{nama}/SKILL.md").read_text(encoding="utf-8"), re.M)[1]
            boleh = set(re.findall(r"mcp__[\w-]+", baris))
            self.assertEqual(perlu - boleh, set(), nama)
            bukan_baca = {x for x in boleh if not re.search(r"__(list_|get_|inspect_|agent_folders$|command_list$|project_inspect$|cek$)", x)}
            self.assertEqual(bukan_baca, set(), f"{nama}: hanya panggilan baca yang boleh diizinkan dari awal")

    def test_semua_skrip_plugin_ada_di_daftar_izin_game(self):
        izin = json.loads((AKAR / "templat/isi/.claude/settings.json.templat").read_text(encoding="utf-8"))["permissions"]["allow"]
        skrip = set()
        for f in (AKAR / "skills").rglob("*.md"):
            skrip |= set(re.findall(r'python "<PLUGIN>/(?:[\w-]+/)*(\w+\.py)"', f.read_text(encoding="utf-8")))
        self.assertIn("gerbang.py", skrip)
        for nama in sorted(skrip - {"siapkan.py"}):  # siapkan.py jalan sebelum daftar ini ada
            for alat in ("Bash", "PowerShell"):
                self.assertIn(f'{alat}(python "*roblox-autopilot-horor*/{nama}" *)', izin)
        # Menimpa perubahan di game tetap keputusan owner. "ask" menang atas "allow".
        tanya = json.loads((AKAR / "templat/isi/.claude/settings.json.templat").read_text(encoding="utf-8"))["permissions"]["ask"]
        self.assertIn('Bash(python "*roblox-autopilot-horor*/pasang.py" *--paksa*)', tanya)
        self.assertIn('PowerShell(python "*roblox-autopilot-horor*/pasang.py" *--paksa*)', tanya)


class FolderBerisi(Dasar):
    def test_folder_berisi_ditolak(self):
        game = self.t / "berisi"
        game.mkdir()
        (game / "punyaku.txt").write_text("jangan disentuh")
        self.assertNotEqual(self.jalan(game).returncode, 0)
        self.assertEqual([p.name for p in game.iterdir()], ["punyaku.txt"])
        self.assertNotEqual(self.jalan(AKAR / "game").returncode, 0)

    def test_rombak_hanya_menambah_dokumen_yang_belum_ada(self):
        (self.game / "docs/studio").mkdir(parents=True)
        (self.game / "docs/studio/STATUS.md").write_text("punya owner")
        r = self.jalan(self.game, "--hanya-dokumen")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual((self.game / "docs/studio/STATUS.md").read_text(), "punya owner")
        self.assertTrue((self.game / "docs/studio/BACKLOG.md").exists())
        for f in (".git", "src", "CLAUDE.md", ".claude", "art-source"):
            self.assertFalse((self.game / f).exists(), f)


if __name__ == "__main__":
    unittest.main()
