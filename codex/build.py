"""Build a local native marketplace pointing to this trusted checkout. No user config edits."""
import argparse
import json
from pathlib import Path
import re
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[1]
NAME = "roblox-autopilot-horor"
COMMANDS = "ide buat revisi rombak status cek dashboard uji rilis update".split()


def put(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    if not isinstance(data, str):
        data = json.dumps(data, ensure_ascii=False, indent=2) + "\n"
    path.write_text(data, "utf8")


def build(dest):
    dest = dest.resolve()
    if ROOT == dest or ROOT in dest.parents or (dest.exists() and any(dest.iterdir())):
        raise ValueError("Use an empty marketplace outside the checkout")
    # Command hooks use the host shell. Avoid interpolating metacharacters.
    python, script = Path(sys.executable).as_posix(), (ROOT / "hooks/writer.py").as_posix()
    if re.search(r'[\r\n"$`%!&|<>^]', python + script):
        raise ValueError("Use simple installation paths")
    plugin = dest / "plugins" / NAME
    put(dest / ".agents/plugins/marketplace.json", {
        "name": "horor-local", "interface": {"displayName": "Horor Studio"},
        "plugins": [{"name": NAME, "source": {"source": "local", "path": "./plugins/" + NAME},
                     "policy": {"installation": "AVAILABLE", "authentication": "ON_INSTALL"},
                     "category": "Productivity"}]})
    manifest = json.loads((ROOT / ".claude-plugin/plugin.json").read_text("utf8"))
    put(plugin / ".codex-plugin/plugin.json", {
        "name": NAME, "version": manifest["version"], "description": manifest["description"],
        "skills": "./skills/", "hooks": "./hooks/hooks.json", "mcpServers": "./.mcp.json",
        "interface": {"displayName": "Roblox Autopilot Horor", "shortDescription": "Studio horor Roblox dua bahasa"}})
    put(plugin / ".mcp.json", {"mcpServers": {"suara": {
        "command": python, "args": [(ROOT / "suara/suara.py").as_posix(), "mcp"]}}})
    command = f'python "{script}" codex'
    put(plugin / "hooks/hooks.json", {"hooks": {"PreToolUse": [{"hooks": [
        {"type": "command", "command": command, "timeout": 120}]}]}})
    for name in COMMANDS:
        original = (ROOT / f"skills/{name}/SKILL.md").read_text("utf8")
        description = re.search(r"^description: (.+)$", original, re.M)[1]
        put(plugin / f"skills/horor-{name}/SKILL.md",
            f"---\nname: horor-{name}\ndescription: {json.dumps(description, ensure_ascii=False)}\n---\n\n"
            f"Run the **{name}** workflow for this game. Shared plugin root is `{ROOT.as_posix()}`. "
            "Read `codex/ADAPTER.md` there first. Apply its safety and host mapping to "
            f"`skills/{name}/SKILL.md` and the director. Use the owner's message as input.\n")
    return dest


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("output", type=Path, nargs="?")
    a = p.parse_args()
    print(build(a.output or Path(tempfile.mkdtemp(prefix="horor-market-", dir=Path.home()))))
