"""Hook Claude Code: mencatat kejadian terakhir di satu proyek game, untuk dashboard. Tidak memakai token.

Aktivitas memuat jenis kejadian, nama alat, dan waktu. Penghitung terpisah membaca metadata pemakaian. Isi pesan, perintah, dan berkas tidak pernah disimpan.
Catatannya di ~/.roblox-autopilot-horor/aktivitas/<id>.json, bukan di proyek, jadi tidak pernah masuk Git.
Proyek yang tidak terdaftar di dashboard dilewati. Skrip ini tidak pernah menggagalkan pekerjaan agent.
SessionEnd sengaja tidak dipakai: Claude Code hanya memberinya 1,5 detik, lalu menampilkan galat kalau komputer sibuk.
"""
import contextlib
import datetime
import json
import os
import sys
from pathlib import Path

RUMAH = os.path.join(os.path.expanduser("~"), ".roblox-autopilot-horor")
BERTANYA = {"AskUserQuestion": "Agent bertanya kepadamu.", "ExitPlanMode": "Agent menunggu persetujuan rencananya."}


def proyek(d):
    """Proyek terdaftar yang berisi folder kerja sesi ini."""
    with open(os.path.join(RUMAH, "proyek.json"), encoding="utf-8-sig") as f:
        semua = json.load(f)["proyek"]
    for tempat in (d.get("cwd"), os.environ.get("CLAUDE_PROJECT_DIR")):
        if tempat:
            sini = os.path.normcase(os.path.realpath(tempat))
            cocok = [p for p in semua if (sini + os.sep).startswith(os.path.normcase(os.path.realpath(p["folder"])).rstrip(os.sep) + os.sep)]
            if cocok:
                return max(cocok, key=lambda p: len(p["folder"]))
    return None


def susun(d, lama, waktu):
    jenis, alat = d.get("hook_event_name"), str(d.get("tool_name") or "")[:80]
    pelaku = f"{d.get('session_id', '')}/{d.get('agent_id') or ''}"
    menunggu = lama.get("menunggu")
    tanya = None
    if jenis == "PreToolUse" and alat in BERTANYA:
        kejadian = tanya = BERTANYA[alat]
    elif jenis == "PermissionRequest":
        kejadian = tanya = BERTANYA.get(alat) or f"Agent meminta izin memakai {alat}."
    elif jenis == "Notification" and d.get("notification_type") == "idle_prompt":
        kejadian = tanya = "Agent sudah berhenti dan menunggu pesanmu."
    elif jenis == "PostToolUse":
        kejadian = f"agent memakai {alat}"
        # Agent lain yang masih bekerja tidak berarti pertanyaannya sudah dijawab.
        if menunggu and menunggu.get("pelaku") == pelaku:
            menunggu = None
    elif jenis in ("UserPromptSubmit", "SessionStart", "Stop"):
        kejadian = {"UserPromptSubmit": "kamu mengirim pesan", "SessionStart": "sesi Claude Code dibuka",
                    "Stop": "agent selesai menjawab"}[jenis]
        menunggu = None
    else:
        return None
    if tanya:
        # Satu pertanyaan bisa memicu dua kejadian. Yang pertama menentukan sejak kapan.
        sama = menunggu and menunggu.get("pelaku") == pelaku and menunggu.get("pesan") == tanya
        menunggu = menunggu if sama else {"pesan": tanya, "sejak": waktu, "pelaku": pelaku}
        kejadian = tanya[0].lower() + tanya[1:].rstrip(".")
    return {"waktu": waktu, "kejadian": kejadian, "menunggu": menunggu}


def main():
    waktu = datetime.datetime.now().astimezone().isoformat(timespec="milliseconds")
    d = json.loads(sys.stdin.buffer.read().decode("utf-8"))
    project = proyek(d)
    if not project:
        return
    id_proyek = project["id"]
    if d.get("hook_event_name") in ("Stop", "SubagentStop", "PostToolUse") and d.get("transcript_path"):
        sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "dashboard"))
        try:
            import usage
            root = project["folder"]
            with contextlib.closing(usage.connect(root)) as db:
                usage.ingest(db, d, usage.policy(root).get("billing", "unknown"))
        except Exception:
            # An unavailable transcript must never swallow the normal activity signal.
            pass
    p = os.path.join(RUMAH, "aktivitas", f"{id_proyek}.json")
    try:
        with open(p, encoding="utf-8") as f:
            lama = json.load(f)
    except (OSError, ValueError):
        lama = {}
    if str(lama.get("waktu", "")) > waktu:
        return  # hook berjalan bersamaan, dan yang lebih baru sudah tercatat
    baru = susun(d, lama, waktu)
    if not baru:
        return
    os.makedirs(os.path.dirname(p), exist_ok=True)
    sementara = f"{p}.{os.getpid()}.tmp"
    try:
        with open(sementara, "w", encoding="utf-8") as f:
            json.dump(baru, f, ensure_ascii=False)
        os.replace(sementara, p)
    finally:
        if os.path.exists(sementara):
            os.remove(sementara)


if __name__ == "__main__":
    try:
        main()
    except Exception:
        pass
