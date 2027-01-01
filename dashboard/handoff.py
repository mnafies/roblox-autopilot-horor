"""One local writer across opted-in projects and their shared Studio. No chat storage."""
import contextlib
import datetime
import hashlib
import json
import os
from pathlib import Path
import secrets
import sqlite3
import subprocess

import usage

PLATFORMS = ("claude", "codex")


def locate(cwd):
    here = Path(cwd).resolve()
    for root in (here, *here.parents):
        if (root / "docs/studio/STATUS.md").is_file():
            return root
        if (root / ".git").exists():
            if status(root) is not None:
                raise ValueError("Managed project missing STATUS.md")
            break
    return None


def identity(root):
    return usage.fingerprint(os.path.normcase(str(root.resolve())))


def registry(root):
    return usage.database(root).parent / "handoff.sqlite3"


@contextlib.contextmanager
def transaction(root):
    path = registry(root)
    path.parent.mkdir(parents=True, exist_ok=True)
    with contextlib.closing(sqlite3.connect(path, timeout=4)) as db, db:
        db.execute("BEGIN IMMEDIATE")
        db.execute("""CREATE TABLE IF NOT EXISTS projects (
            id TEXT PRIMARY KEY, platform TEXT, session TEXT, checkpoint TEXT, capabilities TEXT)""")
        db.execute("CREATE UNIQUE INDEX IF NOT EXISTS single_writer ON projects((1)) WHERE platform IS NOT NULL")
        yield db


def status(root, db=None):
    if db is None:
        if not registry(root).is_file():
            return None
        with contextlib.closing(sqlite3.connect(registry(root).as_uri()+"?mode=ro", uri=True)) as reader:
            return status(root, reader)
    row = db.execute("SELECT platform,session,checkpoint,capabilities FROM projects WHERE id=?", (identity(root),)).fetchone()
    if row:
        return dict(platform=row[0], bound=bool(row[1]), checkpoint=json.loads(row[2]),
                    capabilities=json.loads(row[3]) if row[3] else None)


def git(root, *args):
    result = subprocess.run(["git", "--no-optional-locks", "-C", str(root), *args],
                            capture_output=True, timeout=30)
    if result.returncode:
        raise ValueError("Git unavailable or missing initial commit")
    return result.stdout


def snapshot(root):
    if Path(os.fsdecode(git(root, "rev-parse", "--show-toplevel").strip())).resolve() != root:
        raise ValueError("Run from the game's Git root")
    head = git(root, "rev-parse", "HEAD").decode().strip()
    branch = git(root, "rev-parse", "--abbrev-ref", "HEAD").decode().strip()
    dirty = git(root, "status", "--porcelain=v1", "-z", "--untracked-files=all")
    digest = hashlib.sha256(head.encode() + branch.encode() + dirty)
    # Cover staged contents as well as working copies. Hash ignored voice WAVs too.
    digest.update(git(root, "ls-files", "-s", "-z"))
    paths = set(os.fsdecode(p) for p in git(root, "ls-files", "-z", "--cached", "--others", "--exclude-standard").split(b"\0") if p)
    for folder in ("docs/studio", "art-source", "src"):
        base = root / folder
        if base.resolve() != base:
            raise ValueError("Linked project directory")
        for parent, dirs, files in os.walk(base):
            for name in list(dirs):
                child = Path(parent) / name
                if name in ("private", "blind", "__pycache__"):
                    dirs.remove(name)
                elif child.resolve() != child:
                    raise ValueError("Linked project directory")
            paths.update((Path(parent) / f).relative_to(root).as_posix() for f in files)
    for rel in sorted(paths):
        p = root / rel
        if p.resolve() != p or root not in p.resolve().parents:
            raise ValueError("Linked project file")
        if p.is_file():
            digest.update(rel.encode("utf8") + b"\0")
            with p.open("rb") as stream:
                digest.update(hashlib.file_digest(stream, "sha256").digest())
    if git(root, "rev-parse", "HEAD").decode().strip() != head:
        raise ValueError("Commit changed during verification")
    return dict(head=head, branch=branch, dirty=bool(dirty), files=len(paths), digest=digest.hexdigest())


def inspect(root):
    current = status(root)
    snap = snapshot(root)
    saved = current and current["checkpoint"]
    return dict(owner=current, disk=snap, matches=bool(saved and snap["digest"] == saved["digest"]),
                confirmation=confirmation(current, snap))


def confirmation(current, snap):
    return usage.fingerprint(json.dumps([current, snap], sort_keys=True))[:24]


def change(root, target, stopped=None, checkpoint=False):
    """Manual takeover requires a fresh fingerprint and confirmation that workers stopped."""
    if target not in (*PLATFORMS, None):
        raise ValueError("Unknown platform")
    with transaction(root) as db:
        current = status(root, db)
        if db.execute("SELECT 1 FROM projects WHERE platform IS NOT NULL AND id<>?", (identity(root),)).fetchone():
            raise ValueError("Another local project owns Studio. Release it first.")
        snap = snapshot(root)
        if target is None and (not current or not current["platform"]):
            raise ValueError("No writer")
        if checkpoint:
            if not current or current["platform"] != target:
                raise ValueError("Only current platform may checkpoint")
        elif current and (current["platform"] or current["checkpoint"]["digest"] != snap["digest"]):
            if stopped != confirmation(current, snap):
                raise ValueError("Stop old workers, inspect changes, then confirm current fingerprint")
        if stopped and stopped != confirmation(current, snap):
            raise ValueError("Project changed since inspection")
        if snapshot(root) != snap:
            raise ValueError("Files changed during handoff")
        snap.update(generation=secrets.token_hex(8), time=datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="seconds"),
                    previous=current["platform"] if current else None)
        if checkpoint:
            db.execute("UPDATE projects SET checkpoint=? WHERE id=?", (json.dumps(snap), identity(root)))
        else:
            db.execute("INSERT OR REPLACE INTO projects VALUES (?,?,NULL,?,NULL)",
                       (identity(root), target, json.dumps(snap)))
        return snap


def bind(root, platform, session):
    """Called by the trusted host hook before tools, including edits and MCP."""
    if not registry(root).exists():
        return False
    with transaction(root) as db:
        row = db.execute("SELECT platform,session,checkpoint FROM projects WHERE id=?", (identity(root),)).fetchone()
        if not row:
            if db.execute("SELECT 1 FROM projects WHERE platform IS NOT NULL").fetchone():
                raise ValueError("Another local game owns Studio")
            return False
        key = usage.fingerprint(session)
        if not session or row[0] != platform or row[1] not in (None, key):
            raise ValueError("Writer conflict. Stop work and inspect handoff from a separate terminal.")
        if not row[1]:
            if snapshot(root)["digest"] != json.loads(row[2])["digest"]:
                raise ValueError("Disk changed after transfer. Inspect before resuming.")
            db.execute("UPDATE projects SET session=? WHERE id=?", (key, identity(root)))
        return True
