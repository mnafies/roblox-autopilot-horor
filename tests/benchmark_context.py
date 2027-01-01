import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CASES = {
    "dialogue": ("client/Client/Kit/Story/Narrator", ["roblox-audio", "selera-audio", "selera-audio/references/sinema.md"]),
    "monster": ("server/Server/Kit/Story/Monster", ["roblox-npc-ai", "horor"]),
    "save": ("server/Server/Kit/PlayerData", ["roblox-data-stores", "roblox-security"]),
    "hud": ("client/Client/Kit/Hud", ["roblox-ui", "standar-hud"]),
}


def payload(name, kit, base=False):
    module, skills = CASES[name]
    paths = ["agents/roblox-pembuat.md", "agents/roblox-qa.md", f"kit/src/{module}.luau"]
    for skill in ["batas-dan-rating", "batas-dan-rating", "roblox-code-review", "roblox-luau", "roblox-architecture", *skills]:
        paths.append("skills/" + (skill if skill.endswith(".md") else skill + "/SKILL.md"))
    def load(p):
        if base:
            return subprocess.check_output(["git", "show", "bef6c00:" + p], cwd=ROOT).decode("utf8")
        return (ROOT / p).read_text("utf8")
    return [*map(load, paths), kit]


def measure(texts, encoding):
    return sum(len(t.encode()) for t in texts), sum(len(encoding.encode_ordinary(t)) for t in texts)


def voice_plan(encoding):
    import contextlib
    import io
    import tempfile
    sys.path.insert(0, str(ROOT / "suara"))
    import sinema
    with tempfile.TemporaryDirectory() as temp:
        root = Path(temp).resolve()
        script = sinema.read(ROOT / "suara/example.json")
        script["cast"]["Mira"].update(rights="benchmark fixture only", commercial=True)
        script["lines"] = {"Door" + str(i): script["lines"]["Door01"] for i in range(1200)}
        for brief in (False, True):
            buf = io.StringIO()
            with contextlib.redirect_stdout(buf):
                status = sinema.batch(root, script, False, 0, brief)
            output = buf.getvalue()
            assert status == 1 and "pending takes 4800 remaining lines/locales 2400" in output
            print("plan --brief" if brief else "plan", *measure([output], encoding))


def main():
    import tiktoken  # optional, benchmark only
    sys.path.insert(0, str(ROOT / "dashboard"))
    import production
    enc = tiktoken.get_encoding("o200k_base")
    full = subprocess.check_output(["git", "show", "bef6c00:kit/SPEK.md"], cwd=ROOT).decode("utf8")
    total = [0] * 4
    print("task before_bytes before_o200k after_bytes after_o200k")
    for name in CASES:
        before = payload(name, full, base=True)
        after = payload(name, production.context(name))
        assert before[:8] == after[:8]  # roles, module, rating and core skills
        values = (*measure(before, enc), *measure(after, enc))
        print(name, *values)
        total = [n + v for n, v in zip(total, values)]
    print("total", *total)
    voice_plan(enc)


if __name__ == "__main__":
    main()
