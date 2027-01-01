"""Siapkan game DEV di Roblox dan kirim versi uji ke HP owner, tanpa owner mengklik. Hanya Windows.

python terbitkan.py <folder game> --mulai "<nama>"    buka Studio, buat experience DEV privat, catat ID-nya di STATUS.md.
                                                      Kalau DEV sudah ada, hanya membukanya
python terbitkan.py <folder game>                     publish versi baru ke DEV, lalu buktikan nomornya dari riwayat Roblox

Hanya untuk game DEV yang tercatat di STATUS.md dan yang visibilitasnya PRIVATE. Skrip ini tidak pernah menekan "Release publicly",
tidak mengubah izin MCP, dan tidak menyentuh LIVE. Membuat dan publish memakai menu Studio dengan mouse sungguhan, jadi aturannya sama
dengan sambungkan.py: layar tidak terkunci, dan mouse sedang tidak dipakai.

Kode keluar: 0 berhasil, 1 gagal, 2 perlu owner atau dicoba lagi nanti.
"""
import argparse
import json
import os
import pathlib
import re
import subprocess
import sys
import time

from sambungkan import NANTI, SINI, Studio, jendela, keadaan, keluar

BASEPLATE = 95206881
KOSONG = """
local boleh = { Camera = true, Terrain = true, Baseplate = true, SpawnLocation = true }
local bersih = true
for _, d in workspace:GetChildren() do if not boleh[d.Name] then bersih = false end end
for _, n in {"ServerScriptService", "ReplicatedStorage", "ReplicatedFirst", "ServerStorage", "StarterGui", "StarterPack"} do
	if #game:GetService(n):GetChildren() > 0 then bersih = false end
end
return "<<" .. tostring(bersih) .. ">>"
"""


def baca_id(status, jenis):
    m = re.search(rf"^- .*?\b{jenis}: (\d+), (\d+)", status.read_text(encoding="utf-8"), re.M)
    return (int(m[1]), int(m[2])) if m else None


def daftar(s):
    return json.loads(s.alat("list_roblox_studios")).get("studios", [])


def awan(s, endpoint, izin):
    """Baca dari Open Cloud lewat Studio. Hanya GET."""
    t = s.alat("open_cloud_invoke", studio_id=s.id, method="GET", endpoint=endpoint, scopes=[izin])
    m = re.search(r"-> (\d+)[^\n]*\n\s*(\{.*)", t, re.S)
    if not m or m[1] != "200":
        keluar(1, f"Roblox tidak menjawab {endpoint}: {t[:300]}")
    return json.JSONDecoder().raw_decode(m[2])[0]


def pastikan_privat(s, universe):
    lihat = awan(s, f"/cloud/v2/universes/{universe}", "universe:read").get("visibility")
    if lihat != "PRIVATE":
        keluar(2, f"game ini {lihat or 'tidak diketahui keadaannya'}, bukan PRIVATE. Skrip ini hanya untuk versi uji yang privat.")


def versi_terbit(s, place):
    v = awan(s, f"/place-version-history-api/v1/{place}/history", "universe.place:read").get("placeVersions", [])
    return max((int(x["version"]) for x in v if x.get("isPublished")), default=0)


def tunggu(detik, cara):
    batas = time.time() + detik
    while time.time() < batas:
        if x := cara():
            return x
        time.sleep(2)
    return None


def halaman_awal(s):
    return next((x for x in daftar(s) if x.get("mode") == "Unavailable" and not x.get("placeId")), None)


def nyalakan_studio(s):
    """Studio di halaman awal. Studio yang sedang membuka game lain tidak disentuh."""
    if x := halaman_awal(s):
        return x
    import winreg
    with winreg.OpenKey(winreg.HKEY_CURRENT_USER, r"Software\Roblox\RobloxStudio") as k:
        exe = pathlib.Path(winreg.QueryValueEx(k, "ContentFolder")[0]).parent / "RobloxStudioBeta.exe"
    if not exe.is_file():
        keluar(2, "Roblox Studio tidak ditemukan di komputer ini.")
    print("Membuka Roblox Studio.", flush=True)
    subprocess.Popen([str(exe)], creationflags=subprocess.DETACHED_PROCESS | subprocess.CREATE_NEW_PROCESS_GROUP, close_fds=True,
                     stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return tunggu(120, lambda: halaman_awal(s)) or keluar(2, "Studio tidak siap dalam 2 menit. Mungkin meminta login atau pembaruan.")


def buka(s, place):
    """Buka satu place di Studio dari halaman awal. Kembalikan keterangannya."""
    lama = {x["id"] for x in daftar(s) if x.get("mode") != "Unavailable"}
    s.alat("open_place", studio_id=nyalakan_studio(s)["id"], place_id=place)
    siap = lambda x: x["id"] not in lama and "Edit" in x.get("mode", "") and x.get("name") and x.get("placeId") in (None if place == BASEPLATE else place,)
    return tunggu(90, lambda: next((x for x in daftar(s) if siap(x)), None)) \
        or keluar(1, f"place {place} tidak terbuka dalam 90 detik.")


def place_kosong(s):
    """Baseplate baru yang belum disimpan: pakai yang sudah terbuka kalau memang kosong."""
    for x in daftar(s):
        if "Edit" in x.get("mode", "") and not x.get("persistedToCloud") and not x.get("file"):
            s.id = x["id"]
            if s.luau(KOSONG):
                return x
    return buka(s, BASEPLATE)


def tangan(pid, a, *isi):
    """Jalankan terbitkan.ps1. Kembalikan (tombol sudah ditekan, sebab gagal)."""
    p = subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", str(SINI / "terbitkan.ps1"), "-ProsesId", str(pid),
                        "-Diam", str(a.diam), "-Tunggu", str(a.tunggu), *isi] + (["-Gambar", str(a.gambar.resolve())] if a.gambar else []),
                       stdout=subprocess.PIPE, stderr=subprocess.STDOUT, encoding="utf-8")
    baris = p.stdout.strip().splitlines()
    gagal = next((b[6:] for b in baris if b.startswith("GAGAL ")), None)
    return "TEKAN" in baris, gagal or (None if "JADI" in baris else p.stdout.strip()[:400] or "tanpa keterangan")


