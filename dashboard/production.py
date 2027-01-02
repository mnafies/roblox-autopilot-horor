"""Route one production batch. BACKLOG and evidence remain authoritative."""
import ctypes
from pathlib import Path
import re

KIT = Path(__file__).resolve().parents[1] / "kit/SPEK.md"
PROFILES = {
    "dialogue": ("Modul client", "Modul server", "Bahasa dan narasi", "Modul horor", "9."),
    "monster": ("Modul server", "Modul client", "Modul horor", "2.", "7."),
    "save": ("Modul server", "1.", "2."),
    "hud": ("Modul client", "Bahasa dan narasi", "3.", "4.", "5."),
}


def context(profile):
    """Select whole sections by heading. Fall back to the full spec after an upstream rename."""
    text = KIT.read_text("utf8")
    if profile not in PROFILES:
        return text
    keep = ("Siapa memiliki", "Yang diisi", "Keputusan", "Menguji", "Belum diuji", "Aturan rincinya",
            *PROFILES[profile])
    sections = re.split(r"(?m)(?=^#{2,3} )", text)
    titles = [s.split("\n", 1)[0].lstrip("# ") for s in sections]
    if any(not any(t.startswith(key) for t in titles) for key in keep):
        return text
    return "".join(s for t, s in zip(titles, sections) if t == titles[0] or t.startswith(keep))


def available_mb():
    if not hasattr(ctypes, "windll"):
        return None
    status = (ctypes.c_ulonglong * 8)()
    status[0] = ctypes.sizeof(status)
    if ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(status)):
        return status[2] // 2**20
    return None


def capacity(config, totals, free):
    cap = config.get("parallel", 3)
    reasons = []
    if free is not None and free < 2048:
        cap = min(cap, 1)
        reasons.append("RAM < 2 GiB")
    for unit in ("tokens", "idr"):
        limit = config.get("monthly_" + unit, 0)
        if not limit:
            continue
        if unit == "tokens":
            used = totals["observed_tokens"]
            if totals["skipped_records"]:
                used = None
        else:
            used = totals["reported_spend_idr"]
            # The manual total includes invoices. Do not count API spend twice.
            if used is not None:
                used = max(used, totals["estimated_api_idr"] or 0)
        reserve = config.get("reserve_" + unit, 0)
        if used is None or not reserve:
            cap = 0
            reasons.append(unit + ": missing usage or reserve")
        else:
            cap = min(cap, max(0, (limit - used) // reserve))
            if used * 5 >= limit * 4:
                cap = min(cap, 1)
            reasons.append(f"{unit}: {used}/{limit}, reserve {reserve}")
    return cap, reasons


def route(row):
    """Only explicit, mechanical, non-code jobs can use the lighter model."""
    profile = row.get("profil", "")
    reviewer = row["pemeriksa"]
    access = row["akses"].lower().replace("\\", "/")
    if profile in PROFILES:
        reviewer = "roblox-qa"
    simple = (all(p.strip().startswith("art-source/export/") or p.strip() == "art-source/export"
                  for p in access.split(",")) and profile in ("rename", "export") and reviewer == "roblox-peninjau"
              and not re.search(r"src/|studio|\.luau|suara|voice|dialog|audio|monster|\.csv", access))
    return reviewer, "sonnet" if simple else "inherit"


def resume(project, row):
    key = row["nomor"]
    reviewer, model = route(row)
    report_dir = f"docs/studio/bukti/{key}/"
    prefix = "qa" if reviewer == "roblox-qa" else "tinjau"
    first = project.teks(report_dir + prefix + "-1.md")
    second = project.teks(report_dir + prefix + "-2.md")
    report = project.teks(report_dir + "laporan.md")
    step, role = "build", "roblox-pembuat"
    if first or second:
        # Only a director can accept a review, open repairs or close a task.
        step, role = "reconcile", None
        if (first and not second and re.search(r"(?mi)^Hasil: *TIDAK LULUS\s*$", first)
                and re.search(r"(?mi)^#+ Perbaikan putaran 1\s*$", report)):
            step, role, model = "review2", reviewer, "inherit"
    elif report:
        if all(re.search(rf"(?m)^{field}: *\S", report) for field in ("Dibuat", "Berkas", "Dicoba", "Belum diuji")):
            step, role = "review", reviewer
        else:
            step, role = "reconcile", None
    return {"step": step, "agent": role, "model": model if role else None,
            "kit": row.get("profil") if row.get("profil") in PROFILES else "full"}


def schedule(project, rows, plan, db, config, totals, free):
    cap, reasons = capacity(config, totals, free)
    active = plan["lanjut"]
    by_id = {r["nomor"]: r for r in rows}
    claims = dict(db.execute("SELECT task, step FROM claims")) if db else {}
    actions = {}
    keys = active + plan["baru"]
    pending = {k: resume(project, by_id[k]) for k in keys}
    # Existing claims consume slots first. Prefer outstanding reviews to fresh work.
    def priority(k):
        if k not in active:
            return 3
        if claims.get(k) == pending[k]["step"]:
            return 0
        return 1 if pending[k]["step"].startswith("review") else 2

    studio = None
    for i, key in enumerate(sorted(keys, key=priority)):
        action = pending[key]
        access = by_id[key]["akses"].lower().replace("\\", "/")
        needs_studio = (action["agent"] == "roblox-qa" or
                        re.search(r"(?:^|,\s*)(?:studio|src)(?:/|,|$)|cerita\.csv|theme\.json|pasang\.py", access))
        if claims.get(key) == action["step"]:
            if needs_studio:
                studio = key
            action = {"step": "claimed", "agent": None}
        elif action["agent"] and (i >= cap or (needs_studio and studio)):
            plan["tunda"][key] = "capacity" if i >= cap else "Studio: " + studio
            action = {"step": "paused", "agent": None}
        elif needs_studio:
            studio = key
        actions[key] = action
    plan["baru"] = [k for k in plan["baru"] if actions[k]["agent"]]
    return dict(plan, actions=actions, capacity=cap, free_mb=free, reasons=reasons,
                observed_tokens=totals["observed_tokens"], estimated_api_idr=totals["estimated_api_idr"])
