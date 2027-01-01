"""Periksa isi plugin sebelum push: rahasia, data pribadi, sisa Whoosh, tautan, dan frontmatter.

python tests/cek_isi.py [--riwayat]     --riwayat juga memeriksa semua commit di cabang ini dan email penulisnya
Keluar dengan kode 1 kalau ada temuan. Nilai rahasia tidak pernah dicetak.
"""
import pathlib
import re
import subprocess
import sys

sys.stdout.reconfigure(encoding="utf-8")
AKAR = pathlib.Path(__file__).resolve().parent.parent
PERINTAH = {"ide", "buat", "revisi", "rilis", "update", "rombak", "dashboard", "status", "cek", "uji"}
AWALAN = "roblox-autopilot-horor:"
POLA = {
    "token GitHub": r"\bgh[opsur]_[A-Za-z0-9]{20,}|\bgithub_pat_[A-Za-z0-9_]{20,}",
    "kunci API": r"\bsk-[A-Za-z0-9_-]{20,}|\bAKIA[0-9A-Z]{16}\b|\bAIza[0-9A-Za-z_-]{30,}|\bxox[abprs]-[A-Za-z0-9-]{10,}",
    "kuki Roblox": r"_\|WARNING:-DO-NOT-SHARE",
    "kunci privat": r"-----BEGIN [A-Z ]*PRIVATE KEY-----",
    "nilai rahasia": r"(?i)\b(?:api[_-]?key|secret|password|token)\b\s*[:=]\s*[\"'][A-Za-z0-9+/_\-]{16,}[\"']",
    "email": r"\b[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}\b",
    "folder pengguna": r"(?i)[A-Z]:[\\/]+Users[\\/]+(?!<|\{|%|\.\.\.)[A-Za-z0-9._-]+|/c/Users/[A-Za-z0-9._-]+",
}
EMAIL_BOLEH = re.compile(r"@(?:users\.)?noreply\.github\.com$|^noreply@anthropic\.com$|@(?:example\.(?:com|org)|[a-z.-]+\.invalid)$", re.I)
WHOOSH_BOLEH = {"tests/cek_isi.py"}
BESAR = 300_000
BESAR_BOLEH = {"dashboard/web/pustaka-3d.js"}  # three.js yang sudah dibundel


def git(*a):
    return subprocess.run(["git", "-C", str(AKAR), *a], capture_output=True, text=True,
                          encoding="utf-8", errors="replace", check=True).stdout


def rahasia(teks, tempat):
    for nama, pola in POLA.items():
        for m in re.finditer(pola, teks):
            if nama == "email" and EMAIL_BOLEH.search(m[0]):
                continue
            yield f"{tempat}:{teks.count(chr(10), 0, m.start()) + 1}: {nama}"


def frontmatter(teks):
    m = re.match(r"---\n(.*?)\n---\n", teks, re.S)
    return dict(b.split(": ", 1) for b in m[1].split("\n") if ": " in b) if m else None


def main():
    temuan, daftar = [], [f for f in git("ls-files", "-z", "-co", "--exclude-standard").split("\0") if f]
    skill = {p.parent.name for p in AKAR.glob("skills/*/SKILL.md")}
    for f in daftar:
        p = AKAR / f
        if not p.is_file():
            continue
        if f.startswith("skills/standar-visual/") and p.suffix.lower() in {".jpg", ".jpeg", ".png", ".webp"}:
            temuan.append(f"{f}: gambar dari game lain tidak boleh dibawa plugin")
        if p.stat().st_size > BESAR and f not in BESAR_BOLEH:
            temuan.append(f"{f}: lebih dari {BESAR // 1000} KB")
        try:
            teks = p.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            continue
        temuan += rahasia(teks, f)
        if re.search(r"(?<![\w./-])roblox-autopilot:[a-z]|[~/]\.roblox-autopilot(?!-horor)|localhost:7979", teks):
            if not f.startswith("docs/") and f != "tests/cek_isi.py":
                temuan.append(f"{f}: masih tersambung ke plugin roblox-autopilot")
        if f not in WHOOSH_BOLEH and re.search(r"whoosh", teks, re.I):
            temuan.append(f"{f}: menyebut Whoosh")
        if f.startswith(("skills/", "templat/isi/")) and "proyek.json" in teks:
            temuan.append(f"{f}: menyuruh membaca daftar game owner yang lain")
        if not f.endswith(".md"):
            continue
        polos = re.sub(r"```.*?```", "", teks, flags=re.S)
        for m in re.finditer(r"\]\((?!https?:|#|mailto:)([^)\s#]+)", polos):
            if not (p.parent / m[1]).exists():
                temuan.append(f"{f}: tautan putus {m[1]}")
        for m in re.finditer(re.escape(AWALAN) + r"([a-z0-9-]+)", teks):
            if f == "docs/LINTAS.md" and m[1] in {"horor-" + n for n in PERINTAH}:
                continue
            if m[1] not in skill | {p.stem for p in AKAR.glob("agents/*.md")}:
                temuan.append(f"{f}: skill {m[1]} tidak ada")

    for nama in sorted(skill):
        f, fm = f"skills/{nama}/SKILL.md", frontmatter((AKAR / f"skills/{nama}/SKILL.md").read_text(encoding="utf-8"))
        if not fm or fm.get("name") != nama or not fm.get("description"):
            temuan.append(f"{f}: frontmatter tidak lengkap")
        elif nama in PERINTAH and (fm.get("disable-model-invocation") != "true" or "user-invocable" in fm):
            temuan.append(f"{f}: perintah harus tampil di menu dan hanya dipanggil owner")
        elif nama not in PERINTAH and fm.get("user-invocable") != "false":
            temuan.append(f"{f}: skill pendukung harus user-invocable: false")
        if fm and nama not in PERINTAH and "allowed-tools" in fm:
            temuan.append(f"{f}: allowed-tools membuat Claude Code meminta izin setiap kali skill dimuat")
    temuan += [f"perintah {n} tidak ada" for n in PERINTAH - skill]

    if "--riwayat" in sys.argv:
        for baris in set(git("log", "HEAD", "--format=%ae%n%ce").split()):
            if not EMAIL_BOLEH.search(baris):
                temuan.append("riwayat: ada email pribadi di penulis commit")
        temuan += sorted(set(rahasia(git("log", "HEAD", "-p", "--format=%B"), "riwayat")))

    print("\n".join(temuan) if temuan else f"Bersih: {len(daftar)} berkas, {len(skill)} skill")
    return 1 if temuan else 0


if __name__ == "__main__":
    sys.exit(main())
