"""Synchronous PreToolUse guard for tagged production Agent calls only."""
import contextlib
import json
import os
from pathlib import Path
import re
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "dashboard"))
try:
    import rencana
    import usage
finally:
    sys.path.pop(0)


def deny(reason):
    return {"hookEventName": "PreToolUse", "permissionDecision": "deny",
            "permissionDecisionReason": reason}


def dispatch(event):
    data = event.get("tool_input") or {}
    tag = re.match(r"^\[S([1-5]):([A-Z]{1,2}\d{1,4})\]", data.get("description", ""))
    kind = data.get("subagent_type", "")
    agent = kind.split(":")[-1]
    if (event.get("tool_name") != "Agent" or not tag or
            agent not in ("roblox-pembuat", "roblox-peninjau", "roblox-qa")):
        return None
    stage, task = tag.groups()
    root = Path(os.environ.get("CLAUDE_PROJECT_DIR") or event["cwd"]).resolve()
    if not (root / "docs/studio/BACKLOG.md").is_file():
        return deny("No project backlog. Check the project root.")
    with contextlib.closing(usage.connect(root)) as db:
        config = usage.policy(root)
        if event.get("transcript_path"):
            try:
                usage.ingest(db, event, config.get("billing", "unknown"))
            except (OSError, ValueError, KeyError):
                if config.get("monthly_tokens"):
                    return deny("Missing session usage. Check --usage.")
        with db:
            db.execute("BEGIN IMMEDIATE")
            plan = rencana.calculate(root, int(stage), db)
            action = plan["actions"].get(task)
            if task not in plan["lanjut"] or not action or agent != action["agent"]:
                return deny(f"{task}: run rencana.py . {stage}. Check active task, claim, evidence, budget and reviewer.")
            updated = data.copy()
            if action["model"] == "inherit":
                updated.pop("model", None)
            elif "opus" in event.get("model", "").lower():
                updated["model"] = "sonnet"
            else:
                updated.pop("model", None)
            db.execute("INSERT OR REPLACE INTO claims VALUES (?,?,datetime('now'))", (task, action["step"]))
            if updated != data:
                # Leave permission decisions to Claude Code's normal checks.
                return {"hookEventName": "PreToolUse", "updatedInput": updated}
    return None


if __name__ == "__main__":
    try:
        answer = dispatch(json.load(sys.stdin))
    except Exception:
        answer = deny("Production dispatch unavailable. Check project, EFISIENSI.json and rencana.py.")
    if answer:
        print(json.dumps({"hookSpecificOutput": answer}))