def mulai(s, status, a):
    if dev := baca_id(status, "DEV"):
        x = next((x for x in daftar(s) if x.get("placeId") == dev[0]), None) or buka(s, dev[0])
        print(f"DEV sudah ada dan terbuka: {x['name']}")
        return
    teks = status.read_text(encoding="utf-8")
    if not re.search(r"(?m)^- DEV: belum", teks):
        keluar(1, "baris '- DEV: belum' tidak ada di STATUS.md, jadi ID-nya tidak bisa dicatat.")
    if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9 '\-]{1,48}", a.mulai):
        keluar(1, "nama hanya boleh huruf, angka, spasi, tanda petik tunggal, dan tanda hubung, 2 sampai 49 huruf.")
    x = place_kosong(s)
    s.id = x["id"]
    print(f"Membuat experience privat \"{a.mulai}\". Menunggu mouse dan keyboard diam {a.diam} detik.", flush=True)
    ditekan, sebab = tangan(jendela(s, x["name"]), a, "-Mode", "buat", "-Nama", a.mulai)
    jadi = tunggu(60 if ditekan else 1, lambda: next((y for y in daftar(s) if y["id"] == x["id"] and y.get("placeId")), None))
    if not jadi:
        keluar(2 if (sebab or "").startswith(NANTI) else 1, f"{sebab or 'experience tidak muncul'}." + (
            " Tombolnya sudah ditekan, jadi periksa dulu di create.roblox.com sebelum mengulang." if ditekan else " Belum ada yang dibuat."))
    status.write_text(re.sub(r"(?m)^- DEV: belum", f"- DEV: {jadi['placeId']}, {jadi['universeId']}", teks, count=1), encoding="utf-8", newline="\n")
    pastikan_privat(s, jadi["universeId"])
    print(f"Jadi: placeId {jadi['placeId']}, GameId {jadi['universeId']}, privat. Dicatat di STATUS.md." + (f" Catatan: {sebab}" if sebab else ""))


def terbit(s, status, a):
    dev, live = baca_id(status, "DEV"), baca_id(status, "LIVE")
    if not dev:
        keluar(1, "DEV belum tercatat di STATUS.md. Jalankan dulu dengan --mulai.")
    if live and (live[0] == dev[0] or live[1] == dev[1]):
        keluar(2, "ID DEV dan LIVE di STATUS.md sama. Tidak ada yang dikirim.")
    cocok = [x for x in daftar(s) if x.get("placeId") == dev[0] and x.get("universeId") == dev[1]]
    if len(cocok) != 1 or cocok[0]["mode"] != "Edit":
        keluar(2, f"game DEV harus terbuka di tepat satu Studio dan tidak sedang Play. Sekarang ada {len(cocok)}.")
    s.id = cocok[0]["id"]
    pastikan_privat(s, dev[1])
    place, folders = keadaan(s, a.folder.resolve())
    if place != dev[0]:
        keluar(2, "PlaceId saat membaca Script Sync berbeda dari DEV. Tidak ada yang dikirim.")
    if beda := [n for n, k in folders.items() if k != "sama"]:
        keluar(1, f"kode di Studio belum sama dengan src/: {', '.join(beda)}. Jalankan sambungkan.py dulu, supaya yang terkirim bukan versi lama.")
    lama = versi_terbit(s, dev[0])
    print(f"Mengirim versi baru ke DEV. Menunggu mouse dan keyboard diam {a.diam} detik.", flush=True)
    ditekan, sebab = tangan(jendela(s, cocok[0]["name"]), a, "-Mode", "versi")
    baru = tunggu(90 if ditekan else 1, lambda: (v := versi_terbit(s, dev[0])) > lama and v)
    if not baru:
        keluar(2 if (sebab or "").startswith(NANTI) else 1, f"{sebab or 'versi baru tidak muncul di riwayat Roblox'}. Versi yang terbit masih {lama}.")
    pastikan_privat(s, dev[1])
    print(f"Versi {baru} terbit di DEV, masih privat." + (f" Catatan: {sebab}" if sebab else ""))
    print(f"Buka di HP dengan akun Roblox yang sama: https://www.roblox.com/games/{dev[0]}")


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("folder", type=pathlib.Path)
    p.add_argument("--mulai", metavar="NAMA")
    p.add_argument("--diam", type=int, default=20, help="detik tanpa mouse dan keyboard sebelum mulai")
    p.add_argument("--tunggu", type=int, default=360, help="paling lama menunggu diam, dalam detik")
    p.add_argument("--gambar", type=pathlib.Path, help="folder untuk tangkapan layar, kalau perlu mencari sebab gagal")
    a = p.parse_args()
    if os.name != "nt":
        keluar(2, "skrip ini hanya untuk Windows.")
    status = a.folder.resolve() / "docs/studio/STATUS.md"
    if not status.is_file():
        keluar(1, "ini bukan folder game dari templat plugin: docs/studio/STATUS.md tidak ada.")
    s = Studio()
    try:
        mulai(s, status, a) if a.mulai else terbit(s, status, a)
    finally:
        s.tutup()


if __name__ == "__main__":
    main()
