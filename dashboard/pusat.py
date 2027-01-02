"""Read models for the local command center. No shell or provider calls from controls."""
import contextlib
import ctypes
import datetime as dt
import hashlib
import json
import os
import re
import secrets
import shutil
import sqlite3
import subprocess
import threading
import time
from functools import lru_cache
from pathlib import Path

import baca
import handoff
import production
import usage

LANG = ("id-ID", "en-US")
VOICE = "art-source/suara"
SCORES = "natural human pronunciation accent emotion identity clear clean immersion sync".split()


def stamp():
    return dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")


def ledger(p):
    path = usage.database(p.folder)
    if p.baca_saja or not path.is_file():
        return {}
    with contextlib.closing(sqlite3.connect(path.as_uri() + "?mode=ro", uri=True, timeout=1)) as db:
        tables = {x[0] for x in db.execute("SELECT name FROM sqlite_master WHERE type='table'")}
        state = usage.controls(db if "controls" in tables else None)
        state["claims"] = {k: dict(step=s, since=t.replace(" ", "T") + "Z")
                           for k, s, t in db.execute("SELECT task,step,stamp FROM claims")}
        state["log"] = list(db.execute("SELECT stamp,action,target,version FROM decisions ORDER BY seq DESC LIMIT 100")) if "decisions" in tables else []
        return state


def grant(p):
    if p.baca_saja:
        raise ValueError("Proyek baca saja")
    secret = secrets.token_urlsafe(24)
    with contextlib.closing(usage.connect(p.folder)) as db, db:
        db.execute("INSERT OR REPLACE INTO operator VALUES(1,?,?)", (usage.fingerprint(secret), int(time.time()) + 900))
    return secret


def proposal(p):
    s = p.status()
    digest = hashlib.sha256()
    for name in ("STATUS", "HARAPAN", "BLUEPRINT", "GDD", "ART", "NARASI", "LEVEL", "KEPUTUSAN"):
        digest.update((name + "\0" + p.teks(f"docs/studio/{name}.md")).encode())
    for name, st in p.daftar("docs/studio/rancangan") + p.daftar("docs/studio/pilihan"):
        digest.update(f"{name}|{st.st_size}|{st.st_mtime_ns}".encode())
    version = digest.hexdigest()
    control = ledger(p)
    return dict(status=s, version=version, control=control)


def act(p, data, secret):
    """Local intent only. No action can grant a release, make a payment or stop a worker."""
    if (p.baca_saja or not secret or len(secret) > 80 or
            set(data) != {"action", "target", "revision", "version"}):
        raise ValueError("Butuh izin kendali dari terminal lokal.")
    action, target, rev, version = (data[k] for k in ("action", "target", "revision", "version"))
    if not all(type(x) is str for x in (action, target, version)) or type(rev) is not int:
        raise ValueError("Data tidak valid")
    with contextlib.closing(usage.connect(p.folder)) as db, db:
        db.execute("BEGIN IMMEDIATE")
        auth = db.execute("SELECT digest, expires FROM operator WHERE id=1").fetchone()
        if not auth or auth[1] <= time.time() or not secrets.compare_digest(auth[0], usage.fingerprint(secret)):
            raise ValueError("Kode tidak cocok atau kedaluwarsa. Jalankan izin lagi.")
        state = usage.controls(db)
        if rev != state["revision"]:
            raise ValueError("Keputusan sudah berubah. Muat ulang.")
        if action in ("pause", "resume") and not target and not version:
            if state["paused"] == (action == "pause"):
                raise ValueError("Status sudah berubah")
            state["paused"] = action == "pause"
        elif action == "priority":
            if version != usage.fingerprint(p.teks("docs/studio/BACKLOG.md")):
                raise ValueError("Papan tugas sudah berubah")
            if target and (not re.fullmatch(r"[A-Z]{1,2}\d{1,4}", target) or
                           not any(t["nomor"] == target and t["kolom"] == "menunggu" and not t["nanti"]
                                   for t in p.tugas(history=False))):
                raise ValueError("Hanya tugas menunggu")
            state["priority"] = target
        elif action in ("accept", "decline", "revise"):
            current = proposal(p)
            s = current["status"]
            if (not s["menunggu"] or version != current["version"] or target not in ("B", "C")
                    or s["tahap"] != target):
                raise ValueError("Usulan kreatif tidak lagi berlaku")
            if db.execute("SELECT 1 FROM decisions WHERE version=? AND action IN ('accept','decline','revise')",
                          (version,)).fetchone():
                raise ValueError("Usulan ini sudah dinilai")
        else:
            raise ValueError("Aksi tidak tersedia")
        db.execute("INSERT OR REPLACE INTO controls VALUES (1,?,?,?)", (state["paused"], state["priority"], rev+1))
        db.execute("INSERT INTO decisions(stamp,action,target,version) VALUES(?,?,?,?)",
                   (stamp(), action, target, version))
    return {"ok": True}


