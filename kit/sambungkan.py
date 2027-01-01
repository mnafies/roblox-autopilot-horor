"""Sambungkan empat folder game ke Studio dengan Script Sync, tanpa owner mengklik. Hanya Windows.

python sambungkan.py <folder game> --place <placeId>          sambungkan yang belum, lalu periksa
python sambungkan.py <folder game> --place <placeId> --cek    hanya periksa, tanpa mengklik
python sambungkan.py ... --pakai-disk                         kalau isinya berbeda, src/ yang dipakai. Versi Studio disalin dulu

Sambungannya putus setiap kali place ditutup, jadi jalankan lagi setelah Studio dibuka.

Studio tidak punya perintah untuk ini, jadi skrip memakai mouse sungguhan. Ia menunggu sampai mouse dan keyboard diam, berhenti
kalau owner menyelanya, lalu mengembalikan letak jendela. Layar tidak boleh terkunci. placeId 0 untuk place yang belum diunggah.

Folder kosong di Studio diisi dulu dengan skrip yang sama dari disk. Tanpa itu Studio bertanya versi mana yang dipakai, dan
pilihan bawaannya menghapus berkas di disk. src/ juga disalin dulu, dan dikembalikan kalau ada yang berubah.

Kode keluar: 0 semua tersambung, 1 gagal, 2 perlu owner atau dicoba lagi nanti.
"""
import argparse
import hashlib
import json
import os
import pathlib
import queue
import re
import secrets
import shutil
import subprocess
import sys
import tempfile
import threading
import time

SINI = pathlib.Path(__file__).resolve().parent
FOLDER = (("Server", "ServerScriptService", "server"), ("Shared", "ReplicatedStorage", "shared"),
          ("Client", "ReplicatedStorage", "client"), ("First", "ReplicatedFirst", "first"))
NANTI = ("TERKUNCI", "DIPAKAI", "DISELA", "DEPAN", "BENTROK")
JENIS = {"server": "S", "client": "C"}  # .server.luau Script server, .client.luau Script client, sisanya ModuleScript


