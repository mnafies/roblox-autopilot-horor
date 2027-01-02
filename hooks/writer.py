"""PreToolUse for Claude and Codex. No permission grants or edits to host arguments."""
import json
import os
import re
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "dashboard"))
import handoff


def run(platform, data):
    command = (data.get("tool_input") or {}).get("command", "")
    if isinstance(command, str) and re.search(r"(?i)dashboard\.py[\x22\x27]*\s+(?:izin|pantau)\b", command):
        raise ValueError("Owner terminal only")
    cwd = data["cwd"]
    if platform == "claude":
        cwd = os.environ.get("CLAUDE_PROJECT_DIR") or cwd
    root = handoff.locate(cwd)
    if not root:
        return
    managed = handoff.bind(root, platform, data.get("session_id", ""))
    if managed:
        if re.search(r"(?i)studio\.py[\x22\x27]*\s+(?:open|transfer|release)\b|rencana\.py.*--recover", command):
            raise ValueError("Owner terminal only")
    if platform == "codex" and not managed and (root / "docs/studio/BACKLOG.md").is_file():
        raise ValueError("Activate cross-platform mode from a terminal before using Codex.")


if __name__ == "__main__":
    try:
        run(sys.argv[1], json.load(sys.stdin))
    except Exception:
        print(json.dumps({"hookSpecificOutput": {
            "hookEventName": "PreToolUse", "permissionDecision": "deny",
            "permissionDecisionReason": "Cannot confirm project ownership. Stop and run studio.py inspect in the game terminal."
        }}))
