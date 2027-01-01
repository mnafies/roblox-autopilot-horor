"""Suara tokoh dan efek suara horor, dibuat gratis di komputer sendiri. Hanya Windows 64-bit dengan kartu grafis Vulkan.

python suara.py pasang     unduh mesin dan modelnya sekali (sekitar 8,4 GB), lalu cocokkan sidik jarinya. Bisa dilanjutkan kalau terputus
python suara.py cek        sudah lengkap atau belum, tanpa mengubah apa pun
python suara.py mcp        server MCP lewat stdin dan stdout. Dijalankan Claude Code dari plugin.json

Setelah dipasang tidak memakai internet, akun, atau kunci. Hanya membaca dan menulis .wav di dalam folder game, dan tidak pernah menimpa.
Semua pekerjaan antre satu per satu, karena satu kartu grafis hanya muat satu model.
"""
import array
import contextlib
import ctypes
import datetime
import difflib
import hashlib
import json
import math
import os
import pathlib
import queue
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import time
import wave
import zipfile

DATA = pathlib.Path.home() / ".roblox-autopilot-horor" / "suara"
AKAR = pathlib.Path(os.environ.get("CLAUDE_PROJECT_DIR") or os.getcwd()).resolve()
HF = "https://huggingface.co/audio-cpp/audio.cpp-gguf/resolve/0dc9c9307387635eb7731ae879671026c6994824/"
MESIN = ("mesin-0.9.9.zip", 59411087, "99e8a05111441e504b9c3df7a4f8c4a3d79abc3fd2c4ea14e50d09e11718295f",
         "https://github.com/0xShug0/audio.cpp/releases/download/v0.9.9/audio-v0.9.9-bin-windows-x64-vulkan-portable.zip")
MODEL = {
    "ucapan": ("voxcpm2-q8_0.gguf", 2955007488, "8df1faf274e1bdeedef1fd9ddd6aba6632536f66f2e080991d2352af35ceef72", HF + "VoxCPM2-GGUF/voxcpm2-q8_0.gguf"),
    "efek": ("moss-soundeffect-v2-q8_0.gguf", 4001175520, "99feab80176e5fdd178aa005fa5e4079f8f6a8c45e576b8c4b48f26981ce63a1",
             HF + "MOSS-SoundEffect-v2-GGUF/moss-soundeffect-v2-q8_0.gguf"),
    "bersih": ("mossformer2-se-48k-f32.gguf", 221204900, "5bf9c8bfc1b08a0c7a655a3cbd408967f0c807ad8cab3a3365cad5b8f743246c",
               HF + "MossFormer2-GGUF/mossformer2-se-48k-f32.gguf"),
    "dengar": ("qwen3-asr-0.6b-q8_0.gguf", 1151279968, "5c53bbb9a6b2ade85c16c290c560658ca18b78a23c323378528f1f945683fcbe",
               HF + "Qwen3-ASR-0.6B-GGUF/qwen3-asr-0.6b-q8_0.gguf"),
}
ASAL = {"id": "native Indonesian from Jakarta with a natural everyday Jakarta Indonesian accent", "en": "natural native English speaker"}
LEMAH = {
    "sedang": "utterly exhausted and weak, trembling with fear, slow faltering speech, short shaky breaths, low energy",
    "parah": "barely able to speak, drained of all strength, terrified, trembling shaky voice, heavy ragged breathing between words, very slow, long pauses, on the verge of tears",
}
CERIA = re.compile(r"\b(cheer\w*|happ\w+|joy\w*|excit\w+|laugh\w*|giggl\w+|upbeat|playful\w*|energetic\w*|enthusias\w+|ceria\w*|gembira|riang|bahagia|semangat|bersemangat|tertawa|tawa|lucu)\b", re.I)
BISIK = re.compile(r"\b(whisper\w*|berbisik|bisik\w*)\b", re.I)
BENIH = (7, 21, 58, 33)
CEPAT = 1.9  # kata per detik. Yang disetujui owner 1,3-1,5, dan yang dinilainya kurang lemas 2,1
SISA_MEMORI = 0.6  # GB. Di bawah ini lima detik berturut-turut, pekerjaannya dihentikan supaya aplikasi lain tidak ikut mati


