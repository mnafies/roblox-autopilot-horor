"""Local usage counters only. No credentials, transcript text, or provider calls."""
import datetime as dt
import hashlib
import json
import os
from pathlib import Path
import re
import sqlite3

COUNTERS = ("input_tokens", "output_tokens", "cache_read_input_tokens", "cache_creation_input_tokens")
BILLING = ("unknown", "subscription", "api")


def fingerprint(value):
    return hashlib.sha256(value.encode()).hexdigest()


def database(root):
    name = fingerprint(os.path.normcase(str(Path(root).resolve())))
    return Path.home() / ".roblox-autopilot-horor" / "usage" / (name + ".sqlite3")


def connect(root):
    path = database(root)
    path.parent.mkdir(parents=True, exist_ok=True)
    db = sqlite3.connect(path, timeout=3)
    db.executescript("""
        CREATE TABLE IF NOT EXISTS offsets (source TEXT PRIMARY KEY, pos INTEGER, anchor TEXT, gaps INTEGER, checked_month TEXT);
        CREATE TABLE IF NOT EXISTS calls (id TEXT PRIMARY KEY, month TEXT, billing TEXT, model TEXT,
            role TEXT, uncached INTEGER, generated INTEGER, hits INTEGER, writes INTEGER);
        CREATE INDEX IF NOT EXISTS by_month ON calls(month);
        CREATE TABLE IF NOT EXISTS days (id TEXT PRIMARY KEY, day TEXT);
        CREATE TABLE IF NOT EXISTS controls (id INTEGER PRIMARY KEY CHECK(id=1), paused INTEGER, priority TEXT, revision INTEGER);
        CREATE TABLE IF NOT EXISTS decisions (seq INTEGER PRIMARY KEY, stamp TEXT, action TEXT, target TEXT, version TEXT);
        CREATE TABLE IF NOT EXISTS operator (id INTEGER PRIMARY KEY CHECK(id=1), digest TEXT, expires INTEGER);
        CREATE TABLE IF NOT EXISTS claims (task TEXT PRIMARY KEY, step TEXT, stamp TEXT);
    """)
    # Old ledgers contain Claude rows only. Serialize the one-time migration.
    with db:
        db.execute("BEGIN IMMEDIATE")
        if "platform" not in {r[1] for r in db.execute("PRAGMA table_info(calls)")}:
            db.execute("ALTER TABLE calls ADD COLUMN platform TEXT NOT NULL DEFAULT 'claude'")
    return db


def policy(root):
    path = Path(root) / "docs/studio/EFISIENSI.json"
    if Path(root).resolve() not in path.resolve().parents:
        raise ValueError("policy outside project")
    data = json.loads(path.read_text("utf-8-sig")) if path.exists() else {}
    if not isinstance(data, dict) or data.get("billing", "unknown") not in BILLING:
        raise ValueError("billing")
    codex = data.get("codex", {})
    if (not isinstance(codex, dict) or set(codex) - {"billing", "monthly_tokens", "reserve_tokens", "idr_per_million"}
            or codex.get("billing", "unknown") not in BILLING):
        raise ValueError("codex")
    for name in ("monthly_tokens", "reserve_tokens"):
        if type(codex.get(name, 0)) is not int or codex.get(name, 0) < 0:
            raise ValueError(name)
    allowed = {"codex", "monthly_tokens", "monthly_idr", "spent_idr", "reserve_tokens", "reserve_idr",
               "parallel", "idr_per_million", "billing", "spent_month"}
    if set(data) - allowed:
        raise ValueError("unknown EFISIENSI.json field")
    for key in ("monthly_tokens", "monthly_idr", "spent_idr", "reserve_tokens", "reserve_idr", "parallel"):
        n = data.get(key, 0)
        if type(n) is not int or n < 0:
            raise ValueError(key)
    if data.get("parallel", 3) not in (1, 2, 3):
        raise ValueError("parallel")
    prices = data.get("idr_per_million", {})
    if not isinstance(prices, dict):
        raise ValueError("idr_per_million")
    other = codex.get("idr_per_million", {})
    if not isinstance(other, dict):
        raise ValueError("codex.idr_per_million")
    for rates in [*prices.values(), *other.values()]:
        if not isinstance(rates, list) or len(rates) != 4 or any(type(x) is not int or x < 0 for x in rates):
            raise ValueError("idr_per_million")
    return data