def team(p):
    control = ledger(p)
    tasks = p.tugas(history=False)
    for row in tasks:
        if re.fullmatch(r"[A-Z]{1,2}\d{1,4}", row["nomor"]):
            row["next"] = production.resume(p, row)
            row["reports"] = [r for r, _ in p.daftar("docs/studio/bukti/" + row["nomor"])
                              if re.search(r"/(?:qa|tinjau)-\d+\.md$", r)]
    return dict(control=control, tasks=tasks, owner=handoff.status(p.folder), usage=p.pemakaian(),
                version=usage.fingerprint(p.teks("docs/studio/BACKLOG.md")), activity=p.aktivitas())


def resources(p):
    result = dict(usage=p.pemakaian(), history=[], control=ledger(p))
    if p.baca_saja:
        return result
    try:
        policy = usage.policy(p.folder)
        limits = policy.get("codex", {}) if (handoff.status(p.folder) or {}).get("platform") == "codex" else policy
        result.update(reserve=limits.get("reserve_tokens", 0), reserve_idr=policy.get("reserve_idr", 0))
    except (OSError, ValueError):
        result["warning"] = "Periksa EFISIENSI.json."
    path = usage.database(p.folder)
    if path.exists():
        with contextlib.closing(sqlite3.connect(path.as_uri() + "?mode=ro", uri=True)) as db:
            host = "platform" if any(f[1] == "platform" for f in db.execute("PRAGMA table_info(calls)")) else "'claude'"
            days = bool(db.execute("SELECT 1 FROM sqlite_master WHERE name='days'").fetchone())
            result["history"] = list(db.execute(f"""SELECT {host},month,{'day' if days else 'NULL'},
                sum(uncached),sum(generated),sum(hits),sum(writes) FROM calls
                {'LEFT JOIN days USING(id)' if days else ''} GROUP BY 1,2,3 ORDER BY 2 DESC,3 DESC LIMIT 1500"""))
    return result


def object_file(p, rel, limit=8 << 20):
    f = p.aman(rel)
    try:
        if not f or f.stat().st_size > limit:
            return {}
        data = json.loads(p.teks(rel), parse_constant=lambda _: None)
        return data if isinstance(data, dict) else {}
    except (ValueError, OSError, RecursionError):
        return {}


def fields(data, keys):
    return {k: data[k][:512] for k in keys.split() if isinstance(data, dict) and isinstance(data.get(k), str)}


def script(p):
    raw = object_file(p, VOICE + "/script.json")
    actors, lines = {}, {}
    if not isinstance(raw.get("cast"), dict) or not isinstance(raw.get("lines"), dict):
        return actors, lines
    for name, actor in raw["cast"].items():
        if not isinstance(actor, dict):
            continue
        actors[name] = fields(actor, "age voice personality style range delivery model license")
        for lang in LANG:
            actors[name][lang] = fields(actor.get(lang), "accent pronunciation")
        actors[name]["cleared"] = actor.get("commercial") is True and bool(actor.get("rights"))
    for key, line in raw["lines"].items():
        if not re.fullmatch(r"[A-Za-z][A-Za-z0-9_]{0,63}", key) or not isinstance(line, dict):
            continue
        item = lines[key] = fields(line, "speaker scene context intent effect")
        for lang in LANG:
            item[lang] = fields(line.get(lang), "text emotion intensity pace emphasis pause")
            item[lang]["takes"] = []
    return actors, lines


