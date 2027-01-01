# Tangan untuk sambungkan.py: klik menu Script Sync di satu jendela Studio. Jangan dijalankan langsung.
# Tiap folder: tulis "PILIH <nama>", tunggu "ok" dari sambungkan.py, lalu klik. Hasilnya "JADI <nama>" atau "GAGAL <nama> <sebab>".
param([int]$ProsesId, [string]$Daftar, [int]$Diam = 20, [int]$Tunggu = 900, [string]$Gambar = "")
. "$PSScriptRoot\tangan.ps1"

# Studio tidak selalu menyebut nama isi submenu. Kalau tingginya hanya satu baris, isinya pasti "Sync to...".
function SatuPilihan($m) {
  Jendela | Where-Object {
    $k = $_.Current.BoundingRectangle
    $_.Current.NativeWindowHandle -ne [int]$studio -and $k.Height -lt $m.Height * 1.6 -and $k.Width -gt 40 -and
    [Math]::Abs($k.Y - $m.Y) -lt $m.Height -and ($k.Right -le $m.X + 12 -or $k.X -ge $m.Right - 12)
  }
}
# Kalau kode berubah saat Studio tertutup, Studio mengingat foldernya sebagai dijeda. Isinya Stop Sync, Resume Sync, Show in Disk.
# Yang dipakai Stop Sync, karena hanya melepas sambungan. Resume Sync bertanya versi mana yang menang.
function HentikanLama($m) {
  $sub = Jendela | Where-Object {
    $k = $_.Current.BoundingRectangle
    $_.Current.NativeWindowHandle -ne [int]$studio -and $k.Height -ge $m.Height * 1.6 -and $k.Height -lt $m.Height * 7 -and
    [Math]::Abs($k.Y - $m.Y) -lt $m.Height -and ($k.Right -le $m.X + 12 -or $k.X -ge $m.Right - 12)
  } | Select-Object -First 1
  if ($sub) { Baca $sub.Current.BoundingRectangle | Where-Object { $_.Teks -match '^Stop Sync' } }
}
function Explorer {
  $AE::FromHandle($studio).FindAll($Cakup::Descendants, $Semua) |
    Where-Object { $_.Current.AutomationId -like '*ExplorerPlugin' -and $_.Current.BoundingRectangle.Width -gt 60 } |
    Sort-Object { $_.Current.AutomationId.Length } | Select-Object -Last 1
}

# Explorer tidak memberi nama barisnya, jadi baris terpilih dicari dari pita warna sorotnya.
function BarisTerpilih($k) {
  $b = New-Object Drawing.Bitmap ([int]$k.Width), ([int]$k.Height)
  $g = [Drawing.Graphics]::FromImage($b); $g.CopyFromScreen([int]$k.X, [int]$k.Y, 0, 0, $b.Size); $g.Dispose()
  $kena = @()
  for ($y = 0; $y -lt $b.Height; $y++) {
    $n = 0; $jumlah = 0
    for ($x = 4; $x -lt $b.Width - 14; $x += 6) { $c = $b.GetPixel($x, $y); $jumlah++; if ($c.B -gt 130 -and $c.B - $c.R -gt 70) { $n++ } }
    if ($n -gt $jumlah * 0.5) { $kena += $y }
  }
  $b.Dispose()
  if ($kena.Count -ge 8 -and $kena[-1] - $kena[0] -lt 60) { $k.Y + ($kena[0] + $kena[-1]) / 2 }
}