class Studio:
    """Klien kecil untuk Studio MCP bawaan Roblox."""

    def __init__(self):
        bat = pathlib.Path(os.environ["LOCALAPPDATA"]) / "Roblox/mcp.bat"
        if not bat.is_file():
            keluar(2, "Studio MCP belum terpasang. Nyalakan dulu dari Studio.")
        self.p = subprocess.Popen(["cmd.exe", "/c", str(bat)], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
        self.q, self.n, self.id = queue.Queue(), 0, None
        threading.Thread(target=lambda: [self.q.put(b) for b in self.p.stdout], daemon=True).start()
        self.minta("initialize", {"protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "sambungkan", "version": "1"}})
        self.kirim({"method": "notifications/initialized"})

    def kirim(self, d):
        self.p.stdin.write((json.dumps({"jsonrpc": "2.0", **d}) + "\n").encode())
        self.p.stdin.flush()

    def minta(self, metode, isi):
        self.n += 1
        self.kirim({"id": self.n, "method": metode, "params": isi})
        while True:
            try:
                r = json.loads(self.q.get(timeout=45))
            except queue.Empty:
                keluar(1, "Studio MCP tidak menjawab.")
            if r.get("id") == self.n and "method" not in r:
                return r

    def alat(self, nama, **isi):
        r = self.minta("tools/call", {"name": nama, "arguments": isi})
        teks = "\n".join(c.get("text", "") for c in r.get("result", {}).get("content", []))
        if "error" in r or r["result"].get("isError"):
            keluar(1, f"Studio menolak {nama}: {teks or r.get('error')}")
        return teks

    def luau(self, kode):
        """Jalankan kode yang mengembalikan satu teks JSON."""
        t = self.alat("execute_luau", studio_id=self.id, datamodel_type="Edit", code=kode)
        m = re.search(r"<<(.*)>>", t, re.S)
        if not m:
            keluar(1, f"Jawaban Studio tidak terbaca: {t[:300]}")
        return json.loads(m[1])

    def tutup(self):
        subprocess.run(["taskkill", "/T", "/F", "/PID", str(self.p.pid)], capture_output=True)


def keluar(kode, pesan):
    print(("GAGAL: " if kode == 1 else "PERLU OWNER: ") + pesan)
    sys.exit(kode)


def di_disk(akar):
    """Setiap skrip di disk: alamatnya seperti di Studio, dengan jenis dan isinya."""
    hasil = {}
    for f in sorted(akar.rglob("*.luau")):
        *folder, nama = f.relative_to(akar).parts
        m = re.fullmatch(r"(.+?)(?:\.(server|client))?\.luau", nama)
        hasil["/".join([*folder, m[1]])] = (JENIS.get(m[2], "M"), f.read_bytes().decode("utf-8").replace("\r\n", "\n"))
    return hasil


def ringkas(skrip):
    """Untuk membandingkan: jenis, panjang, dan sidik isinya. Hitungannya sama dengan yang di ISI."""
    hasil = {}
    for n, (j, t) in skrip.items():
        h, isi = 0, t.encode()
        for b in isi:
            h = (h * 31 + b) % 4294967296
        hasil[n] = f"{j}{len(isi)}-{h}"
    return hasil


def sidik(src):
    return {f.relative_to(src).as_posix(): hashlib.sha256(f.read_bytes()).hexdigest() for f in src.rglob("*") if f.is_file()}


ISI = """
local H = game:GetService("HttpService")
local out = { place = game.PlaceId, folder = {} }
local function sidik(t)
	local h = 0
	for i = 1, #t do h = (h * 31 + t:byte(i)) %% 4294967296 end
	return string.format("%%d-%%d", #t, h)
end
for _, p in H:JSONDecode([==[%s]==]) do
	local f = game:GetService(p[2]):FindFirstChild(p[1])
	if not f and %s then f = Instance.new("Folder"); f.Name = p[1]; f.Parent = game:GetService(p[2]) end
	local isi = {}
	if f then for _, d in f:GetDescendants() do
		if d:IsA("LuaSourceContainer") then
			local n, a = d.Name, d.Parent
			while a ~= f do n = a.Name .. "/" .. n; a = a.Parent end
			local jenis = if d:IsA("ModuleScript") then "M" elseif d.RunContext == Enum.RunContext.Client then "C" else "S"
			isi[n] = jenis .. sidik((d.Source:gsub("\\r\\n", "\\n")))
		end
	end end
	out.folder[p[1]] = { ada = f ~= nil, kelas = f and f.ClassName, isi = H:JSONEncode(isi) }
end
return "<<" .. H:JSONEncode(out) .. ">>"
"""
ISIKAN = """
local H = game:GetService("HttpService")
local akar = game:GetService("@LAYANAN"):FindFirstChild("@NAMA")
for _, x in H:JSONDecode([========[@DATA]========]) do
	local tempat = akar
	local bagian = x[1]:split("/")
	for i = 1, #bagian - 1 do
		local f = tempat:FindFirstChild(bagian[i])
		if not f then f = Instance.new("Folder"); f.Name = bagian[i]; f.Parent = tempat end
		tempat = f
	end
	local s = Instance.new(if x[2] == "M" then "ModuleScript" else "Script")
	s.Name = bagian[#bagian]
	if x[2] ~= "M" then s.RunContext = if x[2] == "C" then Enum.RunContext.Client else Enum.RunContext.Server end
	s.Source = x[3]
	s.Parent = tempat
end
return "<<true>>"
"""
SUMBER = """
local d = game:GetService("%s"):FindFirstChild("%s")
for _, n in game:GetService("HttpService"):JSONDecode([==[%s]==]) do d = d:FindFirstChild(n) end
return "<<" .. game:GetService("HttpService"):JSONEncode(d.Source) .. ">>"
"""
KOSONGKAN = """
game:GetService("%s"):FindFirstChild("%s"):ClearAllChildren()
return "<<true>>"
"""
TANDA = """
local r = {}
local H = game:GetService("HttpService")
for _, p in H:JSONDecode([==[%s]==]) do
	local f = game:GetService(p[2]):FindFirstChild(p[1])
	if f and f:FindFirstChild("%s") then table.insert(r, p[1]) end
end
return "<<" .. H:JSONEncode(r) .. ">>"
"""
PILIH = """
local f = game:GetService("%s"):FindFirstChild("%s")
local S = game:GetService("Selection")
S:Set({}) task.wait() S:Set({f})
return "<<" .. (S:Get()[1] == f and "true" or "false") .. ">>"
"""


def tersambung(s, game, nama=None):
    """Folder yang benar-benar tersambung: berkas kecil di disk harus muncul di Studio. Berkasnya langsung dihapus lagi."""
    tanda = f"SambungUji{secrets.token_hex(4)}"
    dicek = [(n, l, game / "src" / d / n / f"{tanda}.luau") for n, l, d in FOLDER if nama in (None, n)]

    def terlihat():
        return set(s.luau(TANDA % (json.dumps([x[:2] for x in dicek]), tanda)) or [])

    ada = set()
    try:
        for _, _, f in dicek:
            f.write_text("return nil\n", encoding="utf-8", newline="\n")
        for _ in range(10):
            time.sleep(0.6)
            ada |= terlihat()
            if len(ada) == len(dicek):
                break
    finally:
        for _, _, f in dicek:
            f.unlink(missing_ok=True)
    for _ in range(10):
        if not terlihat():
            break
        time.sleep(0.6)
    return ada


def keadaan(s, game, buat=False):
    """Untuk tiap folder: 'sama', 'kosong', atau kalimat yang menjelaskan bedanya."""
    r = s.luau(ISI % (json.dumps(FOLDER), "true" if buat else "false"))
    hasil = {}
    for n, layanan, d in FOLDER:
        f, disk = r["folder"][n], ringkas(di_disk(game / "src" / d / n))
        isi = dict(json.loads(f["isi"]) or {})
        if f["ada"] and f["kelas"] != "Folder":
            hasil[n] = f"{layanan}.{n} bukan Folder"
        elif isi == disk and disk:
            hasil[n] = "sama"
        elif not isi:
            hasil[n] = "kosong"
        else:
            beda = sorted(k for k in isi | disk if isi.get(k) != disk.get(k))
            hasil[n] = f"isi Studio dan disk berbeda: {', '.join(beda[:5])}" + (" ..." if len(beda) > 5 else "")
    return r["place"], hasil


def simpan_studio(s, game, n, layanan, d, tujuan):
    """Salin skrip Studio yang isinya tidak sama dengan disk, supaya tidak ada yang hilang saat disk yang dipakai."""
    disk = ringkas(di_disk(game / "src" / d / n))
    isi = dict(json.loads(s.luau(ISI % (json.dumps(FOLDER), "false"))["folder"][n]["isi"]) or {})
    for nama in sorted(k for k in isi if isi[k] != disk.get(k)):
        teks = s.luau(SUMBER % (layanan, n, json.dumps(nama.split("/")))).replace("\r\n", "\n")
        if ringkas({nama: (isi[nama][0], teks)})[nama] != isi[nama]:
            keluar(1, f"{n}/{nama} di Studio tidak bisa disalin utuh, jadi tidak ada yang diganti.")
        f = tujuan / n / f"{nama}{ {'S': '.server', 'C': '.client'}.get(isi[nama][0], '')}.luau"
        f.parent.mkdir(parents=True, exist_ok=True)
        f.write_text(teks, encoding="utf-8", newline="\n")


def isikan(s, game, n, layanan, d):
    """Buat skrip yang sama di folder Studio yang masih kosong, dikirim sedikit demi sedikit."""
    kiriman, besar = [], 0
    semua = [[k, j, t] for k, (j, t) in di_disk(game / "src" / d / n).items()]
    for i, x in enumerate(semua):
        kiriman.append(x)
        besar += len(x[2])
        if besar > 60000 or i == len(semua) - 1:
            s.luau(ISIKAN.replace("@LAYANAN", layanan).replace("@NAMA", n).replace("@DATA", json.dumps(kiriman)))
            kiriman, besar = [], 0


def jendela(s, nama):
    """Nomor proses Studio yang dipakai s.id. Judul jendelanya bisa nama place, bukan nama experience."""
    kode = "[Console]::OutputEncoding=[Text.Encoding]::UTF8; ConvertTo-Json -Compress @(Get-Process RobloxStudioBeta | Select-Object Id,MainWindowTitle)"
    t = subprocess.run(["powershell", "-NoProfile", "-Command", kode], capture_output=True, encoding="utf-8").stdout.strip()
    d = json.loads(t or "[]")
    if len(d) == 1 and len(json.loads(s.alat("list_roblox_studios"))["studios"]) == 1:
        return d[0]["Id"]
    polos = lambda x: re.sub(r"^\W+|\W+$", "", x)
    boleh = {polos(re.sub(r" \(placeId: \d+\)$", "", nama)), polos(s.luau('return "<<" .. game:GetService("HttpService"):JSONEncode(game.Name) .. ">>"'))}
    cocok = [x["Id"] for x in d if polos(x["MainWindowTitle"].removesuffix(" - Roblox Studio")) in boleh]
    if len(cocok) != 1:
        keluar(2, f"ada {len(cocok)} jendela Studio yang cocok dengan \"{nama}\" dari {len(d)} yang terbuka. Tutup Studio yang lain.")
    return cocok[0]


def klik(s, pid, game, perlu, kini, a):
    """Jalankan tangannya. Kembalikan sebab gagal, atau None."""
    letak = {n: (l, d) for n, l, d in FOLDER}
    daftar = "|".join(f"{n}={game / 'src' / letak[n][1]}" for n in perlu)
    p = subprocess.Popen(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(SINI / "sambungkan.ps1"), "-ProsesId", str(pid),
                          "-Daftar", daftar, "-Diam", str(a.diam), "-Tunggu", str(a.tunggu)] + (["-Gambar", str(a.gambar.resolve())] if a.gambar else []),
                         stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, encoding="utf-8")
    gagal, lain, diisi, ditekan = None, [], set(), set()

    def jawab(ya):
        p.stdin.write("ok\n" if ya else "batal\n")
        p.stdin.flush()

    for baris in p.stdout:
        kata = baris.strip().split(" ", 2)
        if kata[0] == "PILIH":
            n = kata[1]
            if kini[n] in ("kosong", "ganti") and n not in diisi:
                if kini[n] == "ganti":
                    if n in tersambung(s, game, n):  # folder yang tersambung tidak boleh dikosongkan
                        jawab(False)
                        continue
                    s.luau(KOSONGKAN % (letak[n][0], n))
                diisi.add(n)
                isikan(s, game, n, *letak[n])
            jawab(s.luau(PILIH % (letak[n][0], n)))
        elif kata[0] == "TEKAN":
            ditekan.add(kata[1])
        elif kata[0] == "JADI":
            jawab(kata[1] in tersambung(s, game, kata[1]))
        elif kata[0] == "GAGAL":
            gagal = kata[2] if len(kata) > 2 else "tanpa keterangan"
        elif baris.strip():
            lain.append(baris.strip())
    p.wait()
    # Isi yang belum sempat disambungkan dibuang supaya tidak menjadi usang. Setelah tombolnya ditekan, folder di Studio tidak
    # pernah dikosongkan: kalau ternyata tersambung, Studio ikut menghapus berkas di disk.
    for n in diisi - ditekan:
        s.luau(KOSONGKAN % (letak[n][0], n))
    return gagal or (" ".join(lain)[:400] if p.returncode else None)


def target_dev(game, place):
    status = game / "docs/studio/STATUS.md"
    if not status.is_file():
        return False
    text = status.read_text("utf-8-sig")
    lines = re.findall(r"(?mi)^- .*\b(?:DEV|LIVE):.*$", text)
    if len(lines) != 1:
        return False
    ids = re.fullmatch(r"- DEV: (\d+), (\d+)\. LIVE: (?:belum|(\d+), (\d+))\.?", lines[0].strip())
    if not ids or int(ids[1]) != place or place <= 0 or int(ids[2]) <= 0:
        return False
    return not ids[3] or (int(ids[3]) != place and int(ids[4]) != int(ids[2]))


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("folder", type=pathlib.Path)
    p.add_argument("--place", type=int, required=True, help="placeId DEV yang tercatat di STATUS.md")
    p.add_argument("--cek", action="store_true")
    p.add_argument("--pakai-disk", action="store_true", help="isi Studio yang berbeda diganti dengan src/, setelah disalin ke .versi-studio/")
    p.add_argument("--diam", type=int, default=20, help="detik tanpa mouse dan keyboard sebelum mulai")
    p.add_argument("--tunggu", type=int, default=480, help="paling lama menunggu diam, dalam detik")
    p.add_argument("--gambar", type=pathlib.Path, help="folder untuk tangkapan layar, kalau perlu mencari sebab gagal")
    a = p.parse_args()
    if os.name != "nt":
        keluar(2, "skrip ini hanya untuk Windows. Sambungkan dengan tangan menurut persiapan.md.")
    game = a.folder.resolve()
    kosong = [f"src/{d}/{n}" for n, _, d in FOLDER if not di_disk(game / "src" / d / n)]
    if kosong:
        keluar(1, f"belum ada skrip di {', '.join(kosong)}. Jalankan pasang.py dulu.")

    if not target_dev(game, a.place):
        keluar(2, "Target harus sama dengan DEV di STATUS.md dan berbeda dari LIVE.")
    s = Studio()
    try:
        cocok = []
        for st in json.loads(s.alat("list_roblox_studios"))["studios"]:
            s.id = st["id"]
            if "Edit" in st.get("mode", "") and s.luau('return "<<" .. game.PlaceId .. ">>"') == a.place:
                cocok.append(st)
        if len(cocok) != 1:
            keluar(2, f"ada {len(cocok)} Studio dengan placeId {a.place} dalam mode Edit. Buka tepat satu, dan hentikan Play.")
        s.id = cocok[0]["id"]

        _, kini = keadaan(s, game, buat=not a.cek)
        sudah = tersambung(s, game)
        bentrok = {n: k for n, k in kini.items() if k not in ("sama", "kosong") and n not in sudah}
        if bentrok and not (a.pakai_disk and not a.cek and all(k.startswith("isi Studio") for k in bentrok.values())):
            keluar(2, "; ".join(f"{n}: {k}" for n, k in bentrok.items()) + ". Tidak ada yang diubah, supaya tidak ada kode yang tertimpa. "
                      "Kalau src/ yang benar, jalankan lagi dengan --pakai-disk.")
        if bentrok:
            simpanan = game / ".versi-studio"
            tujuan = simpanan / time.strftime("%Y%m%d-%H%M%S")
            for n, l, d in FOLDER:
                if n in bentrok:
                    simpan_studio(s, game, n, l, d, tujuan)
                    kini[n] = "ganti"
            if tujuan.exists():
                (simpanan / ".gitignore").write_text("*\n", encoding="utf-8")
                print(f"Versi Studio yang berbeda disalin ke {tujuan.relative_to(game).as_posix()}.", flush=True)
        perlu, sebab = [n for n, _, _ in FOLDER if n not in sudah], None
        if perlu and not a.cek:
            pid, src = jendela(s, cocok[0]["name"]), game / "src"
            print(f"Menyambungkan {', '.join(perlu)}. Menunggu mouse dan keyboard diam {a.diam} detik.", flush=True)
            sebelum = sidik(src)
            with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as t:
                shutil.copytree(src, pathlib.Path(t) / "src")
                sebab = klik(s, pid, game, perlu, kini, a)
                sudah = tersambung(s, game)
                sesudah = sidik(src)
                rusak = [f for f, h in sebelum.items() if sesudah.get(f) != h]
                for f in rusak:
                    (src / f).parent.mkdir(parents=True, exist_ok=True)
                    shutil.copyfile(pathlib.Path(t) / "src" / f, src / f)
            if asing := sorted({"/".join(f.split("/")[:2]) for f in set(sesudah) - set(sebelum)}):
                keluar(1, f"folder salah sambung, muncul src/{', src/'.join(asing)}. Hentikan sync folder itu di Studio dulu, baru hapus yang di disk.")
            if rusak:
                keluar(1, f"{len(rusak)} berkas di src/ sempat berubah dan sudah dikembalikan: {', '.join(rusak[:5])}")
            _, kini = keadaan(s, game)
            perlu = [n for n, _, _ in FOLDER if n not in sudah]
        for n, l, d in FOLDER:
            print(f"  {n}: {'tersambung' if n in sudah else 'BELUM tersambung'} ({l} <-> src/{d}/{n}), isi {kini[n]}")
        nyasar = [f"src/{d}/{x}" for _, l, d in FOLDER for x in (l, "Server", "Shared", "Client", "First") if x.lower() != d and (game / "src" / d / x).exists()]
        if nyasar:
            keluar(1, f"folder salah sambung: {', '.join(nyasar)}. Hentikan sync folder itu di Studio dulu, baru hapus yang di disk.")
        if perlu:
            keluar(2 if a.cek or (sebab or "").startswith(NANTI) else 1, f"{sebab or 'belum disambungkan'}: {', '.join(perlu)}.")
        if beda := [n for n, k in kini.items() if k != "sama"]:
            keluar(1, f"tersambung, tetapi isinya belum sama: {', '.join(beda)}.")
        print("Keempat folder tersambung, dan isinya sama dengan di disk.")
    finally:
        s.tutup()


if __name__ == "__main__":
    main()
