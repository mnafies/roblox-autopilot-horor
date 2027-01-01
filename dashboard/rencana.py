"""Production plan derived from BACKLOG. --recover releases a local dispatch claim."""
import argparse
import contextlib
import graphlib
import json
import re
import sqlite3
import sys
from pathlib import Path

import production
import usage
from baca import Proyek


def split(value):
    return [v.strip() for v in value.split(",") if v.strip() not in ("", "-")]


def plan(rows, stage):
    tasks, deps, locks, active, done = {}, {}, {}, [], set()
    for row in rows:
        key = row["nomor"]
        if not key or key in tasks:
            raise ValueError(f"Nomor kosong atau ganda: {key}")
        tasks[key] = row
        deps[key] = split(row["setelah"])
        locks[key] = [v.lower().replace("\\", "/").rstrip("/") for v in split(row["akses"])]
        for path in locks[key]:
            if not re.fullmatch(r"[\w /.-]+", path) or any(
                    p in ("", ".", "..") or p.endswith((" ", ".")) for p in path.split("/")):
                raise ValueError(f"{key}: akses tidak sah")
        if any(p == "studio" or p == "src" or p.startswith("src/") or
               p.endswith(("cerita.csv", "theme.json", "pasang.py")) for p in locks[key]):
            locks[key].append("script-sync")
        if row["kolom"] == "selesai":
            if not row["berkas"] or not all(f["ukuran"] for f in row["berkas"]):
                raise ValueError(f"{key}: bukti lokal tidak ada")
            done.add(key)
        elif row["kolom"] == "dikerjakan":
            active.append(key)

    for key, needs in deps.items():
        missing = set(needs) - tasks.keys()
        if missing or ((key in active or key in done) and set(needs) - done):
            raise ValueError(f"{key}: prasyarat hilang atau belum selesai {needs}")
    tuple(graphlib.TopologicalSorter(deps).static_order())

    batch, waiting = [], {}

    def consider(key, resume):
        row = tasks[key]
        if not re.match(rf"^{stage}\b", row["tahap"]) or row["nanti"]:
            reason = "di luar tahap"
        elif row["kolom"] == "terhambat":
            reason = row["hambatan"] or "terhambat"
        elif set(deps[key]) - done:
            reason = "menunggu " + ", ".join(sorted(set(deps[key]) - done))
        elif not locks[key] or not row["selesai_jika"] or row["pemilik"] != "roblox-pembuat" or row["pemeriksa"] not in ("roblox-peninjau", "roblox-qa"):
            reason = "lengkapi akses, hasil, pemilik dan pemeriksa"
        elif len(batch) >= 3:
            reason = "tiga tugas aktif"
        else:
            for other in batch:
                if any((a + "/").startswith(b + "/") or (b + "/").startswith(a + "/")
                       for a in locks[key] for b in locks[other]):
                    reason = "konflik " + other
                    break
            else:
                batch.append(key)
                return
        if resume:
            raise ValueError(f"{key} aktif: {reason}")
        waiting[key] = reason

    for key in active:
        consider(key, True)
    for key in tasks:
        if key not in done and key not in active:
            consider(key, False)
    return {"lanjut": active, "baru": batch[len(active):], "tunda": waiting, "selesai": len(done)}


def calculate(root, stage, db):
    project = Proyek(dict(id="local", nama="game", folder=root))
    rows = project.tugas(history=False)
    if not rows:
        raise ValueError("BACKLOG.md kosong atau tidak terbaca")
    config = usage.policy(root)
    return production.schedule(project, rows, plan(rows, stage), db, config,
                               usage.summary(db, config), production.available_mb())


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", nargs="?", default=".")
    parser.add_argument("stage", type=int, nargs="?", choices=range(1, 6))
    parser.add_argument("--brief", action="store_true", help="summarize deferred work")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--kit", choices=[*production.PROFILES, "full"])
    mode.add_argument("--usage", action="store_true")
    mode.add_argument("--recover", metavar="TASK")
    args = parser.parse_args()
    if args.kit:
        sys.stdout.reconfigure(encoding="utf8")
        sys.stdout.write(production.context(args.kit))
        return
    root = Path(args.folder).resolve()
    with contextlib.ExitStack() as stack:
        db = stack.enter_context(contextlib.closing(usage.connect(root))) if usage.database(root).exists() else None
        if args.usage:
            data = usage.summary(db, usage.policy(root))
        elif args.recover:
            if not db or not re.fullmatch(r"[A-Z]{1,2}\d{1,4}", args.recover):
                parser.error("no claim")
            with db:
                count = db.execute("DELETE FROM claims WHERE task=?", (args.recover,)).rowcount
            data = {"released": count}
        elif args.stage:
            data = calculate(root, args.stage, db)
            if args.brief:
                data["deferred"] = len(data["tunda"])
                data["tunda"] = dict(list(data["tunda"].items())[:5])
        else:
            parser.error("stage required")
        print(json.dumps(data, indent=2))


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, sqlite3.Error) as exc:
        sys.exit(str(exc))