function Sambung($nama, $folder) {
  $kotak = (Cari 5 'panel Explorer tidak terbuka di Studio' { Explorer }).Current.BoundingRectangle
  [Console]::Out.WriteLine("PILIH $nama"); [Console]::Out.Flush()
  if ([Console]::In.ReadLine() -ne 'ok') { throw 'BATAL folder tidak bisa dipilih' }
  $y = Cari 5 'baris folder tidak terlihat di Explorer' { BarisTerpilih $kotak }
  # Dekat tepi kanan: bagian tengah baris berisi tombol + yang tidak punya menu.
  for ($putaran = 1; $true; $putaran++) {
    KlikDi ($kotak.X + $kotak.Width * 0.85) $y $true
    $menu = Cari 5 'menu Script Sync tidak ada' { Menu '^Script Sync' }
    $m = $menu.Current.BoundingRectangle
    KlikTengah $menu
    $pilih = Cari 6 'pilihan Sync to tidak ada' { @(Menu '^Sync (to|with)') + @(SatuPilihan $m) + @(HentikanLama $m) | Where-Object { $_ } }
    if (-not $pilih.Teks) { break }
    if ($putaran -gt 1) { throw 'TIDAKADA sambungan lama tidak mau dihentikan' }
    KlikTeks $pilih
    Start-Sleep -Milliseconds 1500
    # Jendela "Script Sync Disabled" punya tombol Delete Folder(s) yang menghapus kode di disk. Yang boleh ditekan hanya Done.
    if ($j = Pertanyaan) {
      $kenal = $j.Current.Name -eq 'Script Sync Disabled'
      $done = @(if ($kenal) { Baca $j.Current.BoundingRectangle | Where-Object { $_.Teks -match '^Done' } })
      if ($done.Count -ne 1) { Potret "$nama-hentikan"; throw "BENTROK muncul jendela yang tidak dikenal: $($j.Current.Name)" }
      KlikDi ($done[0].X + 12) ($done[0].Y + $done[0].Tinggi / 2)
      Start-Sleep -Milliseconds 1000
      if (Pertanyaan) { Potret "$nama-hentikan"; throw 'BENTROK jendela Script Sync Disabled tidak mau tertutup' }
    }
  }
  KlikTengah $pilih
  $script:titik = $null
  $d = Cari 10 'jendela pemilih folder tidak terbuka' { Dialog }
  # Kotak "Folder:" bernomor 1152 dan tombol utamanya 1, sama di semua bahasa Windows.
  $dh = [IntPtr]$d.Current.NativeWindowHandle
  $kotakIsi = Cari 5 'kotak nama folder tidak ada' { $k = [Tangan]::GetDlgItem($dh, 1152); if ($k -ne [IntPtr]::Zero) { $k } }
  # Jendelanya mengisi kotak ini sendiri setelah terbuka. Alamat yang ditulis terlalu cepat akan tertimpa, dan foldernya nyasar.
  $jam = [Diagnostics.Stopwatch]::StartNew(); $tetap = 0
  while ($tetap -lt 3) {
    if ($jam.Elapsed.TotalSeconds -gt 12) { throw 'TIDAKADA alamat folder tidak mau tetap di kotaknya' }
    $baca = New-Object Text.StringBuilder 1024
    [void][Tangan]::SendMessage($kotakIsi, 0x000D, [IntPtr]1024, $baca)
    if ($baca.ToString() -eq $folder) { $tetap++ } else { $tetap = 0; [void][Tangan]::SendMessage($kotakIsi, 0x000C, [IntPtr]::Zero, $folder) }
    Start-Sleep -Milliseconds 600
    Aman
  }
  Potret "$nama-folder"
  Aman
  [Console]::Out.WriteLine("TEKAN $nama"); [Console]::Out.Flush()
  [void][Tangan]::PostMessage([Tangan]::GetDlgItem($dh, 1), 0x00F5, [IntPtr]::Zero, [IntPtr]::Zero)
  $jam = [Diagnostics.Stopwatch]::StartNew()
  while ($jam.Elapsed.TotalSeconds -lt 4) {
    Start-Sleep -Milliseconds 400
    if (Pertanyaan) { Potret "$nama-pertanyaan"; throw 'BENTROK Studio bertanya versi mana yang dipakai' }
  }
  Potret "$nama-sesudah"
}

$awal = New-Object Tangan+Titik; $lama = [IntPtr]::Zero; $diubah = $false; $mulai = $false
try {
  foreach ($satu in $Daftar -split '\|') {
    $nama, $folder = $satu -split '=', 2
    for ($coba = 1; $coba -le 3; $coba++) {
      try {
        if (-not $mulai -or $coba -gt 1) {
          TungguSepi
          if (-not $mulai) {
            [void][Tangan]::GetCursorPos([ref]$awal); $lama = [Tangan]::GetForegroundWindow(); $mulai = $true
            Maju
            # Jendela yang sebagian di luar layar membuat klik meleset, jadi diperbesar dulu.
            if (-not [Tangan]::IsZoomed($studio)) { $diubah = $true; [void][Tangan]::ShowWindow($studio, 3); Start-Sleep -Milliseconds 1200 }
          }
        }
        $script:titik = $null
        if (Pertanyaan) { throw 'BENTROK masih ada pertanyaan Studio yang belum dijawab' }
        Maju
        Sambung $nama $folder
        [Console]::Out.WriteLine("JADI $nama"); [Console]::Out.Flush()
        if ([Console]::In.ReadLine() -ne 'ok') { throw 'BATAL Studio tidak mencatat sambungannya' }
        break
      } catch {
        $sebab = $_.Exception.Message
        Potret "$nama-gagal$coba"
        Tutup
        if ($sebab -match '^(TERKUNCI|DIPAKAI|BATAL|BENTROK)' -or $coba -eq 3) { [Console]::Out.WriteLine("GAGAL $nama $sebab"); throw 'selesai' }
      }
    }
  }
} catch { if ($_.Exception.Message -ne 'selesai') { [Console]::Out.WriteLine("GAGAL - $($_.Exception.Message)") } }
finally {
  if ($diubah) { [void][Tangan]::ShowWindow($studio, 9) }
  if ($mulai -and (DiDepan)) {
    [void][Tangan]::SetCursorPos($awal.X, $awal.Y)
    if ($lama -ne [IntPtr]::Zero) { [Tangan]::Tombol(0xE8); [void][Tangan]::SetForegroundWindow($lama) }
  }
}