def wav(p, code):
    if re.fullmatch("[a-f0-9]{64}", code):
        return p.aman(f"{VOICE}/takes/{code}/ready/line.wav")


def verified_audio(p, code):
    """Verify just the selected file, without reading every WAV on page load."""
    path = wav(p, code)
    if not path or path.stat().st_size > 32 << 20:
        return None
    info = object_file(p, f"{VOICE}/takes/{code}/ready/take.json", 128 << 10)
    if usage.fingerprint(json.dumps(info.get("job"), sort_keys=True)) != code:
        return None
    with path.open("rb") as source:
        digest = hashlib.file_digest(source, "sha256").hexdigest()
    return path if digest == info.get("sha256") else None


@lru_cache(maxsize=4096)
def metadata(path, modified, size):
    if size > 128 * 1024:
        return {}
    data = json.loads(baca.sensor(path.read_text("utf-8-sig")), parse_constant=lambda _: None)
    return data if isinstance(data, dict) else {}


def voice(p):
    actors, lines = script(p)
    reviews = object_file(p, VOICE + "/reviews.json")
    folder = p.aman(VOICE + "/takes", folder=True)
    stale = 0
    for entry in sorted(os.scandir(folder), key=lambda e: e.name) if folder else ():
        code = entry.name
        if not re.fullmatch("[a-f0-9]{64}", code) or not entry.is_dir(follow_symlinks=False):
            continue
        try:
            meta = p.aman(f"{VOICE}/takes/{code}/ready/take.json")
            audio = wav(p, code)
            if not meta or not audio:
                stale += 1
                continue
            stat = meta.stat()
            data = metadata(meta, stat.st_mtime_ns, stat.st_size)
            job = data["job"]
            lang, key = job["locale"], job["key"]
            line = lines[key]
            if (lang not in LANG or line[lang]["text"] != job["text"] or line["speaker"] != job["speaker"]
                    or line["scene"] != job["scene"] or usage.fingerprint(json.dumps(job, sort_keys=True)) != code):
                stale += 1
                continue
            actor = actors.get(job["speaker"], {})
            if "direction" in job:
                direction = ", ".join([actor["delivery"], actor[lang]["accent"], actor[lang]["pronunciation"],
                                       line["context"], line["intent"]] +
                                      [line[lang][k] for k in ("emotion", "intensity", "pace", "emphasis", "pause")])
                if job["direction"] != direction or job["effect"] != line["effect"]:
                    stale += 1
                    continue
            review = reviews.get(code, {})
            if not data.get("sha256") or review.get("sha256") != data["sha256"]:
                review = {}
            votes = [v for v in review.get("listeners", {}).values()
                     if v.get("native") == lang and v.get("blind") is True
                     and all(type(v.get(k)) is int and 1 <= v[k] <= 5 for k in SCORES)]
            means = {k: round(sum(v[k] for v in votes)/len(votes), 2) for k in SCORES} if votes else {}
            metrics = data["metrics"]
            line[lang]["takes"].append(dict(code=code, elapsed=data.get("elapsed"),
                issues=[x for x in data["issues"] if x in ("transcript", "signal", "split", "identity")],
                approved=review.get("approved") if type(review.get("approved")) is bool else None,
                asset=review.get("asset") if re.fullmatch("[1-9][0-9]{0,19}", str(review.get("asset"))) else None,
                seconds=metrics.get("detik"), peak=metrics.get("puncak_dB"), votes=len(votes), scores=means,
                size=audio.stat().st_size, version=audio.stat().st_mtime_ns))
        except (ValueError, KeyError, AttributeError, TypeError, OSError, OverflowError):
            stale += 1
    return dict(actors=actors, lines=lines, stale=stale)


