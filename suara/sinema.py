"""Local batch producer. Run from the game root. No upload or paid APIs."""
import argparse
import hashlib
import json
import math
import os
from pathlib import Path
import re
import secrets
import shutil
import subprocess
import tempfile
import time

import suara as engine

LANG = {"id-ID": "Indonesian", "en-US": "English"}
SCORES = "natural human pronunciation accent emotion identity clear clean immersion sync".split()
VERSION = 1


def check(ok, message):
    if not ok:
        raise ValueError(message)


def fields(data, names):
    for name in names.split():
        check(isinstance(data.get(name), str) and data[name].strip() and data[name].isprintable(), name)


def unique(pairs):
    result = {}
    for key, value in pairs:
        check(key not in result, f"duplicate: {key}")
        result[key] = value
    return result


def read(path):
    return json.loads(path.read_text("utf-8-sig"), object_pairs_hook=unique)


def digest(obj):
    return hashlib.sha256(json.dumps(obj, sort_keys=True, allow_nan=False).encode()).hexdigest()


def local(root, name):
    original = root / name
    path = original.resolve()
    check(original.absolute() == path, f"aliased path: {name}")
    check(root in path.parents, f"outside project: {name}")
    return path


def save(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as tmp:
        tmp.write(data.encode("utf8"))
    os.replace(tmp.name, path)


def hardware():
    gpu = "unknown"
    if os.name == "nt":
        try:
            gpu = subprocess.check_output(["powershell.exe", "-NoProfile", "-Command",
                                           "(Get-CimInstance Win32_VideoController).Name"],
                                          text=True, timeout=10).strip()
        except (OSError, subprocess.SubprocessError):
            pass
    return {"gpu": gpu, "freeGB": round(shutil.disk_usage(".").free / 1e9, 2),
            "ramFreeGB": round(engine.memori_bebas(), 2) if os.name == "nt" else None,
            "missing": engine.kurang(), "workers": 1}


def jobs(root, project):
    check(isinstance(project["lines"], dict), "lines")
    check(project["version"] == VERSION and project["lines"], "empty or incompatible script")
    for key, line in project["lines"].items():
        check(re.fullmatch(r"[A-Za-z][A-Za-z0-9_]{0,63}", key), key)
        fields(line, "speaker scene context intent effect")
        check(line["effect"] in ("dry", "room", "radio", "wall"), key)
        check(type(line.get("urgent", False)) is bool, key)
        actor = project["cast"][line["speaker"]]
        fields(actor, "age voice personality style range delivery model license rights")
        check(actor["commercial"] is True and actor["model"] in PROVIDERS, "commercial clearance/provider")
        for locale in LANG:
            role, cue = actor[locale], line[locale]
            fields(role, "accent pronunciation")
            fields(cue, "text emotion intensity pace emphasis pause")
            check(0 < len(cue["text"]) <= 220 and engine.ringkas(cue["text"]), key)
            direction = ", ".join([actor["delivery"], role["accent"], role["pronunciation"],
                                   line["context"], line["intent"]] +
                                  [cue[k] for k in ("emotion", "intensity", "pace", "emphasis", "pause")])
            seeds = cue.get("seeds", actor["seeds"])
            check(isinstance(seeds, list) and 1 <= len(seeds) <= 4 and
                  all(type(s) is int and 0 <= s < 2**31 for s in seeds) and len(set(seeds)) == len(seeds), key)
            source = role.get("reference")
            if source:
                check(actor["model"] == "VoxCPM2" and role.get("syntheticApproved") is True,
                      "only cleared synthetic references")
                check(engine.sidik(engine.berkas(source, False)) == role["sha256"], "reference changed")
            if actor["model"] == "recording":
                check(len(cue["files"]) == len(seeds), "one WAV per take")
            profile = {k: v for k, v in actor.items() if k not in LANG and k != "seeds"}
            for index, seed in enumerate(seeds):
                job = dict(version=VERSION, key=key, speaker=line["speaker"], locale=locale, profile=profile,
                           role=role, direction=direction, text=cue["text"], effect=line["effect"], seed=seed,
                           scene=line["scene"], urgent=line.get("urgent", False))
                if actor["model"] == "recording":
                    job["file"] = cue["files"][index]
                    job["inputHash"] = engine.sidik(engine.berkas(job["file"], False))
                yield job


def synth(job, target):
    p = job["profile"]
    ref = job["role"].get("reference", "")
    voice = "" if ref else ", ".join(p[k] for k in ("age", "voice", "personality", "style"))
    result = engine.ucapan(job["text"], job["locale"][:2], target, tokoh=voice, contoh=ref,
                           rasa=job["direction"], benih=job["seed"], sinema=True)
    return result["jadi"][0]


def recording(job, target):
    src = engine.berkas(job["file"], False)
    samples, rate = engine.baca(src)
    check(rate == 48000 and len(samples) >= rate // 5, "expected 48 kHz WAV")
    engine.tulis(target, engine.rapikan(samples, rate, True), rate)
    return {}


PROVIDERS = {"VoxCPM2": synth, "recording": recording}


def process(samples, rate, effect):
    if effect == "dry":
        return samples
    result = []
    low = bass = 0.0
    delay = int(rate * .047)
    for i, value in enumerate(samples):
        low += (.34 if effect == "radio" else .095) * (value - low)
        bass += .04 * (value - bass)
        if effect == "room":
            value += .23 * result[i - delay] if i >= delay else 0
        elif effect == "wall":
            value = low
        else:
            value = 15000 * math.tanh((low - bass) / 9500)
        result.append(value)
    gain = min(1, 29000 / max(1, max(map(abs, result))))
    return [x * gain for x in result]


def take(root, job, render):
    fingerprint = digest(job)
    folder = local(root, "art-source/suara/takes/" + fingerprint)
    wav, meta = local(root, folder / "ready/line.wav"), local(root, folder / "ready/take.json")
    if meta.exists():
        result = read(meta)
        check(result["job"] == job and engine.sidik(wav) == result["sha256"], f"modified take {fingerprint}")
        return result
    if not render:
        return None
    check(not wav.exists(), f"untracked take {fingerprint}")
    start = time.monotonic()
    folder.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=folder) as temp:
        dry, final = Path(temp) / "dry.wav", Path(temp) / "line.wav"
        stats = PROVIDERS[job["profile"]["model"]](job, dry)
        samples, rate = engine.baca(dry)
        engine.tulis(final, process(samples, rate, job["effect"]), rate)
        spoken = stats.get("terdengar") if job["effect"] == "dry" else None
        if spoken is None:
            spoken = engine.transkrip(final)
        metrics = engine.ukur(*engine.baca(final))
        issues = []
        if engine.ringkas(spoken) != engine.ringkas(job["text"]):
            issues.append("transcript")
        if not -36 <= metrics["puncak_dB"] <= -.5 or metrics["jarak_ke_desis_dB"] < 35:
            issues.append("signal")
        if metrics["detik"] > 6.5:
            issues.append("split")
        if "nada_Hz" in stats and any("Hz" in msg for msg in stats.get("periksa", [])):
            issues.append("identity")
        result = dict(job=job, sha256=engine.sidik(final), metrics=metrics, transcript=spoken,
                      issues=issues, elapsed=round(time.monotonic() - start, 2))
        # Commit both files as one directory. A crash leaves only an ignored temp directory.
        dry.unlink()
        (Path(temp) / "SUMBER.jsonl").unlink(missing_ok=True)
        save(Path(temp) / "take.json", json.dumps(result, ensure_ascii=False, indent=2))
        destination = folder / "ready"
        Path(temp).rename(destination)
    return result

def approve(result, review, release):
    check(not result["issues"], result["issues"])
    check(review["sha256"] == result["sha256"] and review["approved"] is True, "take not approved")
    votes = review["listeners"]
    check(isinstance(votes, dict) and len(votes) >= 2, "need independent listeners")
    for person, vote in votes.items():
        check(person.strip() and vote["native"] == result["job"]["locale"] and vote["blind"] is True,
              "native blind review missing")
        for metric in SCORES:
            check(type(vote[metric]) is int and 1 <= vote[metric] <= 5, metric)
    for metric in SCORES:
        mean = sum(v[metric] for v in votes.values()) / len(votes)
        check(mean >= (4.5 if metric == "natural" else 4), metric)
    check(re.fullmatch("[1-9][0-9]{0,19}", review["asset"]), "asset ID")
    if release:
        fields(review, "playback")
        check(review["testedAsset"] == review["asset"], "asset changed")


def export(root, project, reviews, release):
    lines = {}
    for job in jobs(root, project):
        key, lang = job["key"], LANG[job["locale"]]
        code = digest(job)
        if code not in reviews:
            continue
        item = take(root, job, False)
        check(item, f"missing take {code}")
        review = reviews[code]
        approve(item, review, release)
        if release:
            proof = local(root, review["playback"])
            check(proof.is_file() and proof.stat().st_size and local(root, "docs/studio/bukti") in proof.parents,
                  "missing playback evidence")
        row = lines.setdefault(key, dict(who=job["speaker"], assets={}, subtitles={}, seconds=0,
                                         urgent=job["urgent"]))
        check(lang not in row["assets"], f"two approvals for {key} {lang}")
        row["assets"][lang] = "rbxassetid://" + review["asset"]
        row["subtitles"][lang] = job["text"]
        row["seconds"] = max(row["seconds"], item["metrics"]["detik"])
    for key in project["lines"]:
        check(key in lines and len(lines[key]["assets"]) == 2, f"{key}: incomplete bilingual review")
        lines[key]["text"] = lines[key]["subtitles"]["English"]
    return lines


def luau(data):
    if isinstance(data, dict):
        return "{" + ", ".join(f"[{luau(k)}] = {luau(v)}" for k, v in data.items()) + "}"
    return json.dumps(data, ensure_ascii=False, allow_nan=False)


def module(lines):
    return "--!strict\n-- Generated by sinema.py\nreturn {\n" + "".join(
        f"  [{luau(key)}] = {luau(row)},\n" for key, row in lines.items()) + "}\n"


def headroom(root):
    return (shutil.disk_usage(root).free >= 512 * 1024**2 and
            (os.name != "nt" or engine.memori_bebas() > 2))


def batch(root, project, render, limit, brief=False):
    samples, flagged = [], 0
    failures, usable, count, pending = [], set(), 0, 0
    expected = {(key, locale) for key in project["lines"] for locale in LANG}
    for job in jobs(root, project):
        pair = job["key"], job["locale"]
        try:
            # A missing cache entry needs no hash verification or WAV read.
            cached = root / "art-source/suara/takes" / digest(job) / "ready/take.json"
            item = take(root, job, False) if cached.exists() else None
            if not item and render and count < limit:
                if not headroom(root):
                    print("paused: low RAM or disk, rerun render to resume", flush=True)
                    return 1
                count += 1
                item = take(root, job, True)
            if not item:
                pending += 1
            if item and not item["issues"]:
                usable.add(pair)
            if item and item["issues"]:
                flagged += 1
                if len(samples) < 5:
                    samples.append([*pair, job["seed"], item["issues"]])
            if not brief:
                print(*pair, digest(job), item["issues"] if item else "pending", flush=True)
        except (engine.Salah, OSError, ValueError, KeyError) as exc:
            if not brief or len(failures) < 5:
                print(*pair, exc, flush=True)
            failures.append(pair)
    if brief:
        print("errors", len(failures), "flagged", flagged, "sample", samples)
    print("generated attempts", count, "pending takes", pending, "remaining lines/locales", len(expected - usable))
    return int(bool(failures or pending or expected - usable))


def blind_pack(root, project):
    """Keep the randomized answer key outside the folder given to listeners."""
    folder = local(root, "art-source/suara/blind")
    folder.mkdir(parents=True, exist_ok=True)
    run = Path(tempfile.mkdtemp(dir=folder))
    key = {}
    for job in jobs(root, project):
        item = take(root, job, False)
        if not item or item["issues"]:
            continue
        code = digest(job)
        label = secrets.token_hex(8)
        destination = run / "listen" / job["locale"]
        destination.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(local(root, f"art-source/suara/takes/{code}/ready/line.wav"), destination / (label + ".wav"))
        key[label] = {"job": code, "sha256": item["sha256"]}
    check(key, "no candidates")
    save(run / "key.json", json.dumps(key, indent=2))
    save(run / "listen" / "scores.csv", "sample,listener,native,blind," + ",".join(SCORES) + "\n" +
         "".join(label + "," * (3 + len(SCORES)) + "\n" for label in sorted(key)))
    print(run)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=["check", "plan", "render", "blind", "export", "gate"])
    parser.add_argument("--brief", action="store_true", help="bounded output for agent context")
    parser.add_argument("--limit", type=int, default=8)
    args = parser.parse_args()
    root = engine.AKAR = Path.cwd().resolve()
    if args.action == "check":
        print(json.dumps(hardware(), indent=2))
        return 0
    project = read(local(root, "art-source/suara/script.json"))
    if args.action == "blind":
        blind_pack(root, project)
        return 0
    if args.action in ("export", "gate"):
        reviews = read(local(root, "art-source/suara/reviews.json"))
        lines = export(root, project, reviews, args.action == "gate")
        output = local(root, "src/shared/Shared/Dialogue.luau")
        content = module(lines)
        if args.action == "gate":
            check(output.read_text("utf8") == content, "stale export")
            print("review records complete", len(lines))
        else:
            check(not output.exists() or output.read_text("utf8").startswith("--!strict\n-- Generated by sinema.py\n"),
                  "owner file exists")
            save(output, content)
        return 0
    if args.action == "plan":
        return batch(root, project, False, 0, args.brief)
    check(os.name == "nt" and engine.exe() and engine.memori_bebas() > 2, "run check first")
    check(args.limit > 0, "limit")
    # Avoid hashing multi-GB models and querying the GPU for a fully cached batch.
    needed = set()
    for job in jobs(root, project):
        if (root / "art-source/suara/takes" / digest(job) / "ready/take.json").exists():
            continue
        needed.add("dengar")
        if job["profile"]["model"] == "VoxCPM2":
            needed.update(("ucapan", "bersih"))
    if not needed:
        return batch(root, project, False, 0, args.brief)
    if "ucapan" in needed:
        print(json.dumps(hardware()))
    with engine.giliran():
        for name in sorted(needed):
            filename, _, sha, _ = engine.MODEL[name]
            check(engine.sidik(engine.DATA / "model" / filename) == sha, f"model changed: {name}")
        return batch(root, project, True, args.limit, args.brief)


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (engine.Salah, OSError, KeyError, ValueError, TypeError, AttributeError) as exc:
        raise SystemExit(f"Sinema: {exc}")