def month():
    return dt.datetime.now(dt.timezone.utc).strftime("%Y-%m")


def record(db, event, billing, role):
    if event.get("type") != "assistant":
        return
    message = event["message"]
    model = message["model"]
    if model == "<synthetic>":
        return
    raw = message["usage"]
    key = message["id"]
    if not isinstance(key, str) or not key or not re.fullmatch(r"[\w.:/-]{1,128}", model):
        raise ValueError("message")
    tokens = [raw[k] if k in COUNTERS[:2] else raw.get(k, 0) for k in COUNTERS]
    if any(type(n) is not int or n < 0 or n > 10**10 for n in tokens):
        raise ValueError("usage")
    date = dt.datetime.fromisoformat(event["timestamp"].replace("Z", "+00:00"))
    period = date.astimezone(dt.timezone.utc).strftime("%Y-%m")
    # One API response may be split across many assistant content blocks.
    db.execute("""INSERT INTO calls VALUES (?,?,?,?,?,?,?,?,?,'claude')
        ON CONFLICT(id) DO UPDATE SET
        uncached=max(uncached,excluded.uncached), generated=max(generated,excluded.generated),
        hits=max(hits,excluded.hits), writes=max(writes,excluded.writes)""",
               (fingerprint(key), period, billing, model, role, *tokens))
    db.execute("INSERT OR IGNORE INTO days VALUES (?,?)",
               (fingerprint(key), date.astimezone(dt.timezone.utc).date().isoformat()))


def ingest(db, event, billing):
    """Only the session identified by the hook. Re-read a partial tail next time."""
    base = (Path(os.environ.get("CLAUDE_CONFIG_DIR") or Path.home() / ".claude") / "projects").resolve()
    main = Path(event["transcript_path"]).expanduser().resolve()
    sid = event["session_id"]
    if main.parent.parent != base or main.name != sid + ".jsonl":
        raise ValueError("transcript_path")
    path, role = main, "director"
    if event["hook_event_name"] == "SubagentStop":
        path = Path(event["agent_transcript_path"]).expanduser().resolve()
        if path.parent != main.parent / sid / "subagents" or path.name != "agent-" + event["agent_id"] + ".jsonl":
            raise ValueError("agent_transcript_path")
        name = event.get("agent_type", "").split(":")[-1]
        role = name if name in ("roblox-qa", "roblox-pembuat", "roblox-peninjau") else "subagent"
    source = fingerprint(str(path))
    with path.open("rb") as stream, db:
        db.execute("BEGIN IMMEDIATE")
        pos, anchor, gaps, checked = db.execute(
            "SELECT pos,anchor,gaps,checked_month FROM offsets WHERE source=?", (source,)
        ).fetchone() or (0, "", 0, None)
        if checked != month():
            gaps = 0
        stream.seek(max(0, pos - 128))
        if pos and hashlib.sha256(stream.read(min(pos, 128))).hexdigest() != anchor:
            pos, gaps = 0, 0
        stream.seek(pos)
        for line in stream:
            if not line.endswith(b"\n"):
                break
            try:
                record(db, json.loads(line), billing, role)
            except (ValueError, TypeError, KeyError, AttributeError, OverflowError):
                gaps += 1
            pos = stream.tell()
        stream.seek(max(0, pos - 128))
        anchor = hashlib.sha256(stream.read(min(pos, 128))).hexdigest()
        db.execute("INSERT OR REPLACE INTO offsets VALUES (?,?,?,?,?)", (source, pos, anchor, gaps, month()))