class Salah(Exception):
    """Kesalahan yang dijelaskan ke agent."""


# ---------- pemasangan ----------

def exe():
    return next((DATA / "mesin-0.9.9").rglob("audiocpp_cli.exe"), None)


def kurang():
    daftar = [n for n, (f, besar, _, _) in MODEL.items() if not (DATA / "model" / f).is_file() or (DATA / "model" / f).stat().st_size != besar]
    return (["mesin"] if not exe() else []) + daftar


def sidik(f):
    h = hashlib.sha256()
    with open(f, "rb") as b:
        for potong in iter(lambda: b.read(1 << 22), b""):
            h.update(potong)
    return h.hexdigest()


def unduh(tujuan, besar, hash_, url):
    if tujuan.is_file() and tujuan.stat().st_size == besar and sidik(tujuan) == hash_:
        return print(f"  {tujuan.name}: sudah ada dan cocok")
    tujuan.parent.mkdir(parents=True, exist_ok=True)
    bagian = tujuan.with_name(tujuan.name + ".bagian")
    if bagian.is_file() and bagian.stat().st_size > besar:
        bagian.unlink()
    if not bagian.is_file() or bagian.stat().st_size < besar:
        print(f"  {tujuan.name}: mengunduh {besar / 1e9:.2f} GB", flush=True)
        if subprocess.run(["curl.exe", "-fL", "--retry", "5", "--no-progress-meter", "-C", "-", "-o", str(bagian), url]).returncode:
            raise Salah(f"unduhan {tujuan.name} terputus. Jalankan perintah yang sama lagi, nanti dilanjutkan.")
    if sidik(bagian) != hash_:
        bagian.unlink()
        raise Salah(f"{tujuan.name} tidak sama dengan yang sudah diperiksa, jadi dibuang. Coba sekali lagi. Kalau tetap sama, jangan dipakai.")
    bagian.replace(tujuan)
    print(f"  {tujuan.name}: selesai dan cocok")


def pasang():
    if os.name != "nt":
        raise Salah("hanya untuk Windows")
    DATA.mkdir(parents=True, exist_ok=True)
    butuh = sum(b for n, (f, b, _, _) in MODEL.items() if n in kurang()) + 3e9
    if shutil.disk_usage(DATA).free < butuh:
        raise Salah(f"butuh ruang kosong {butuh / 1e9:.0f} GB di disk tempat {DATA}")
    if not exe():
        unduh(DATA / MESIN[0], *MESIN[1:])
        sementara = pathlib.Path(tempfile.mkdtemp(dir=DATA))
        with zipfile.ZipFile(DATA / MESIN[0]) as z:
            z.extractall(sementara)
        sementara.replace(DATA / "mesin-0.9.9")
        (DATA / MESIN[0]).unlink()
    for f, *sisa in MODEL.values():
        unduh(DATA / "model" / f, *sisa)
    print("Siap. Buka sesi Claude Code baru kalau alat `suara` belum muncul.")


# ---------- gelombang suara ----------