def chapters(p):
    result = {}
    for file in ("NARASI", "LEVEL", "AUDIO", "ART", "GDD", "PRODUKSI"):
        text = baca.tanpa_pagar(p.teks("docs/studio/" + file + ".md"))
        for m in re.finditer(r"(?ms)^#{2,3} Bab +(\d+)([^\n]*)\n(.*?)(?=^#{2,3} |\Z)", text):
            n = int(m[1])
            chapter = result.setdefault(n, dict(number=n, title="", docs={}, pacing=[], lines=[], tasks=[], media=[]))
            chapter["title"] = chapter["title"] or m[2].strip(" :-")
            chapter["docs"][file] = m[3].strip()
            if file == "LEVEL":
                table = baca.tabel(m[3])
                if table and "tegang" in str(table["kepala"]).lower():
                    chapter["pacing"] = table["baris"]
    _, lines = script(p)
    tasks = p.tugas(history=False)
    media = [x for x in p.aset()["aset"] if x["berkas"]]
    for n, chapter in result.items():
        match = re.compile(rf"(?i)(?<![a-z0-9])(?:bab[ -]?|C)0*{n}(?!\d)").search
        chapter["tasks"] = [t for t in tasks if match(t["nama"] + " " + t["kelompok"])]
        chapter["lines"] = [k for k, l in lines.items() if match(l.get("scene", ""))]
        chapter["media"] = [x["berkas"] for x in media if match(x["dipakai"] + " " + x["berkas"]["jalur"])]
    return {"chapters": [result[n] for n in sorted(result)]}


def experience(p):
    rounds = p.putaran_seram()
    for group in rounds:
        group["ratings"] = []
        if group["jawaban"]:
            text = p.teks(group["jawaban"]["jalur"])
            table = baca.tabel(text[text.find("| Penguji |"):])
            if table:
                for row in table["baris"]:
                    values = {k: int(v) for k, v in zip(table["kepala"], row)
                              if re.fullmatch("(Takut|Senang|Kesal) [0-9]+", k) and re.fullmatch("[0-9]", v)}
                    if values:
                        group["ratings"].append(values)
    other = baca.tabel(baca.cari_bagian(baca.bagian(p.teks("docs/studio/PLAYTEST.md")), "Penilaian pengalaman"))
    # Only pass anonymous numeric scores for known dimensions.
    metrics = ("Kagum", "Imersi", "Takut", "Adrenalin", "Atmosfer", "Cerita", "Kejelasan",
               "Keadilan monster", "Dampak emosi", "Kepuasan", "Ingin mengulang")
    if other:
        idx = [i for i, label in enumerate(other["kepala"]) if label in metrics]
        rows = [[r[i] if re.fullmatch("[1-5]", r[i]) else "—" for i in idx] for r in other["baris"]]
        other = dict(kepala=["Sampel"] + [other["kepala"][i] for i in idx],
                     baris=[[f"P{n+1}", *r] for n, r in enumerate(rows) if any(v != "—" for v in r)]) if idx else None
    return {"rounds": rounds, "other": other}


def brief(p):
    data = p.ringkasan()
    quality = p.kualitas()
    screenshots = [(r, st) for r, st in p.daftar("docs/studio/bukti") if baca.macam(r) == "gambar"]
    screens = [p.berkas(r, st) for r, st in sorted(screenshots, key=lambda x: -x[1].st_mtime)[:4]]
    images = [r for folder in ("peluncuran", "docs/studio/rancangan") for r, _ in p.daftar(folder)
              if baca.macam(r) == "gambar"]
    hero = next((p.berkas(r) for r in images if re.search("cover|hero|thumbnail|sampul", r, re.I)), None)
    _, lines = script(p)
    reviews = object_file(p, VOICE + "/reviews.json")
    return dict(data, low=(production.available_mb() or 9999) < 2048, hero=hero or (screens[0] if screens else p.ikon()), screens=screens, control=ledger(p),
                reviews=sum(isinstance(x, dict) and x.get("approved") is True for x in reviews.values()),
                lines=len(lines), findings=[t for r in quality["laporan"] for t in r["temuan"] if t["terbuka"]],
                failed=[r["berkas"]["nama"] for r in quality["laporan"] if not r["hasil"].lower().startswith("lulus")])