def codex_stream(db, events, run, model, billing, period, day=None):
    """Import an explicitly supplied codex exec --json stream, never the text of items."""
    if (not re.fullmatch(r"[\w.-]{1,100}", run) or not re.fullmatch(r"[\w./:-]{1,128}", model)
            or not re.fullmatch(r"\d{4}-(0[1-9]|1[012])", period) or billing not in BILLING):
        raise ValueError("Invalid run metadata")
    if day and (not day.startswith(period + "-") or dt.date.fromisoformat(day).isoformat() != day):
        raise ValueError("Invalid UTC day")
    thread, turns = None, 0
    with db:
        db.execute("BEGIN IMMEDIATE")
        for raw in events:
            item = json.loads(raw)
            if item["type"] == "thread.started":
                if thread or not item.get("thread_id"):
                    raise ValueError("One thread per import")
                thread = item["thread_id"]
            if item["type"] != "turn.completed":
                continue
            if not thread:
                raise ValueError("Missing thread.started")
            info = item["usage"]
            total, hits, output = [info[k] for k in ("input_tokens", "cached_input_tokens", "output_tokens")]
            if any(type(n) is not int or not 0 <= n <= 10**10 for n in (total,hits,output)) or hits > total:
                raise ValueError("Invalid Codex counters")
            turns += 1
            key = fingerprint(json.dumps(["codex", thread, run, turns]))
            values = (key, period, billing, model, "exec", total-hits, output, hits, 0, "codex")
            db.execute("INSERT OR IGNORE INTO calls VALUES (?,?,?,?,?,?,?,?,?,?)", values)
            if db.execute("SELECT * FROM calls WHERE id=?", (key,)).fetchone() != values:
                raise ValueError("Conflicting run ID")
            if day:
                db.execute("INSERT OR IGNORE INTO days VALUES (?,?)", (key, day))
                if db.execute("SELECT day FROM days WHERE id=?", (key,)).fetchone()[0] != day:
                    raise ValueError("Conflicting day")
        if not turns:
            raise ValueError("No completed turns")
    return turns


def controls(db):
    row = db and db.execute("SELECT paused,priority,revision FROM controls WHERE id=1").fetchone()
    return dict(paused=bool(row and row[0]), priority=row[1] if row else "", revision=row[2] if row else 0)


def summary(db, config, platform="claude"):
    period = month()
    limits = config if platform == "claude" else config.get("codex", {})
    result = {"monthly_tokens": limits.get("monthly_tokens", 0), "monthly_idr": config.get("monthly_idr", 0),
              "platform": platform, "by_platform": {"claude": None, "codex": None}, "utc_month": period, "observed_tokens": None, "groups": [], "estimated_api_idr": None,
              "skipped_records": 0, "reported_spend_idr": None}
    if config.get("spent_month") == period:
        result["reported_spend_idr"] = config.get("spent_idr")
    if db is None:
        return result
    result["skipped_records"] = db.execute("SELECT coalesce(sum(gaps),0) FROM offsets WHERE checked_month=?", (period,)).fetchone()[0]
    charges, priced = [], True
    # The read-only dashboard can see a 0.6 ledger before the first write migrates it.
    legacy = "platform" not in {r[1] for r in db.execute("PRAGMA table_info(calls)")}
    source = "'claude'" if legacy else "platform"
    for host, billing, model, role, count, *values in db.execute(f"""
            SELECT {source},billing,model,role,count(*),sum(uncached),sum(generated),sum(hits),sum(writes)
            FROM calls WHERE month=? GROUP BY 1,2,3,4""", (period,)):
        result["groups"].append(dict(platform=host, billing=billing, model=model, role=role, requests=count,
                                     **dict(zip(COUNTERS, values))))
        if host == "codex":
            result["groups"][-1]["cache_creation_input_tokens"] = None
        result["by_platform"][host] = (result["by_platform"][host] or 0) + sum(values)
        result["observed_tokens"] = result["by_platform"][platform]
        if billing == "api":
            provider = config if host == "claude" else config.get("codex", {})
            rates = provider.get("idr_per_million", {}).get(model)
            if rates is None:
                priced = False
            else:
                charges.append(sum(n * rate for n, rate in zip(values, rates)))
    if platform == "codex":
        result["skipped_records"] = 0
    if charges and priced:
        result["estimated_api_idr"] = (sum(charges) + 999999) // 1000000
    return result
