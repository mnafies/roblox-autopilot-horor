"""Optional native discovery test with a disposable CODEX_HOME. No model turns."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import threading
import time

ROOT = Path(__file__).resolve().parents[1]
PLUGIN = "roblox-autopilot-horor@horor-local"


def discover(binary, env, game):
    messages = [
        ("initialize", {"clientInfo": {"name": "horor_smoke", "version": "1"},
                        "capabilities": {"experimentalApi": True}}),
        ("initialized", {}),
        ("skills/list", {"cwds": [str(game)]}),
        ("hooks/list", {"cwds": [str(game)]}),
        ("mcpServerStatus/list", {}),
    ]
    results = {}
    with subprocess.Popen([binary, "app-server"], env=env, cwd=game, stdin=subprocess.PIPE,
                          stdout=subprocess.PIPE, text=True, encoding="utf-8") as server:
        timer = threading.Timer(60, server.kill)
        timer.start()
        try:
            for i, (method, params) in enumerate(messages):
                message = {"method": method, "params": params}
                if method != "initialized":
                    message["id"] = i
                print(json.dumps(message), file=server.stdin, flush=True)
                if "id" not in message:
                    continue
                for line in server.stdout:
                    reply = json.loads(line)
                    if reply.get("id") == i:
                        if "error" in reply:
                            raise RuntimeError(f"{method} failed")
                        results[method] = reply["result"]
                        break
                else:
                    raise RuntimeError(f"{method} timed out or server stopped")
        finally:
            server.stdin.close()
            server.wait()
            timer.cancel()
    skills = {s["name"] for s in results["skills/list"]["data"][0]["skills"]}
    expected = {PLUGIN.split("@")[0] + ":horor-" + name for name in "ide buat revisi rombak status cek dashboard uji rilis update".split()}
    if not expected <= skills:
        raise RuntimeError(f"Missing skills {expected - skills}")
    if not any(h["eventName"] == "preToolUse" and h["key"].startswith(PLUGIN + ":")
               for h in results["hooks/list"]["data"][0]["hooks"]):
        raise RuntimeError("Missing PreToolUse")
    tools = next((s["tools"] for s in results["mcpServerStatus/list"]["data"]
                  if s["name"] == "suara" and s["pluginId"] == PLUGIN), {})
    if not {"cek", "efek", "dengar", "hasil", "ucapan"} <= set(tools):
        raise RuntimeError("Missing suara tools")
    print("Discovered 10 skills, PreToolUse and 5 suara tools")


def main(binary):
    temp = tempfile.TemporaryDirectory(dir=Path.home(), prefix="horor-smoke-")
    try:
        home = Path(temp.name)
        game, market = home / "game", home / "market"
        game.mkdir()
        env = dict(os.environ, CODEX_HOME=str(home))
        for key in ("OPENAI_API_KEY", "CODEX_API_KEY", "OPENAI_BASE_URL"):
            env.pop(key, None)

        def run(*args):
            subprocess.run(args, env=env, cwd=game, timeout=60, check=True)

        run(binary, "--version")
        run(sys.executable, ROOT / "codex/build.py", market)
        run(binary, "plugin", "marketplace", "add", market)
        run(binary, "plugin", "add", PLUGIN)
        try:
            discover(binary, env, game)
        finally:
            run(binary, "plugin", "remove", PLUGIN)
            run(binary, "plugin", "marketplace", "remove", "horor-local")
    finally:
        # On Windows a child process can briefly hold the working directory.
        for attempt in range(20):
            try:
                temp.cleanup()
                break
            except PermissionError:
                if attempt == 19:
                    raise
                time.sleep(.25)


if __name__ == "__main__":
    main(str(Path(sys.argv[1]).resolve()) if len(sys.argv) > 1 else "codex")