def baca(f):
    try:
        with wave.open(str(f)) as w:
            lebar, kanal, isi = w.getsampwidth(), w.getnchannels(), w.readframes(w.getnframes())
            if lebar not in (2, 3):
                raise Salah(f"{f.name}: harus WAV 16-bit atau 24-bit")
            if lebar == 3:  # cukup dua bita teratas dari tiap sampel
                dua = bytearray(len(isi) // 3 * 2)
                dua[::2], dua[1::2] = isi[1::3], isi[2::3]
                isi = bytes(dua)
            return array.array("h", isi)[::kanal], w.getframerate()
    except (wave.Error, EOFError) as e:
        raise Salah(f"{f.name} bukan WAV yang bisa dibaca: {e}")


def tulis(f, a, r):
    with wave.open(str(f), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(r)
        w.writeframes(array.array("h", (max(-32767, min(32767, round(x))) for x in a)).tobytes())


def keras(a, n):
    """Kerasnya tiap n sampel, dalam dB."""
    return [10 * math.log10(sum(x * x for x in a[i:i + n]) / n / 32768 ** 2 + 1e-12) for i in range(0, len(a) - n + 1, n)]


def persen(nilai, p):
    u = sorted(nilai)
    return u[min(len(u) - 1, int(len(u) * p))]


def tanpa_dengung(a, r, batas=70):
    """Buang getaran di bawah 70 Hz, yang tidak terdengar tetapi memakan volume."""
    w = 2 * math.pi * batas / r
    c, s = math.cos(w), math.sin(w) / math.sqrt(2)
    b0, b1, a1, a2 = (1 + c) / 2 / (1 + s), -(1 + c) / (1 + s), -2 * c / (1 + s), (1 - s) / (1 + s)
    keluar, x1, x2, y1, y2 = [], 0, 0, 0, 0
    for x in a:
        y = b0 * (x + x2) + b1 * x1 - a1 * y1 - a2 * y2
        x2, x1, y2, y1 = x1, x, y1, y
        keluar.append(y)
    return keluar


def rapikan(a, r, ucapan):
    """Sunyi di ujung dipotong, desis di jeda diturunkan (hanya ucapan), lalu kerasnya disamakan."""
    if r < 12000 or len(a) < r // 5:
        raise Salah("WAV harus minimal 12 kHz dan 0,2 detik")
    a, n = tanpa_dengung(a, r), r // 100
    db = keras(a, n)
    if len(db) < 20 or max(db) < -65:
        raise Salah("hasilnya hampir kosong. Ulangi dengan benih lain.")
    acuan = persen(db, .9)
    isi = [i for i, d in enumerate(db) if d > acuan - 32]
    awal, akhir = max(0, isi[0] - (8 if ucapan else 2)), min(len(db), isi[-1] + (30 if ucapan else 40))
    if ucapan:
        turun = [max(-24, min(0, d - (acuan - 34))) for d in db]
        buka = [max(turun[max(0, i - 3):i + 4]) for i in range(len(db))]
        halus = [sum(buka[max(0, i - 4):i + 5]) / len(buka[max(0, i - 4):i + 5]) for i in range(len(db))] + [-24]
        for i in range(len(db)):
            g, tambah = 10 ** (halus[i] / 20), (10 ** (halus[i + 1] / 20) - 10 ** (halus[i] / 20)) / n
            for k in range(n):
                a[i * n + k] *= g + tambah * k
    a = a[awal * n:akhir * n]
    naik = min(10 ** ((-18 - acuan) / 20), .89 * 32767 / max(1, max(map(abs, a))))
    masuk, keluar = r // 200, r // 50
    return [x * naik * min(1, i / masuk, (len(a) - 1 - i) / keluar) for i, x in enumerate(a)]


def ukur(a, r):
    if r < 12000 or len(a) < r // 10:
        raise Salah("WAV harus minimal 12 kHz dan 0,1 detik")
    n = r // 50
    db = keras(a, n)
    acuan = persen(db, .9)
    hasil = {"detik": round(len(a) / r, 2), "puncak_dB": round(20 * math.log10(max(1, max(map(abs, a))) / 32768), 1),
             "jeda_persen": round(100 * sum(d < acuan - 24 for d in db) / len(db)), "jarak_ke_desis_dB": round(acuan - persen(db, .05))}
    s, rr = a[::r // 12000], r // (r // 12000)
    m, nada = rr // 25, []
    for awal in range(0, len(s) - 2 * m, m):
        b = s[awal:awal + 2 * m]
        daya = sum(x * x for x in b[:m])
        if 10 * math.log10(daya / m / 32768 ** 2 + 1e-12) < acuan - 10:
            continue
        mirip = [sum(b[k] * b[k + g] for k in range(m)) for g in range(rr // 400, rr // 70)]
        if max(mirip) > .5 * daya:
            i = next(i for i, x in enumerate(mirip) if x > .9 * max(mirip))  # puncak pertama, supaya tidak terbaca satu oktaf lebih rendah
            while i + 1 < len(mirip) and mirip[i + 1] > mirip[i]:
                i += 1
            nada.append(rr / (rr // 400 + i))
    hasil["nada_Hz"] = round(persen(nada, .5)) if nada else None
    return hasil


# ---------- mesin ----------

class Memori(ctypes.Structure):
    _fields_ = [("besar", ctypes.c_ulong), ("pakai", ctypes.c_ulong)] + [(x, ctypes.c_ulonglong) for x in ("fisik", "fisik_bebas", "batas", "bebas", "c", "d", "e")]


def memori_bebas():
    m = Memori()
    m.besar = ctypes.sizeof(m)
    ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(m))
    return m.bebas / 2 ** 30


@contextlib.contextmanager
def giliran():
    """Sesi Claude Code lain bisa memakai alat yang sama. Yang datang belakangan menunggu."""
    import msvcrt
    with open(DATA / "giliran.kunci", "a+b") as f:
        while True:
            try:
                f.seek(0)
                msvcrt.locking(f.fileno(), msvcrt.LK_NBLCK, 1)
                break
            except OSError:
                time.sleep(2)
        try:
            yield
        finally:
            f.seek(0)
            msvcrt.locking(f.fileno(), msvcrt.LK_UNLCK, 1)


proses = None
tutup = threading.Event()


def jalankan(jenis, tambahan, batas):
    """Jalankan mesinnya sekali. Mengembalikan catatannya."""
    global proses
    tugas, keluarga, alat = {"ucapan": ("tts", "voxcpm2", "vulkan"), "tiru": ("clon", "voxcpm2", "vulkan"), "efek": ("gen", "moss_soundeffect", "vulkan"),
                             "bersih": ("s2s", "mossformer2", "cpu"), "dengar": ("asr", "qwen3_asr", "cpu")}[jenis]
    model = DATA / "model" / MODEL["ucapan" if jenis == "tiru" else jenis][0]
    perintah = [str(exe()), "--task", tugas, "--family", keluarga, "--model", str(model), "--backend", alat, *(["--threads", "4"] if alat == "cpu" else []), *map(str, tambahan)]
    with tempfile.TemporaryFile() as catatan:
        if tutup.is_set():
            raise Salah("alatnya sedang ditutup")
        proses = subprocess.Popen(perintah, stdin=subprocess.DEVNULL, stdout=catatan, stderr=subprocess.STDOUT,
                                  creationflags=subprocess.BELOW_NORMAL_PRIORITY_CLASS | subprocess.CREATE_NO_WINDOW)
        mulai, kritis, henti = time.time(), 0, None
        while proses.poll() is None:
            time.sleep(.5)
            kritis = kritis + 1 if memori_bebas() < SISA_MEMORI else 0
            henti = "memori komputer hampir habis. Tutup aplikasi besar yang tidak dipakai, lalu ulangi" if kritis >= 10 else \
                    f"lebih dari {batas} detik. Kartu grafisnya mungkin sedang dipakai aplikasi lain" if time.time() - mulai > batas else None
            if henti:
                proses.kill()
                proses.wait()
        catatan.seek(0)
        teks = catatan.read().decode("utf-8", "replace")
    if henti:
        raise Salah(f"dihentikan: {henti}.")
    if proses.returncode:
        raise Salah(f"mesin gagal (kode {proses.returncode}): {teks[-400:].strip()}")
    return teks


def coba(*a):
    try:
        return jalankan(*a)
    except Salah:
        if tutup.is_set():
            raise
        time.sleep(5)
        return jalankan(*a)


def ringkas(teks):
    """Hanya hurufnya: tanpa arahan, desah, gagap, dan kata yang diulang, supaya adil dibandingkan."""
    kata = re.findall(r"[^\W\d_]+", re.sub(r"\b(\w{1,3})-(?=\1)", "", re.sub(r"\([^)]*\)", " ", teks.lower())))
    kata = [k for k in kata if not re.fullmatch(r"h+|a+h+|u+h+|h+a+h*", k)]
    return "".join(k for i, k in enumerate(kata) if i == 0 or k != kata[i - 1])


def transkrip(f):
    m = re.search(r"^text_output=(.*)$", coba("dengar", ["--audio", f], 180), re.M)
    return m[1].strip() if m else ""


# ---------- yang bisa diminta ----------

def berkas(jalur, baru=None):
    p = pathlib.Path(jalur)
    p = (p if p.is_absolute() else AKAR / p).resolve()
    if AKAR not in p.parents or p.suffix.lower() != ".wav":
        raise Salah(f"{jalur}: harus berkas .wav di dalam folder game")
    if baru and p.exists():
        raise Salah(f"{p.name} sudah ada, dan alat ini tidak menimpa. Pakai nama lain.")
    if baru is False and not p.is_file():
        raise Salah(f"{jalur} tidak ada")
    return p


def tujuan(keluaran, jumlah, benih):
    if not 1 <= jumlah <= 4:
        raise Salah("jumlah: 1 sampai 4")
    p = berkas(keluaran)
    semua = [berkas(p, True)] if jumlah == 1 else [berkas(p.with_name(f"{p.stem}-{i + 1}.wav"), True) for i in range(jumlah)]
    awal = BENIH.index(benih) if benih in BENIH else None
    return list(zip(semua, [BENIH[(awal + i) % 4] for i in range(jumlah)] if awal is not None else [benih + i for i in range(jumlah)]))


def catat(p, **isi):
    p.parent.mkdir(parents=True, exist_ok=True)
    with open(p.parent / "SUMBER.jsonl", "a", encoding="utf-8", newline="\n") as f:
        f.write(json.dumps({"berkas": p.name, **isi, "lisensi": "Apache-2.0", "cakupan": "model sumber saja, periksa hak hasil dan acuan", "tanggal": datetime.date.today().isoformat()}, ensure_ascii=False) + "\n")


def tiap(daftar, buat):
    """Satu percobaan yang gagal tidak membuang yang sudah jadi."""
    hasil = []
    for p, benih in daftar:
        try:
            with tempfile.TemporaryDirectory(dir=DATA) as d:
                hasil.append({"berkas": p.relative_to(AKAR).as_posix(), "benih": benih, **buat(p, benih, pathlib.Path(d))})
        except Salah as e:
            hasil.append({"benih": benih, "gagal": str(e)})
    if all("gagal" in h for h in hasil):
        raise Salah("; ".join(dict.fromkeys(h["gagal"] for h in hasil)))
    return hasil


def ucapan(teks, bahasa, keluaran, tokoh="", contoh="", lemah="", rasa="", jumlah=1, benih=7, *, sinema=False):
    teks = " ".join(teks.split())
    if bahasa not in ASAL:
        raise Salah("bahasa: id atau en")
    if bool(tokoh) == bool(contoh):
        raise Salah("isi salah satu: `tokoh` untuk merancang suara baru, atau `contoh` untuk memakai suara tokoh yang sudah dipilih owner")
    if not teks or len(teks) > 220 or "(" in teks:
        raise Salah("teks: 1 sampai 220 huruf, tanpa tanda kurung. Ucapan panjang dibagi dua.")
    lemah = lemah or ("parah" if contoh else "sedang")
    if lemah not in LEMAH:
        raise Salah("lemah: sedang atau parah")
    m = CERIA.search(f"{tokoh} {rasa}")
    if m and not sinema:
        raise Salah(f"'{m[0]}' tidak dipakai di game horor ini. Semua tokoh lemas dan ketakutan, jadi tulis arahannya tanpa kata itu.")
    if not sinema and BISIK.search(f"{tokoh} {rasa}"):
        raise Salah("Jangan minta berbisik: suaranya terlalu pelan, dan desisnya ikut naik saat dikeraskan. Pakai lemah: parah.")
    arahan = ", ".join(x.strip(" ().") for x in ([tokoh, ASAL[bahasa]] if tokoh else []) + [LEMAH[lemah], rasa] if x.strip(" ()."))
    if sinema:
        arahan = ", ".join(filter(None, (tokoh, rasa)))
    acuan = berkas(contoh, False) if contoh else None
    nada = ukur(*baca(acuan))["nada_Hz"] if acuan else None
    daftar = tujuan(keluaran, jumlah, benih)

    def buat(p, benih, d):
        coba("tiru" if acuan else "ucapan", ["--text", f"({arahan}){teks}", "--out", d / "a.wav", "--request-option", f"seed={benih}",
                                             "--request-option", "num_inference_steps=20", *(["--voice-ref", acuan] if acuan else [])], 420)
        coba("bersih", ["--audio", d / "a.wav", "--out", d / "b.wav"], 120)
        a, r = baca(d / "b.wav")
        tulis(d / "c.wav", rapikan(a, r, True), r)
        terdengar = transkrip(d / "c.wav")
        cocok = round(difflib.SequenceMatcher(None, ringkas(teks), ringkas(terdengar), False).ratio(), 2)
        p.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(d / "c.wav", p)
        catat(p, model="VoxCPM2", teks=teks, arahan=arahan, benih=benih, **({"contoh": acuan.relative_to(AKAR).as_posix()} if acuan else {}))
        u = ukur(*baca(p))
        u["kata_per_detik"] = round(len(re.findall(r"[^\W\d_]{2,}", teks)) / u["detik"], 1)
        ingat = (["ada kata yang mungkin salah atau hilang"] if cocok < .85 else []) + (["lebih dari 6 detik, bagi dua"] if u["detik"] > 6.5 else []) + \
                (["terlalu cepat untuk orang yang lemas. Tambah jeda ... di kalimatnya, atau pakai lemah: parah"] if not sinema and u["kata_per_detik"] > CEPAT else []) + \
                (["desisnya masih terdengar"] if u["jarak_ke_desis_dB"] < 40 else []) + \
                ([f"nadanya jauh dari contoh ({nada} Hz), bisa terdengar seperti orang lain"] if nada and u["nada_Hz"] and not .8 < u["nada_Hz"] / nada < 1.25 else [])
        return {**u, "terdengar": terdengar, "cocok": cocok, **({"periksa": ingat} if ingat else {})}

    hasil = {"jadi": tiap(daftar, buat)}
    baku = [k for k in re.findall(r"\w+", teks.lower()) if k == "dengar" or re.fullmatch(r"\w{3,}kan", k) and k not in {"bukan", "makan"}] if bahasa == "id" else []
    if baku:
        hasil["saran"] = f"Kata baku bisa terdengar seperti Melayu: {', '.join(baku)}. Pakai bentuk sehari-hari, misalnya denger, matiin, bukain."
    return hasil


def efek(teks, keluaran, detik=6, langkah=30, jumlah=1, benih=7):
    teks = " ".join(teks.split())
    if not 10 <= len(teks) <= 600:
        raise Salah("teks: 10 sampai 600 huruf, dalam bahasa Inggris")
    if not .5 <= detik <= 30 or not 10 <= langkah <= 100:
        raise Salah("detik: 0,5 sampai 30. langkah: 10 sampai 100")
    daftar = tujuan(keluaran, jumlah, benih)

    def buat(p, benih, d):
        pilihan = [x for o in (f"duration_sec={detik}", f"seed={benih}", f"num_steps={langkah}") for x in ("--request-option", o)]
        coba("efek", ["--text", teks, "--out", d / "a.wav", *pilihan, "--session-option", "moss_soundeffect.weight_type=q4_0"], 900)
        a, r = baca(d / "a.wav")
        tulis(d / "b.wav", rapikan(a, r, False), r)
        p.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(d / "b.wav", p)
        catat(p, model="MOSS-SoundEffect v2", teks=teks, benih=benih, langkah=langkah)
        a, r = baca(p)
        u, db = ukur(a, r), keras(a, r // 4)
        return {k: u[k] for k in ("detik", "puncak_dB")} | {"paling_keras_di_detik": db.index(max(db)) / 4, "keras_tiap_seperempat_detik_dB": [round(x) for x in db]}

    return {"jadi": tiap(daftar, buat)}


def dengar(contoh):
    p = berkas(contoh, False)
    return {"berkas": p.relative_to(AKAR).as_posix(), "terdengar": transkrip(p), **ukur(*baca(p))}


def cek():
    k = kurang()
    return {"siap": not k, **({"kurang": k, "cara": f'python "{pathlib.Path(__file__).resolve()}" pasang'} if k else {}), "folder_game": AKAR.as_posix(),
            "memori_bebas_GB": round(memori_bebas(), 1), "antrean": [f"{i}: {t['keadaan']}" for i, t in tugas.items() if t["keadaan"] != "selesai"]}


# ---------- MCP ----------

tugas, antrean = {}, queue.Queue()
S, N = {"type": "string"}, {"type": "integer"}
JUMLAH = {"jumlah": {**N, "minimum": 1, "maximum": 4, "description": "Banyaknya pilihan. Lebih dari 1 menghasilkan nama-1.wav, nama-2.wav, dan seterusnya"},
          "benih": {**N, "minimum": 0, "description": "Angka yang sama memberi hasil yang sama. Ganti untuk hasil lain"}}
KELUARAN = {**S, "description": "Berkas .wav baru di dalam folder game, misalnya art-source/suara/ibu-intro-id.wav"}
ALAT = {
    "cek": (cek, "Cek kesiapan alat suara. Hanya membaca.", {}, [], True),
    "ucapan": (ucapan, "Buat ucapan tokoh yang lemas dan ketakutan, dalam bahasa Indonesia atau Inggris. Dibersihkan, disamakan kerasnya, dan kata-katanya dicocokkan. "
               "Pertama rancang suaranya dengan `tokoh`, biarkan owner memilih, lalu pakai berkas pilihan itu sebagai `contoh` untuk semua ucapan berikutnya di kedua bahasa.",
               {"teks": {**S, "description": "Kalimatnya saja. Indonesia: bahasa sehari-hari (denger, matiin), bukan baku. Pakai ... untuk jeda"}, "bahasa": {**S, "enum": ["id", "en"]},
                "keluaran": KELUARAN, "tokoh": {**S, "description": "Suara baru, dalam bahasa Inggris: umur, jenis kelamin, ciri suara. Misalnya: a man in his thirties, hoarse low voice. Jangan meniru orang sungguhan"},
                "izin_sintetis": {"type": "boolean", "description": "Hanya true setelah memeriksa izin komersial acuan sintetis"},
                "contoh": {**S, "description": "WAV sintetis yang disetujui, wajib izin_sintetis"}, "lemah": {**S, "enum": ["sedang", "parah"], "description": "Bawaan: sedang untuk tokoh, parah untuk contoh"},
                "rasa": {**S, "description": "Arahan tambahan dalam bahasa Inggris, misalnya: on the verge of tears"}, **JUMLAH}, ["teks", "bahasa", "keluaran"], False),
    "efek": (efek, "Buat efek suara alami dari penjelasan rinci, misalnya pintu tua dengan engsel berkarat. Bukan untuk musik atau kata-kata.",
             {"teks": {**S, "description": "Bahasa Inggris, rinci: benda, bahan, gerak, urutan kejadian, jarak, dan ruangannya"}, "keluaran": KELUARAN,
              "detik": {"type": "number", "minimum": .5, "maximum": 30}, "langkah": {**N, "minimum": 10, "maximum": 100, "description": "Bawaan 30. Lebih tinggi lebih halus dan lebih lama"}, **JUMLAH},
             ["teks", "keluaran"], False),
    "dengar": (dengar, "Tuliskan kata-kata di sebuah WAV, lalu ukur panjang, keras, jeda, desis, dan nadanya. Hanya membaca.",
               {"contoh": {**S, "description": "WAV di dalam folder game"}}, ["contoh"], True),
    "hasil": (None, "Ambil hasil pekerjaan yang belum selesai.", {"pekerjaan": S, "tunggu": {**N, "minimum": 0, "maximum": 240, "description": "Detik menunggu, bawaan 50"}}, ["pekerjaan"], True),
}


def pekerja():
    while True:
        nomor, fungsi, isi = antrean.get()
        t = tugas[nomor]
        try:
            t["keadaan"] = "menunggu giliran"
            with giliran():
                t["keadaan"] = "dikerjakan"
                t["hasil"] = fungsi(**isi)
        except Salah as e:
            t["salah"] = str(e)
        except Exception as e:
            t["salah"] = f"{type(e).__name__}: {e}"
        t["keadaan"] = "selesai"
        t["beres"].set()


def panggil(nama, isi):
    if nama not in ALAT:
        raise Salah(f"alat {nama} tidak ada")
    fungsi, _, bidang, wajib, _ = ALAT[nama]
    asing, hilang = set(isi) - set(bidang), [w for w in wajib if w not in isi]
    if asing or hilang:
        raise Salah(f"bidang tidak dikenal: {sorted(asing)}" if asing else f"bidang belum diisi: {hilang}")
    if nama == "ucapan":
        isi = isi.copy()
        izin = isi.pop("izin_sintetis", False)
        if isi.get("contoh") and izin is not True:
            raise Salah("Contoh harus suara sintetis berizin. Periksa bukti dan isi izin_sintetis.")
    if nama == "cek":
        return cek()
    if nama == "hasil":
        nomor, tunggu = isi["pekerjaan"], min(240, isi.get("tunggu", 50))
        if nomor not in tugas:
            raise Salah(f"pekerjaan {nomor} tidak ada. Alatnya mungkin baru dimulai ulang, jadi periksa berkasnya lalu ulangi.")
    else:
        if kurang():
            raise Salah(f"belum dipasang: {', '.join(kurang())}. Setelah owner setuju mengunduh sekitar 8,4 GB, jalankan: {cek()['cara']}")
        nomor, tunggu = f"s{len(tugas) + 1}", 50
        tugas[nomor] = {"keadaan": "antre", "beres": threading.Event()}
        antrean.put((nomor, fungsi, isi))
    t = tugas[nomor]
    if not t["beres"].wait(tunggu):
        return {"pekerjaan": nomor, "keadaan": t["keadaan"], "lanjut": "Kerjakan hal lain dulu, lalu panggil `hasil`. Jangan mengirim permintaan yang sama lagi."}
    if "salah" in t:
        raise Salah(t["salah"])
    return t["hasil"]


def jawab(pesan):
    cara, isi = pesan.get("method"), pesan.get("params") or {}
    if cara == "initialize":
        return {"protocolVersion": isi.get("protocolVersion", "2025-06-18"), "capabilities": {"tools": {}}, "serverInfo": {"name": "suara", "version": "1.0.0"},
                "instructions": "Suara tokoh dan efek suara horor, dibuat di komputer ini. Aturannya di skill selera-audio. Kamu tidak bisa mendengar, jadi owner yang menilai hasilnya."}
    if cara == "ping":
        return {}
    if cara == "tools/list":
        return {"tools": [{"name": n, "description": d, "inputSchema": {"type": "object", "properties": b, "required": w, "additionalProperties": False},
                           "annotations": {"readOnlyHint": baca_saja, "destructiveHint": False, "openWorldHint": False}} for n, (_, d, b, w, baca_saja) in ALAT.items()]}
    if cara == "tools/call":
        try:
            return {"content": [{"type": "text", "text": json.dumps(panggil(isi.get("name"), isi.get("arguments") or {}), ensure_ascii=False, indent=1)}]}
        except Salah as e:
            return {"content": [{"type": "text", "text": str(e)}], "isError": True}
    return None


def mcp():
    kunci = threading.Lock()
    threading.Thread(target=pekerja, daemon=True).start()

    def layani(pesan):
        try:
            hasil = jawab(pesan)
            balas = {"result": hasil} if hasil is not None else {"error": {"code": -32601, "message": f"{pesan.get('method')} tidak ada"}}
        except Exception as e:
            balas = {"error": {"code": -32603, "message": f"{type(e).__name__}: {e}"}}
        with kunci:
            sys.stdout.buffer.write(json.dumps({"jsonrpc": "2.0", "id": pesan["id"], **balas}).encode() + b"\n")
            sys.stdout.buffer.flush()

    for baris in sys.stdin.buffer:
        try:
            pesan = json.loads(baris)
        except ValueError:
            continue
        if isinstance(pesan, dict) and "id" in pesan and "method" in pesan:
            threading.Thread(target=layani, args=(pesan,), daemon=True).start()
    tutup.set()  # Claude Code ditutup: jangan tinggalkan mesin yang masih memakai kartu grafis
    if proses and proses.poll() is None:
        proses.kill()


def main():
    perintah = sys.argv[1] if len(sys.argv) == 2 else ""
    if perintah == "mcp":
        return mcp()
    sys.stdout.reconfigure(encoding="utf-8")
    try:
        if perintah == "pasang":
            pasang()
        elif perintah == "cek":
            print(json.dumps(cek(), ensure_ascii=False, indent=1))
        else:
            print(__doc__)
            return 1
    except Salah as e:
        print(f"Gagal: {e}")
        return 1


if __name__ == "__main__":
    sys.exit(main())
