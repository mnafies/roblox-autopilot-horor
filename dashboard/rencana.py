"""Read-only dispatch plan derived from the dashboard's canonical backlog."""
import argparse
import graphlib
import json
import re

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


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder")
    parser.add_argument("stage", type=int, choices=range(1, 6))
    args = parser.parse_args()
    rows = Proyek(dict(id="local", nama="game", folder=args.folder)).tugas()
    if not rows:
        parser.error("BACKLOG.md kosong atau tidak terbaca")
    try:
        print(json.dumps(plan(rows, args.stage), indent=2))
    except ValueError as exc:
        parser.error(str(exc))
