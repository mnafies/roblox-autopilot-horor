"""Shared local studio entry point. Run from a game root, outside the plugin checkout."""
import argparse
import datetime as dt
import contextlib
import json
import os
from pathlib import Path
import re
import shutil
import sqlite3
import subprocess
import sys

PLUGIN = Path(__file__).resolve().parent
sys.path.insert(0, str(PLUGIN / "dashboard"))
import handoff
import production
import pusat
import rencana
import usage

SERVERS = ("Roblox_Studio", "blender", "figcraft", "vectorcraft", "photocraft", "effectcraft",
           "materialcraft", "texturecraft", "soundcraft", "filmcraft", "solidcraft", "suara")


def registered(text, host):
    if host == "codex":
        names = {entry["name"] for entry in json.loads(text) if entry.get("enabled") is True}
    else:
        names = set(re.findall(r"(?m)^(?:plugin:roblox-autopilot-horor:)?([A-Za-z_0-9-]+):", text))
    return sorted(names.intersection(SERVERS))


def doctor(root, host, local, listing=None):
    configured = registered(listing, host) if listing else []
    tools = [name for name in ("git", "git-lfs", "python", "claude", "codex", "blender") if shutil.which(name)]
    windows = os.name == "nt" and local
    if windows:
        if (Path(os.environ.get("LOCALAPPDATA", "")) / "Roblox/mcp.bat").is_file():
            tools.append("Studio MCP launcher")
        for name in SERVERS[2:-1]:
            prefix = "" if name in ("materialcraft", "texturecraft", "solidcraft") else "ArtCraft"
            if (Path(os.environ.get("ProgramFiles", "")) / prefix / name / f"{name}-cli.exe").is_file():
                tools.append(name)
    info = {"checked": dt.datetime.now(dt.timezone.utc).isoformat(), "execution": "local" if local else "unconfirmed", "windows": windows, "detected": tools,
            "configured": configured, "unconfirmed": sorted(set(SERVERS) - set(configured)),
            "ram_free_mb": production.available_mb(), "disk_free_mb": shutil.disk_usage(root).free // 2**20,
            "live_mcp_verified": []}
    if windows:
        sys.path.insert(0, str(PLUGIN / "suara"))
        try:
            import sinema
            hardware = sinema.hardware()
            info.update(gpu=hardware["gpu"], missing_voice=hardware["missing"])
        finally:
            sys.path.pop(0)
    if handoff.locate(root) == root and handoff.status(root):
        with handoff.transaction(root) as db:
            db.execute("UPDATE projects SET capabilities=? WHERE id=? AND platform=?",
                       (json.dumps(info), handoff.identity(root), host))
    return info


def attach(root):
    """Add only missing native instructions. Never write through a project link."""
    source = PLUGIN / "templat/isi"
    result = {}
    for item in [source / "AGENTS.md.templat", *sorted((source / ".codex/agents").glob("*.toml.templat"))]:
        rel = item.relative_to(source).as_posix().removesuffix(".templat")
        target = root / rel
        if target.resolve() != target:
            raise ValueError("Linked instruction file")
        if target.exists():
            result[rel] = "same" if target.read_text("utf8") == item.read_text("utf8") else "preserved; reconcile manually"
        else:
            target.parent.mkdir(parents=True, exist_ok=True)
            with target.open("xb") as out:
                out.write(item.read_bytes())
            result[rel] = "added"
    return result


def resume(root):
    state = handoff.inspect(root)
    project = rencana.Proyek(dict(id="local", nama="game", folder=root))
    text = project.teks("docs/studio/STATUS.md")
    stage = re.search(r"(?mi)^- Tahap: *([^\n]+)", text)
    state["stage"] = stage[1].strip() if stage else "unknown"
    control = pusat.ledger(project)
    state["dispatch"] = {k: control.get(k) for k in ("paused", "priority")}
    if state["stage"] in ("B", "C"):
        version = pusat.proposal(project)["version"]
        state["creative_response"] = next((dict(time=t, response=a, stage=k, version=v)
                                           for t, a, k, v in control.get("log", []) if v == version
                                           and a in ("accept", "decline", "revise")), None)
    state["approvals"] = re.findall(r"(?mi)^- (?:Persetujuan|Uji seram)[^\n]*", text)
    state["missing_evidence"] = [r["nomor"] for r in project.tugas(history=False)
                                 if r["kolom"] == "selesai" and not r["berkas"]]
    match = re.match(r"([1-5])\b", state["stage"])
    if match and state["owner"] and state["owner"]["platform"] and state["matches"]:
        try:
            with contextlib.closing(usage.connect(root)) as db:
                plan = rencana.calculate(root, int(match[1]), db)
            plan["deferred"] = len(plan.pop("tunda"))
            state["plan"] = plan
        except ValueError as error:
            state["blocked"] = str(error)
    return state


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="command", required=True)
    for command in ("open", "transfer", "checkpoint", "doctor"):
        p = sub.add_parser(command)
        p.add_argument("platform", choices=handoff.PLATFORMS)
        if command == "transfer":
            p.add_argument("--stopped", required=True)
        if command == "doctor":
            p.add_argument("--local", action="store_true")
            p.add_argument("--listing", action="store_true", help="read native MCP list on stdin")
    sub.add_parser("release").add_argument("--stopped", required=True)
    sub.add_parser("inspect")
    sub.add_parser("attach")
    p = sub.add_parser("claim")
    p.add_argument("stage", type=int, choices=range(1, 6))
    p.add_argument("task")
    p.add_argument("agent", choices=("roblox-pembuat", "roblox-qa", "roblox-peninjau"))
    p = sub.add_parser("import-codex")
    p.add_argument("run")
    p.add_argument("--model", default="unknown")
    p.add_argument("--month", default=usage.month())
    p.add_argument("--day", help="Actual UTC day YYYY-MM-DD if known")
    args = parser.parse_args()
    root = Path.cwd().resolve()
    if args.command == "doctor":
        return doctor(root, args.platform, args.local, sys.stdin.read() if args.listing else None)
    if handoff.locate(root) != root:
        raise ValueError("Use the game root containing docs/studio/STATUS.md")
    if args.command == "attach":
        with handoff.transaction(root) as db:
            if (handoff.status(root, db) or {}).get("platform"):
                raise ValueError("Release the active writer first")
            return attach(root)
    if args.command == "inspect":
        return resume(root)
    if args.command in ("open", "transfer", "checkpoint", "release"):
        return handoff.change(root, getattr(args, "platform", None), getattr(args, "stopped", None),
                              args.command == "checkpoint")
    with contextlib.closing(usage.connect(root)) as db:
        if args.command == "claim":
            return rencana.claim(root, args.stage, args.task, args.agent, db, "codex")
        billing = usage.policy(root).get("codex", {}).get("billing", "unknown")
        return {"processed": usage.codex_stream(db, sys.stdin, args.run, args.model, billing, args.month, args.day)}


if __name__ == "__main__":
    try:
        print(json.dumps(main(), indent=2))
    except (ValueError, KeyError, TypeError, AttributeError, OSError, sqlite3.Error, subprocess.SubprocessError) as exc:
        sys.exit(f"Studio: {exc}")