def history(p):
    result = p.riwayat()
    result.update(owner=handoff.status(p.folder), control=ledger(p))
    if (p.folder / ".git").exists():
        try:
            data = subprocess.run(["git", "--no-optional-locks", "-c", "core.fsmonitor=false", "-C", str(p.folder),
                                   "status", "--porcelain=v1", "--branch", "--ignore-submodules=all"],
                                  capture_output=True, timeout=6, check=True, creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
            rows = baca.sensor(data.stdout.decode("utf8", "replace")).splitlines()
            result.update(branch=rows[0][3:], changed=len(rows)-1,
                          files=[s for s in rows[1:] if not baca.nama_rahasia(s[3:]) and
                                 not re.search(r"(?i)private|blind|/takes/", s)][:50])
        except (OSError, subprocess.SubprocessError, IndexError):
            pass
    return result


def release(p):
    text = p.teks("docs/studio/STATUS.md")
    s = p.status()
    ids = re.search(r"(?m)^- DEV: (.+)\. LIVE: (.+)$", text)
    return dict(p.peluncuran(), places=list(ids.groups()) if ids else [], approvals=s["persetujuan"],
                horror=s["uji_seram"], open=sum(t["terbuka"] for r in p.kualitas()["laporan"] for t in r["temuan"]),
                progress=p.progres(p.tugas(history=False)), backups=len(p.cadangan()))


_lock = threading.Lock()
_previous = None
_sample = {}


def machine():
    global _previous, _sample
    with _lock:
        if _sample and time.monotonic() - _sample["tick"] < 10:
            return _sample
        result = dict(tick=time.monotonic(), time=stamp(), free=production.available_mb(), cpu=None, total=None)
        if os.name == "nt":
            values = [ctypes.c_ulonglong() for _ in range(3)]
            if ctypes.windll.kernel32.GetSystemTimes(*(ctypes.byref(x) for x in values)):
                idle, kernel, user = [x.value for x in values]
                total = kernel + user
                if _previous and total > _previous[1]:
                    result["cpu"] = round(100 * (1 - (idle - _previous[0]) / (total - _previous[1])), 1)
                _previous = idle, total
            info = (ctypes.c_ulonglong * 8)()
            info[0] = ctypes.sizeof(info)
            if ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(info)):
                result["total"] = info[1] // 2**20
        _sample = result
        return result


def tools(p):
    disk = shutil.disk_usage(p.folder)
    return dict(sample=machine(), disk=[disk.free, disk.total], owner=handoff.status(p.folder),
                integrations="figcraft vectorcraft photocraft effectcraft materialcraft texturecraft soundcraft filmcraft solidcraft".split(),
                paths=[x for x in ("git", "python", "claude", "codex", "git-lfs", "blender") if shutil.which(x)],
                performance=p.status()["performa"])


def media(p):
    items = [a for a in p.aset()["aset"] if a["berkas"] and a["berkas"]["macam"] in ("audio", "video")]
    for folder in ("docs/studio", "peluncuran"):
        for r, st in p.daftar(folder):
            kind = baca.macam(r)
            if kind in ("audio", "video"):
                items.append(dict(nama=Path(r).stem, jenis=kind, status=folder, berkas=p.berkas(r, st)))
    return dict(items=items)


PAGES = {"ringkasan": brief, "agen": team, "persetujuan": proposal, "bab": chapters,
         "suara": voice, "sinema": media, "pemain": experience, "biaya": resources, "sistem": tools,
         "notifikasi": brief, "riwayat": history, "peluncuran": release}
